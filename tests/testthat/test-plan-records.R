# tests/testthat/test-plan-records.R
#
# Dated receipts and registrations kept inside the .sframe file. The receipts
# in fixtures/plan_date come from a test time stamp service, so no test opens
# a connection, and no registry is contacted. The registrations are invented.

pr_dir <- test_path("fixtures", "plan_date")
pr_plan <- function() read_sframe(file.path(pr_dir, "plan.sframe"))
pr_file <- function(name) file.path(pr_dir, paste0(name, ".tsr"))
pr_root <- function() list(openssl::read_cert(file.path(pr_dir, "root.pem")))
pr_with_root <- function(code) {
  old <- options(surveyframe.plan_date_roots = pr_root())
  on.exit(options(old), add = TRUE)
  code
}
pr_round <- function(x) {
  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f), add = TRUE)
  write_sframe(x, f)
  read_sframe(f)
}
pr_format <- function(x) {
  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f), add = TRUE)
  write_sframe(x, f)
  jsonlite::read_json(f)$sframe_format
}
pr_registered <- function(x = pr_plan(), ...) {
  sframe_add_registration(x, "osf", id = "10.17605/OSF.IO/ABCDE", date = "2026-12-24", ...)
}
pr_amend <- function(x, label = "Reworded") {
  new <- x
  new$items[[1]]$label <- label
  suppressMessages(amend_sframe(x, new, "instrument_revision", "Clearer wording",
                                deviation_report = "Wording of question 1 only."))
}

test_that("adding, changing or removing a record leaves the fingerprint as it was", {
  pr_with_root({
    ins <- pr_plan()
    fp <- sframe_content_hash(ins)
    a <- sframe_add_receipt(ins, pr_file("rsa"))
    expect_identical(sframe_content_hash(a), fp)
    b <- pr_registered(a)
    expect_identical(sframe_content_hash(b), fp)
    b$plan_records[[2]]$id <- "10.5281/zenodo.1234567"
    expect_identical(sframe_content_hash(b), fp)
    expect_identical(sframe_content_hash(pr_round(a)), fp)
    gone <- sframe_drop_plan_record(a, 1)
    expect_identical(sframe_content_hash(gone), fp)
    # Nothing is left behind: the file is the one it was before.
    expect_null(gone$plan_records)
    expect_identical(sframe_hash_value(gone), sframe_hash_value(ins))
    expect_length(a$amendments, 0L)
  })
})

test_that("a receipt comes back from the file byte for byte", {
  pr_with_root({
    for (name in c("rsa", "ec")) {
      bytes <- readBin(pr_file(name), "raw", file.size(pr_file(name)))
      back <- pr_round(sframe_add_receipt(pr_plan(), bytes))
      expect_identical(sframe_plan_record_bytes(back$plan_records[[1]]), bytes, info = name)
      expect_identical(back$plan_records[[1]]$type, "receipt")
      expect_identical(back$plan_records[[1]]$service, paste("surveyframe test", name))
      expect_identical(sframe_check_plan_date(back)$status, "dated", info = name)
    }
  })
  back <- pr_round(sframe_add_receipt(pr_plan(), pr_file("freetsa")))
  expect_identical(back$plan_records[[1]]$date, "2026-12-24T19:10:42Z")
  expect_identical(sframe_check_plan_date(back)$service, "Free TSA")
})

test_that("only a receipt for this plan that passes its checks is kept", {
  pr_with_root({
    for (name in c("rsa", "ec")) {
      expect_length(sframe_add_receipt(pr_plan(), pr_file(name))$plan_records, 1L)
    }
    expect_length(sframe_add_receipt(pr_plan(), pr_file("freetsa"))$plan_records, 1L)
    for (name in c("forged", "expired", "refused")) {
      expect_error(sframe_add_receipt(pr_plan(), pr_file(name)), "did not pass the check .* It was not added",
                   class = "sframe_validation_error", info = name)
    }
    expect_error(sframe_add_receipt(pr_plan(), pr_file("other_plan")), "dates another plan",
                 class = "sframe_validation_error")
    # The same receipt again adds nothing, and a second one is kept beside it.
    a <- sframe_add_receipt(pr_plan(), pr_file("rsa"))
    expect_length(sframe_add_receipt(a, pr_file("rsa"))$plan_records, 1L)
    expect_length(sframe_add_receipt(a, pr_file("ec"))$plan_records, 2L)
  })
  # A service surveyframe does not know is kept, and listed as not confirmed.
  u <- sframe_add_receipt(pr_plan(), pr_file("rsa"))
  expect_identical(sframe_plan_records(u)$status, "unrecognised")
  expect_match(sframe_plan_records(u)$sentence, "the date is not confirmed", fixed = TRUE)
})

