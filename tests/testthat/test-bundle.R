# tests/testthat/test-bundle.R
#
# sframe_bundle() and verify_bundle(): the cases MAS set on 22 December 2026
# (records/duet-build/STAGE_3_NOTES.md, note 10), each against an original
# signed bundle. A key is made inside the test and never written to disk.
# Invented data: the bundled two_group demo.

bundle_fixture <- function() {
  d <- sframe_demo("two_group")
  res <- run_analysis_plan(d$responses, d$instrument)
  key <- openssl::ed25519_keygen()
  dir <- tempfile("bundle")
  report <- tempfile(fileext = ".html")
  writeLines(c("<html><body>", "<p>The groups differed, t(58) = 2.10, p = .040.</p>", "</body></html>"), report)
  extra <- tempfile("codebook", fileext = ".csv")
  utils::write.csv(data.frame(id = c("score", "group"), label = c("Score", "Group")), extra, row.names = FALSE)
  log <- sframe_ai_log(sframe_ai_entry("editing", "Example model 1", "Suggested shorter wording for 2 items.",
                                       accepted = TRUE, edited = TRUE,
                                       time = as.POSIXct("2027-01-10 09:00", tz = "UTC")))
  sframe_bundle(dir, d$instrument, d$responses, results = res, report = report,
                extras = extra, ai_log = log, key = key)
  list(dir = dir, key = key, d = d, res = res, log = log, extra = basename(extra))
}

copy_bundle <- function(dir) {
  to <- tempfile("bundlecopy")
  dir.create(to)
  file.copy(list.files(dir, full.names = TRUE), to, recursive = TRUE)
  to
}

failed <- function(v) v$files$component[v$files$status != "pass"]

test_that("an unchanged bundle verifies, signature included", {
  fx <- bundle_fixture()
  v <- verify_bundle(fx$dir, public_key = fx$key$pubkey)
  expect_true(v$valid)
  expect_identical(v$signature, "valid")
  expect_identical(v$files$component, c("instrument", "responses", "results", "report", "extras", "ai_log"))
  expect_true(all(v$files$status == "pass"))
  expect_output(print(v), "Bundle verified")
})

test_that("the chain hashes each file onto the step before, in a fixed order", {
  fx <- bundle_fixture()
  m <- jsonlite::fromJSON(file.path(fx$dir, "bundle.json"), simplifyVector = FALSE)
  prev <- surveyframe:::sframe_sha256_text("sframe-manifest-genesis")
  for (cp in m$components) {
    prev <- surveyframe:::sframe_sha256_text(paste0(prev, cp$sha256))
    expect_identical(cp$chain, prev)
  }
  expect_identical(m$root, prev)
  # The responses are recorded as the data in R and, where read from a file,
  # as the file. No hash of a single row is written.
  resp <- m$components[[2]]
  expect_identical(resp$data_sha256, surveyframe:::sframe_responses_sha256(fx$d$responses))
  expect_false(grepl("row", paste(names(resp), collapse = " ")))
})

test_that("an item reworded, a scale removed or a plan changed fails, naming the questionnaire", {
  fx <- bundle_fixture()
  edits <- list(
    reworded = function(x) { x$items[[1]]$label <- paste(x$items[[1]]$label, "today"); x },
    plan = function(x) { x$analysis_plan[[1]]$research_question <- "Another question?"; x })
  if (length(fx$d$instrument$scales %||% list())) edits$scale <- function(x) { x$scales <- list(); x }
  for (nm in names(edits)) {
    to <- copy_bundle(fx$dir)
    inst <- read_sframe(file.path(to, "instrument.sframe"))
    changed <- edits[[nm]](inst)
    changed$meta$version <- "1.0.1"
    write_sframe(changed, file.path(to, "instrument.sframe"), overwrite = TRUE,
                 new_instrument = TRUE)
    # The questionnaire is a valid file of its own, saved again.
    expect_s3_class(read_sframe(file.path(to, "instrument.sframe")), "sframe")
    v <- verify_bundle(to)
    expect_false(v$valid, info = nm)
    expect_identical(failed(v), "instrument", info = nm)
    expect_output(print(v), "The questionnaire (instrument.sframe) has changed", fixed = TRUE)
  }
})

test_that("a response row deleted or a value changed fails, naming the responses", {
  fx <- bundle_fixture()
  for (how in c("delete", "change")) {
    to <- copy_bundle(fx$dir)
    lines <- readLines(file.path(to, "responses.csv"))
    if (how == "delete") lines <- lines[-3] else lines[3] <- sub(",([0-9]+)", ",9\\1", lines[3])
    writeLines(lines, file.path(to, "responses.csv"))
    v <- verify_bundle(to)
    expect_identical(failed(v), "responses", info = how)
    expect_error(verify_bundle(to, strict = TRUE), "The responses (responses.csv) has changed", fixed = TRUE)
  }
})

