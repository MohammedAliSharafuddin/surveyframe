# tests/testthat/test-tamper-message.R
#
# The error for an edited .sframe file listed an "Expected hash" and a
# "Stored hash" without saying which was which. It now names the hash of the
# content as it is now and the hash stored in the file.

test_that("the integrity error says which hash is which", {
  path <- tempfile(fileext = ".sframe")
  on.exit(unlink(path))
  src <- system.file("extdata", "demos", "first_survey.sframe", package = "surveyframe")
  skip_if(!nzchar(src), "demo file not available")
  file.copy(src, path)
  txt <- readLines(path, warn = FALSE)
  txt <- sub("Event feedback", "Event feedback edited", txt, fixed = TRUE)
  writeLines(txt, path)
  err <- tryCatch(read_sframe(path), error = function(e) conditionMessage(e))
  expect_match(err, "Integrity check failed", fixed = TRUE)
  expect_match(err, "Hash of the content now:", fixed = TRUE)
  expect_match(err, "Hash stored in the file:", fixed = TRUE)
  expect_false(grepl("Expected hash", err, fixed = TRUE))
})