test_that("a receipt and a registration added before an amendment count the amendments after them", {
  pr_with_root({
    x <- pr_round(pr_registered(sframe_add_receipt(pr_plan(), pr_file("rsa"))))
    expect_true(all(sframe_plan_records(x)$current))
    y <- pr_round(pr_amend(x))
    expect_length(y$plan_records, 2L)
    pd <- sframe_check_plan_date(y)
    expect_identical(pd$status, "dated")
    expect_identical(pd$amendments_after, 1L)
    r <- sframe_plan_records(y)
    expect_identical(r$amendments_after, c(1L, 1L))
    expect_false(any(r$current))
    expect_match(r$sentence, "1 amendment was made after it", fixed = TRUE, all = TRUE)
    expect_identical(unique(r$fingerprint), sframe_content_hash(x))
    # The record itself is no change of content, so the log names items alone.
    expect_identical(y$amendments[[1]]$changed_fields, "items")
    z <- pr_round(pr_amend(y, "Reworded again"))
    expect_identical(sframe_plan_records(z)$amendments_after, c(2L, 2L))
  })
})

test_that("an amended copy that lost the records keeps the earlier version's", {
  x <- pr_registered()
  new <- x
  new$plan_records <- NULL
  new$items[[1]]$label <- "Reworded"
  y <- suppressMessages(amend_sframe(x, new, "instrument_revision", "Clearer wording",
                                     deviation_report = "Wording only."))
  expect_length(y$plan_records, 1L)
  new <- sframe_add_registration(x, "zenodo", id = "10.5281/zenodo.1234567", date = "2026-12-26")
  new$items[[1]]$label <- "Reworded"
  y <- suppressMessages(amend_sframe(x, new, "instrument_revision", "Clearer wording",
                                     deviation_report = "Wording only."))
  expect_identical(sframe_plan_records(y)$source, c("OSF", "Zenodo"))
})

test_that("a sealed plan takes a record with no amendment, and stays sealed", {
  s <- pr_round(seal_sframe(pr_plan()))
  r <- pr_round(pr_registered(s))
  expect_identical(sframe_seal_state(r)$state, "sealed")
  expect_length(r$amendments, 0L)
})

test_that("editing a stored DOI by hand breaks the file's hash", {
  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f), add = TRUE)
  write_sframe(pr_registered(), f)
  txt <- paste(readLines(f, encoding = "UTF-8"), collapse = "\n")
  expect_match(txt, "10.17605/OSF.IO/ABCDE", fixed = TRUE)
  writeLines(sub("OSF.IO/ABCDE", "OSF.IO/ZZZZZ", txt, fixed = TRUE), f)
  expect_error(read_sframe(f), "Integrity check failed", class = "sframe_import_error")
})

test_that("a registration takes a DOI in any common form, or an https address", {
  ins <- pr_plan()
  for (id in c("10.17605/OSF.IO/ABCDE", "https://doi.org/10.17605/OSF.IO/ABCDE",
               "http://dx.doi.org/10.17605/OSF.IO/ABCDE", "doi:10.17605/OSF.IO/ABCDE")) {
    r <- sframe_add_registration(ins, "osf", id = id, date = "2026-12-24")
    expect_identical(r$plan_records[[1]]$id, "10.17605/OSF.IO/ABCDE", info = id)
    expect_identical(names(r$plan_records[[1]]), c("type", "fingerprint", "date", "registry", "id"))
  }
  u <- sframe_add_registration(ins, "other", url = "https://registry.example/plans/12", date = as.Date("2026-12-24"))
  expect_identical(sframe_plan_records(u)$link, "https://registry.example/plans/12")
  expect_match(sframe_plan_records(u)$sentence,
               "Registered with another registry on 24 December 2026, https://registry.example/plans/12 (stated by the researcher).",
               fixed = TRUE)
  bad <- function(...) expect_error(sframe_add_registration(ins, ...), class = "sframe_validation_error")
  bad("osf", date = "2026-12-24")
  bad("osf", id = "ABCDE", date = "2026-12-24")
  bad("osf", url = "http://osf.io/abcde", date = "2026-12-24")
  bad("osf", url = "javascript:alert(1)", date = "2026-12-24")
  bad("osf", id = "10.17605/OSF.IO/ABCDE", date = "24 December 2026")
  bad("osf", id = "10.17605/OSF.IO/ABCDE", date = Sys.Date() + 30)
  expect_error(sframe_add_registration(ins, "figshare", id = "10.1/x", date = "2026-12-24"))
})