test_that("an edited report fails, naming the report, while the results record still passes", {
  fx <- bundle_fixture()
  to <- copy_bundle(fx$dir)
  f <- file.path(to, "report.html")
  writeLines(sub("2.10", "2.31", readLines(f), fixed = TRUE), f)
  v <- verify_bundle(to)
  expect_identical(failed(v), "report")
  expect_identical(v$files$status[v$files$component == "results"], "pass")
})

test_that("changing 1 byte of any file fails and names that file", {
  fx <- bundle_fixture()
  files <- jsonlite::fromJSON(file.path(fx$dir, "bundle.json"))$components$file
  for (f in files) {
    to <- copy_bundle(fx$dir)
    p <- file.path(to, f)
    b <- readBin(p, "raw", file.size(p))
    b[length(b) %/% 2] <- as.raw(bitwXor(as.integer(b[length(b) %/% 2]), 1L))
    writeBin(b, p)
    v <- verify_bundle(to)
    expect_false(v$valid, info = f)
    expect_identical(v$files$file[v$files$status != "pass"], f, info = f)
  }
})

test_that("a removed AI log fails, naming the AI log", {
  fx <- bundle_fixture()
  to <- copy_bundle(fx$dir)
  unlink(file.path(to, "ai_log.json"))
  v <- verify_bundle(to)
  expect_identical(failed(v), "ai_log")
  expect_output(print(v), "The AI log (ai_log.json) is missing", fixed = TRUE)
})

test_that("a bundle rebuilt with every file changed and another key fails the original key", {
  fx <- bundle_fixture()
  inst <- fx$d$instrument
  inst$items[[1]]$label <- "A new wording"
  inst$meta$version <- "2.0.0"
  resp <- fx$d$responses[-1, ]
  other <- openssl::ed25519_keygen()
  dir2 <- tempfile("bundle2")
  on.exit(unlink(dir2, recursive = TRUE), add = TRUE)
  sframe_bundle(dir2, inst, resp, new_instrument = TRUE, results = run_analysis_plan(resp, inst), ai_log = sframe_ai_log(),
                key = other)
  # The rebuilt bundle is consistent with itself and its own key.
  expect_true(verify_bundle(dir2)$valid)
  v <- verify_bundle(dir2, public_key = fx$key$pubkey)
  expect_false(v$valid)
  expect_identical(v$signature, "another key")
  expect_output(print(v), "signed with another key", fixed = TRUE)
})

test_that("a manifest edited to match a changed file breaks the chain or the signature", {
  fx <- bundle_fixture()
  to <- copy_bundle(fx$dir)
  f <- file.path(to, "report.html")
  writeLines("<p>replaced</p>", f)
  m <- jsonlite::fromJSON(file.path(to, "bundle.json"), simplifyVector = FALSE)
  m$components[[4]]$sha256 <- surveyframe:::sframe_sha256_file(f)
  writeLines(jsonlite::toJSON(m, auto_unbox = TRUE, pretty = TRUE, null = "null"), file.path(to, "bundle.json"))
  v <- verify_bundle(to)
  expect_false(v$valid)
  expect_false(v$chain)
})

test_that("a file added to the folder is named", {
  fx <- bundle_fixture()
  to <- copy_bundle(fx$dir)
  writeLines("x", file.path(to, "notes.txt"))
  v <- verify_bundle(to)
  expect_false(v$valid)
  expect_identical(v$unlisted, "notes.txt")
})

test_that("bad arguments stop with a plain reason", {
  d <- sframe_demo("two_group")
  dir <- tempfile("bundlebad")
  dir.create(dir)
  writeLines("x", file.path(dir, "old.txt"))
  expect_error(sframe_bundle(dir, d$instrument, d$responses), "already holds files")
  expect_error(sframe_bundle(tempfile(), d$instrument, d$responses, key = "not a key"), "Ed25519 private key")
  expect_error(sframe_bundle(tempfile(), d$instrument, d$responses, ai_log = list()), "sframe_ai_log")
  expect_error(verify_bundle(tempdir()), "no surveyframe bundle")
})

test_that("a bundle made on another machine verifies here", {
  # tests/testthat/fixtures/bundle_two_group was made on the build machine
  # and is checked on every CI system, so a clean bundle verifies on a
  # second machine. Its signing key was made in that run and never saved.
  dir <- test_path("fixtures", "bundle_two_group")
  skip_if_not(dir.exists(dir), "no bundle fixture here")
  v <- verify_bundle(dir)
  expect_true(v$valid, info = paste(surveyframe:::sframe_bundle_problems(v), collapse = " "))
  expect_identical(v$signature, "valid")
})
