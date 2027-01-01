# tests/testthat/test-plan-dating.R
#
# Dating the plan: the note, the receipt checks and the report's sentence.
# The receipts in fixtures/plan_date come from a test time stamp service
# made by fixtures/make_plan_date_fixtures.R, so no test opens a connection.
# Its root is not a public root, so a test that wants a recognised service
# names it through the surveyframe.plan_date_roots option.

pd_dir <- test_path("fixtures", "plan_date")
pd_plan <- function() read_sframe(file.path(pd_dir, "plan.sframe"))
pd_root <- function() list(openssl::read_cert(file.path(pd_dir, "root.pem")))
pd_bytes <- function(name) {
  f <- file.path(pd_dir, paste0(name, ".tsr"))
  readBin(f, "raw", file.size(f))
}
with_test_root <- function(code) {
  old <- options(surveyframe.plan_date_roots = pd_root())
  on.exit(options(old), add = TRUE)
  code
}

test_that("the plan note is 2 lines built from the content fingerprint alone", {
  ins <- pd_plan()
  note <- sframe_plan_note(ins)
  fp <- surveyframe:::sframe_content_hash(ins)
  expect_identical(note, paste0("surveyframe plan note, version 1\nplan fingerprint (SHA-256): ", fp, "\n"))
  p <- tempfile(fileext = ".txt")
  on.exit(unlink(p), add = TRUE)
  sframe_plan_note(ins, p)
  bytes <- readBin(p, "raw", file.size(p))
  expect_false(any(bytes == as.raw(0x0d)))
  expect_identical(rawToChar(bytes), note)
})

test_that("the fingerprint survives a write and a read, and changes with the web app address", {
  ins <- pd_plan()
  p <- tempfile(fileext = ".sframe")
  on.exit(unlink(p), add = TRUE)
  write_sframe(ins, p)
  expect_identical(sframe_plan_note(read_sframe(p)), sframe_plan_note(ins))
  hosted <- ins
  hosted$render$google_sheets_endpoint <- "https://script.google.com/macros/s/TEST/exec"
  expect_false(identical(sframe_plan_note(hosted), sframe_plan_note(ins)))
})

test_that("good RSA and EC receipts pass every check against their root", {
  with_test_root({
    for (name in c("rsa", "ec")) {
      r <- sframe_check_plan_date(pd_plan(), file.path(pd_dir, paste0(name, ".tsr")))
      expect_identical(r$status, "dated", info = name)
      expect_true(all(r$checks[names(r$checks) != "nonce"]), info = name)
      expect_true(is.na(r$checks[["nonce"]]), info = name)
      expect_true(is.na(r$failed), info = name)
      expect_s3_class(r$dated_at, "POSIXct")
      expect_identical(r$amendments_after, 0L)
    }
  })
})

test_that("a receipt from a root surveyframe does not know is not confirmed", {
  r <- sframe_check_plan_date(pd_plan(), file.path(pd_dir, "rsa.tsr"))
  expect_identical(r$status, "unrecognised")
  expect_identical(r$failed, "The certificate chains to a known root")
  expect_match(r$sentence, "from a service that surveyframe does not recognise. Timing is not confirmed.",
               fixed = TRUE)
  expect_false(grepl("came first", r$sentence, fixed = TRUE))
})

test_that("a real FreeTSA receipt passes with the root surveyframe carries", {
  # Requested for the invented test plan on 25 December 2026.
  r <- sframe_check_plan_date(pd_plan(), file.path(pd_dir, "freetsa.tsr"))
  expect_identical(r$status, "dated")
  expect_true(all(r$checks[names(r$checks) != "nonce"]))
  expect_identical(r$service, "Free TSA")
  expect_identical(format(r$dated_at, "%Y-%m-%d %H:%M:%S", tz = "UTC"), "2026-12-24 19:10:42")
  root <- openssl::read_cert(system.file("extdata", "plan_date_roots", "freetsa.pem", package = "surveyframe"))
  expect_identical(paste(openssl::sha256(as.raw(unclass(root)))),
                   "a6379e7cecc05faa3cbf076013d745e327bbbaa38c0b9af22469d4701d18aabc")
})