test_that("each field of a record that is wrong is named", {
  good <- pr_registered(sframe_add_receipt(pr_plan(), pr_file("freetsa")))
  expect_length(sframe_plan_record_problems(good), 0L)
  says <- function(i, field, value) {
    x <- good
    x$plan_records[[i]][field] <- list(value)
    p <- sframe_plan_record_problems(x)
    expect_length(p, 1L)
    expect_match(p[1], paste0("^Plan record ", i, ": .*`", field, "`"))
    expect_error(write_sframe(x, tempfile(fileext = ".sframe")))
  }
  says(1, "type", "note")
  says(1, "fingerprint", "abc")
  says(1, "date", "2026-12-24")
  says(1, "service", "")
  says(1, "receipt", "not base64!")
  says(1, "registry", "osf")
  says(2, "date", "2026-12-24T10:00:00Z")
  says(2, "registry", "figshare")
  says(2, "id", "https://doi.org/10.17605/OSF.IO/ABCDE")
  says(2, "url", "ftp://osf.io/abcde")
  says(2, "receipt", "AAAA")
  empty <- pr_plan()
  empty$plan_records <- list()
  expect_match(sframe_plan_record_problems(empty), "present and empty")
})

test_that("a file with records says it needs a newer surveyframe, and one without is as before", {
  # 0.4.4 drops a block it does not know without a word, and refuses only a
  # file whose major format is newer than its own.
  ins <- pr_plan()
  expect_identical(pr_format(ins), "1.0")
  expect_identical(pr_format(pr_registered(ins)), "2.0")
  expect_identical(pr_format(sframe_drop_plan_record(pr_registered(ins), 1)), "1.0")
  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f), add = TRUE)
  write_sframe(ins, f)
  p <- jsonlite::read_json(f)
  p$sframe_format <- "3.0"
  writeLines(sframe_payload_json(p), f)
  expect_error(read_sframe(f), "format 3.0, newer than the 2.0", class = "sframe_import_error")
})

test_that("records that go missing are noticed at the next write", {
  x <- pr_round(pr_registered())
  lost <- x
  lost$plan_records <- NULL
  expect_error(write_sframe(lost, tempfile(fileext = ".sframe")), "1 plan record read from .* is missing or altered",
               class = "sframe_validation_error")
  dropped <- sframe_drop_plan_record(x, 1)
  expect_no_error(write_sframe(dropped, tempfile(fileext = ".sframe")))
  expect_error(sframe_drop_plan_record(x, 2), "from 1 to 1", class = "sframe_validation_error")
  expect_error(sframe_drop_plan_record(dropped, 1), "holds no plan record", class = "sframe_validation_error")
})

test_that("a new questionnaire starts without another's records", {
  x <- pr_round(pr_registered())
  x$meta$title <- "Another study"
  expect_error(write_sframe(x, tempfile(fileext = ".sframe"), new_instrument = TRUE), "plan_records <- NULL",
               fixed = TRUE, class = "sframe_validation_error")
  x$plan_records <- NULL
  expect_no_error(write_sframe(x, tempfile(fileext = ".sframe"), new_instrument = TRUE))
})

test_that("the check takes the receipt in the file, and one given wins over it", {
  pr_with_root({
    expect_error(sframe_check_plan_date(pr_plan()), "holds no dated receipt", class = "sframe_error")
    x <- sframe_add_receipt(pr_plan(), pr_file("rsa"))
    expect_identical(sframe_check_plan_date(x)$service, "surveyframe test rsa")
    expect_identical(sframe_check_plan_date(x, pr_file("ec"))$service, "surveyframe test ec")
    expect_identical(sframe_check_plan_date(x, pr_file("other_plan"))$status, "other_plan")
  })
  # Of 2 receipts, the one that passes comes before one from an unknown root.
  two <- pr_with_root(sframe_add_receipt(sframe_add_receipt(pr_plan(), pr_file("rsa")), pr_file("freetsa")))
  expect_identical(sframe_check_plan_date(two)$service, "Free TSA")
})

