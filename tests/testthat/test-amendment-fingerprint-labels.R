# tests/testthat/test-amendment-fingerprint-labels.R
#
# Studio's amendment log called the recorded values "Hash before" and "Hash
# after", and the verifier said each amendment records the file's hash. They
# are content fingerprints that leave out the hash, the amendments and the
# references, so they never match the file hash. The labels now say so.

test_that("the amendment log names content fingerprints, which differ from the file hash", {
  ins <- read_sframe(sframe_demo("two_group", preview = FALSE)$instrument_path)
  changed <- ins
  changed$items[[2]]$label <- "How many sessions did you attend in total?"
  amended <- suppressMessages(amend_sframe(
    ins, changed, reason_code = "instrument_revision",
    reason_text = "Clearer wording.", tier = "design", deviation_report = "Wording only.", version = "1.0.1"))
  hist <- sframe_studio_amendment_history(amended)
  expect_true(all(c("Content fingerprint before", "Content fingerprint after") %in% names(hist)))
  expect_false(any(grepl("^Hash", names(hist))))
  # The fingerprint is not the start of the file hash.
  path <- tempfile(fileext = ".sframe")
  on.exit(unlink(path))
  write_sframe(amended, path)
  file_hash <- sframe_hash_value(read_sframe(path))
  expect_false(startsWith(file_hash, hist$`Content fingerprint after`[1]))
})

test_that("Studio and the verifier do not call a fingerprint the file's hash", {
  app <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(app, 'id = "amend_fingerprint_note"', fixed = TRUE)
  verifier <- file.path(testthat::test_path("..", ".."), "pkgdown", "extra", "verify", "index.html")
  skip_if_not(file.exists(verifier), "the verifier page is not in an installed package")
  page <- paste(readLines(verifier, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_no_match(page, "records the file\\u2019s hash", fixed = TRUE)
  expect_match(page, "records a content fingerprint", fixed = TRUE)
})