test_that("a receipt still passes after its certificates expire, and a wrong chain never does", {
  # openssl refuses every chain, as it does once the certificates expire.
  local_mocked_bindings(cert_verify = function(...) stop("certificate has expired"), .package = "openssl")
  ins <- pd_plan()
  for (name in c("rsa", "ec")) {
    expect_identical(sframe_check_plan_date(ins, file.path(pd_dir, paste0(name, ".tsr")))$status, "unrecognised", info = name)
    with_test_root(expect_identical(
      sframe_check_plan_date(ins, file.path(pd_dir, paste0(name, ".tsr")))$status, "dated", info = name))
  }
  expect_identical(sframe_check_plan_date(ins, file.path(pd_dir, "freetsa.tsr"))$status, "dated")
  # Only a certificate marked as an authority may vouch for another.
  b <- pd_bytes("freetsa"); kids <- surveyframe:::sframe_der_kids
  sd <- kids(b, kids(b, kids(b, kids(b, surveyframe:::sframe_der_node(b, 1L, length(b)))[[2]])[[2]])[[1]])
  certs <- lapply(kids(b, Filter(function(n) n$tag == 0xa0, sd)[[1]]),
                  function(n) openssl::read_cert(surveyframe:::sframe_der_all(b, n), der = TRUE))
  issues <- vapply(certs, surveyframe:::sframe_cert_issues, logical(1))
  expect_setequal(issues, c(TRUE, FALSE))
  # The certificates themselves, on other dates and with 1 byte changed.
  chained <- surveyframe:::sframe_ts_chained_at
  root <- pd_root()[[1]]
  now <- as.POSIXct("2026-12-24", tz = "UTC")
  free <- openssl::read_cert(system.file("extdata", "plan_date_roots", "freetsa.pem", package = "surveyframe"))
  expect_true(chained(free, list(), list(free), now))
  expect_false(chained(free, list(), list(free), as.POSIXct("2050-01-01", tz = "UTC")))
  expect_false(chained(free, list(), list(free), as.POSIXct("2010-01-01", tz = "UTC")))
  expect_false(chained(free, list(), list(root), now))
  expect_false(chained(free, list(free), list(root), now))
  der <- as.raw(unclass(free))
  der[length(der) - 5L] <- as.raw(bitwXor(as.integer(der[length(der) - 5L]), 1L))
  expect_false(chained(openssl::read_cert(der, der = TRUE), list(), list(free), now))
})

test_that("each kind of bad receipt fails its own check", {
  with_test_root({
    ins <- pd_plan()
    expect_identical(sframe_check_plan_date(ins, file.path(pd_dir, "other_plan.tsr"))$status, "other_plan")
    forged <- sframe_check_plan_date(ins, file.path(pd_dir, "forged.tsr"))
    expect_identical(forged$status, "invalid")
    expect_identical(forged$failed, "The certificate is for time stamping only")
    expect_true(forged$checks[["signature"]])
    expired <- sframe_check_plan_date(ins, file.path(pd_dir, "expired.tsr"))
    expect_identical(expired$failed, "The date falls inside the certificate's validity")
    refused <- sframe_check_plan_date(ins, file.path(pd_dir, "refused.tsr"))
    expect_identical(refused$failed, "The reply is well formed and granted")
    # The date changed inside the receipt.
    x <- pd_bytes("rsa")
    at <- grepRaw(charToRaw("Z"), x, all = TRUE)
    gt <- grepRaw(as.raw(0x18), x, all = TRUE)
    gt <- gt[x[gt + 1L] %in% as.raw(c(0x0f, 0x11, 0x13))][1]
    y <- x
    y[gt + 5L] <- as.raw(bitwXor(as.integer(y[gt + 5L]), 1L))
    expect_identical(sframe_check_plan_date(ins, y)$failed, "The content digest matches")
    # The signature changed.
    y <- x
    y[length(y) - 3L] <- as.raw(bitwXor(as.integer(y[length(y) - 3L]), 0xff))
    expect_identical(sframe_check_plan_date(ins, y)$failed, "The signature matches the certificate named")
    # A cut file.
    for (cut in c(10L, 500L, length(x) - 5L)) {
      expect_identical(sframe_check_plan_date(ins, x[seq_len(cut)])$status, "invalid", info = cut)
    }
  })
})