test_that("the file's receipt and registration reach the report, the answers and the bundle", {
  ins <- sframe_demo("two_group")$instrument
  res <- sframe_demo("two_group")$responses
  # A receipt for this demo does not exist, so the records here are a
  # registration and, in the plan below, a receipt.
  x <- sframe_add_registration(ins, "osf", id = "10.17605/OSF.IO/ABCDE", date = "2026-12-24")
  out <- tempfile(fileext = ".html")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(render_report(x, data = res, output_file = out, format = "html", open = FALSE,
                                 include_provenance = TRUE))
  doc <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(doc, "Registered with OSF on 24 December 2026", fixed = TRUE)
  expect_match(doc, "(stated by the researcher)", fixed = TRUE)
  expect_match(doc, "Registration in the file", fixed = TRUE)
  expect_match(doc, sframe_content_hash(x), fixed = TRUE)

  ans <- sframe_registration_answers(x, "osf")
  expect_match(paste(ans$answer, collapse = "\n"), "Registered with OSF on 24 December 2026", fixed = TRUE)
  dir <- tempfile("bundle-")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  b <- sframe_bundle(dir, x, res)
  expect_identical(b$components[[1]]$plan_records[[1]]$status, "stated by the researcher")
  expect_true(b$components[[1]]$plan_records[[1]]$current)
  expect_output(print(b), "Registration OSF, 2026-12-24, stated by the researcher", fixed = TRUE)
  expect_true(verify_bundle(dir)$valid)

  pr_with_root({
    y <- pr_amend(sframe_add_receipt(pr_plan(), pr_file("rsa")))
    prov <- sframe_report_provenance(structure(y, sframe_plan_date = sframe_check_plan_date(y)), NULL, "x")
    row <- prov$Value[prov$Field == "Dated receipt in the file"]
    expect_match(row, "Dated 23 December 2026", fixed = TRUE)
    expect_match(row, "1 amendment was made after it", fixed = TRUE)
    expect_match(row, "An earlier version's fingerprint.", fixed = TRUE)
    expect_match(paste(sframe_registration_answers(y, "generic")$answer, collapse = "\n"),
                 "Dated 23 December 2026", fixed = TRUE)
  })
  # A questionnaire with no record says nothing new.
  expect_false(any(grepl("in the file", sframe_report_provenance(ins, NULL, "x")$Field)))
  expect_null(sframe_bundle_plan_records(ins)[1][[1]])
})

test_that("the survey page a respondent opens carries no record", {
  x <- pr_registered()
  f <- tempfile(fileext = ".html")
  on.exit(unlink(f), add = TRUE)
  suppressMessages(export_survey(x, output_path = f, open = FALSE, preview = TRUE))
  doc <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_false(grepl("plan_records", doc, fixed = TRUE))
  expect_false(grepl("OSF.IO/ABCDE", doc, fixed = TRUE))
})

test_that("every demo reads, and its hash is the one it had", {
  skip_on_cran()
  files <- list.files(system.file("extdata", package = "surveyframe"), "\\.sframe$", recursive = TRUE, full.names = TRUE)
  expect_gt(length(files), 25L)
  # 1 file is there to fail its check, and still does.
  tampered <- grepl("tampered", basename(files))
  expect_error(read_sframe(files[tampered]), "Integrity check failed")
  for (f in files[!tampered]) {
    x <- suppressMessages(read_sframe(f))
    expect_identical(sframe_hash_value(x), jsonlite::read_json(f)$hash$value, info = basename(f))
  }
})

test_that("SurveyBuilder carries the records through open, edit, undo and save, and agrees on the fingerprint", {
  skip_if_not_installed("V8")
  x <- pr_registered(sframe_add_receipt(pr_plan(), pr_file("freetsa")))
  ctx <- builder_context()
  builder_open(ctx, x)
  expect_identical(ctx$eval("sframeContentHash(sframePayload())"), sframe_content_hash(x))
  back <- read_sframe(builder_save(ctx))
  expect_identical(back$plan_records, x$plan_records)
  expect_identical(sframe_hash_value(back), sframe_hash_value(x))
  ctx$eval("snap(); S.items[0].label = 'Another wording';")
  expect_identical(ctx$eval("sframeChangedFields(S._origin, sframePayload()).join()"), "items")
  ctx$eval("undo();")
  expect_identical(read_sframe(builder_save(ctx))$plan_records, x$plan_records)
  # A newer format is refused, since this builder could drop what it holds.
  ctx$eval("openSframeText(JSON.stringify(Object.assign(JSON.parse(JSON.stringify(sframePayload())), {sframe_format:'3.0', meta:{title:'Newer'}})));")
  expect_match(tail(builder_toasts(ctx)$msg, 1), "format 3.0, newer than the 2.0", fixed = TRUE)
  expect_false(identical(ctx$eval("S.meta.title"), "Newer"))
})