test_that("an amended questionnaire still points to its receipt through the log", {
  with_test_root({
    ins <- pd_plan()
    new <- ins
    new$items[[1]]$label <- paste0(new$items[[1]]$label, " (reworded)")
    am <- suppressMessages(amend_sframe(ins, new, reason_code = "instrument_revision",
                                        reason_text = "Clearer wording",
                                        deviation_report = "Wording of question 1 only."))
    r <- sframe_check_plan_date(am, file.path(pd_dir, "rsa.tsr"))
    expect_identical(r$status, "dated")
    expect_identical(r$amendments_after, 1L)
    expect_match(r$sentence, "The questionnaire has 1 amendment made after that date. It is listed under Amendments.",
                 fixed = TRUE)
  })
})

test_that("the report sentence compares the date with the first response", {
  with_test_root({
    ins <- pd_plan()
    r <- sframe_check_plan_date(ins, file.path(pd_dir, "rsa.tsr"))
    day <- r$dated_at
    after <- data.frame(started_at = format(day + 86400, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
                        submitted_at = format(day + 90000, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
    s <- sframe_check_plan_date(ins, file.path(pd_dir, "rsa.tsr"), after)
    expect_true(s$came_first)
    expect_match(s$sentence, "by the respondent's own clock. The plan came first by that record.", fixed = TRUE)
    rec <- cbind(after, sframe_received_at = after$submitted_at)
    s <- sframe_check_plan_date(ins, file.path(pd_dir, "rsa.tsr"), rec)
    expect_match(s$sentence, "The first response was received .*\\. The plan came first\\.$")
    before <- data.frame(submitted_at = format(day - 86400 * 4, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
    s <- sframe_check_plan_date(ins, file.path(pd_dir, "rsa.tsr"), before)
    expect_false(s$came_first)
    expect_match(s$sentence, ", before that date.", fixed = TRUE)
    # Started before the date, submitted after it, is counted.
    mixed <- data.frame(started_at = format(day - 60, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
                        submitted_at = format(day + 60, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
    expect_identical(sframe_check_plan_date(ins, file.path(pd_dir, "rsa.tsr"), mixed)$started_before, 1L)
    none <- sframe_check_plan_date(ins, file.path(pd_dir, "rsa.tsr"), data.frame(x = 1))
    expect_match(none$sentence, "The responses carry no times, so the order is not shown.", fixed = TRUE)
    expect_identical(surveyframe:::sframe_plan_date_sentence(NULL),
                     "Timing not shown. This plan has no dated receipt.")
  })
})

test_that("sframe_date_plan() saves a checked receipt and leaves nothing when the service fails", {
  skip_if_not_installed("curl")
  ins <- pd_plan()
  fixture_nonce <- as.raw(c(0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88))
  real_request <- surveyframe:::sframe_ts_request
  local_mocked_bindings(sframe_ts_request = function(imprint, nonce = NULL) real_request(imprint, fixture_nonce))
  sent <- NULL
  local_mocked_bindings(curl_fetch_memory = function(url, handle) {
    sent <<- url
    list(status_code = 200L, content = pd_bytes("rsa"))
  }, .package = "curl")
  p <- tempfile(fileext = ".tsr")
  on.exit(unlink(p), add = TRUE)
  old <- options(surveyframe.plan_date_roots = pd_root())
  on.exit(options(old), add = TRUE)
  r <- sframe_date_plan(ins, p)
  expect_identical(sent, "https://freetsa.org/tsr")
  expect_true(file.exists(p))
  expect_identical(readBin(p, "raw", file.size(p)), pd_bytes("rsa"))
  expect_identical(r$status, "dated")
  expect_true(r$checks[["nonce"]])
  expect_error(sframe_date_plan(ins, p), "already exists")
  sframe_date_plan(ins, p, service = "http://tsa.example.org/tsr", overwrite = TRUE)
  expect_identical(sent, "http://tsa.example.org/tsr")
  expect_error(sframe_date_plan(ins, p, service = "other", overwrite = TRUE), "address of another RFC 3161 service")

  local_mocked_bindings(curl_fetch_memory = function(url, handle) stop("Could not resolve host"),
                        .package = "curl")
  q <- tempfile(fileext = ".tsr")
  expect_error(sframe_date_plan(ins, q), class = "sframe_service_error")
  expect_false(file.exists(q))
  local_mocked_bindings(curl_fetch_memory = function(url, handle) list(status_code = 200L, content = pd_bytes("refused")),
                        .package = "curl")
  expect_error(sframe_date_plan(ins, q), "did not answer, so the plan is not dated. Nothing was changed.",
               class = "sframe_service_error")
  expect_false(file.exists(q))
  # A reply that is granted but for another plan is not saved.
  local_mocked_bindings(curl_fetch_memory = function(url, handle) list(status_code = 200L, content = pd_bytes("other_plan")),
                        .package = "curl")
  expect_error(sframe_date_plan(ins, q), "The dated value is this plan's note", class = "sframe_service_error")
  expect_false(file.exists(q))
})

test_that("only the note's hash and a random number are sent", {
  q <- surveyframe:::sframe_ts_request(surveyframe:::sframe_plan_note_imprint(paste(rep("ab", 32), collapse = "")))
  expect_identical(length(q), 69L)
  expect_identical(q[25:56], surveyframe:::sframe_plan_note_imprint(paste(rep("ab", 32), collapse = "")))
  expect_identical(q[59:66], attr(q, "nonce"))
})

test_that("a report given the receipt says when the plan was dated, under its hash and in Provenance", {
  skip_on_cran()
  ins <- pd_plan()
  # The built-in page, which renders with the package under test. Quarto
  # renders with the installed package.
  old <- options(surveyframe.plan_date_roots = pd_root(), surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  out <- tempfile(fileext = ".html")
  on.exit(unlink(out), add = TRUE)
  # Provenance is part of a results report, so it needs responses.
  suppressMessages(render_report(ins, data = sframe_demo("two_group")$responses,
                                 output_file = out, format = "html", open = FALSE,
                                 include_provenance = TRUE,
                                 plan_receipt = file.path(pd_dir, "rsa.tsr")))
  doc <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(doc, "The plan was dated", fixed = TRUE)
  expect_match(doc, ", before that date.", fixed = TRUE)
  expect_match(doc, "It does not show that no other plan was dated.", fixed = TRUE)
  prov <- surveyframe:::sframe_report_provenance(
    structure(ins, sframe_plan_date = sframe_check_plan_date(ins, file.path(pd_dir, "rsa.tsr"))), NULL, "x")
  expect_true(all(c("Plan dated", "Plan date checks", "What a receipt shows") %in% prov$Field))
  expect_identical(prov$Value[prov$Field == "Plan date checks"], "Every check passes")
  plain <- surveyframe:::sframe_report_provenance(ins, NULL, "x")
  expect_false("Plan dated" %in% plain$Field)
})

test_that("a receipt is checked without openssl's certificate listing, which has crashed R on macOS", {
  local_mocked_bindings(cert_info = function(...) stop("the listing was called"), .package = "openssl")
  r <- sframe_check_plan_date(pd_plan(), file.path(pd_dir, "freetsa.tsr"))
  expect_identical(r$status, "dated")
  expect_identical(r$service, "Free TSA")
})

test_that("the dates, key and name read from a certificate are openssl's own", {
  skip_on_os("mac")
  roots <- sframe_ts_roots()
  expect_gt(length(roots), 50L)
  for (ct in roots) {
    l <- as.list(ct)
    dates <- as.POSIXct(sub(" GMT$", "", l$validity), format = "%b %d %H:%M:%S %Y", tz = "UTC")
    expect_identical(as.numeric(sframe_cert_validity(ct)), as.numeric(dates))
    expect_identical(enc2utf8(sframe_cert_subject(ct)), enc2utf8(l$subject))
    expect_identical(as.raw(unclass(sframe_cert_pubkey(ct))), as.raw(unclass(l$pubkey)))
  }
})
