# tests/testthat/test-amend-empty-field.R

test_that("an amendment with an empty plan field writes, reads and writes again", {
  prev <- sframe_demo("likert_scale", preview = FALSE)$instrument
  new <- prev
  new$analysis_plan[[1]]$research_question <- "How does the scale score on the whole?"
  new$analysis_plan[[1]]$variables <- character(0)
  am <- suppressMessages(amend_sframe(
    prev, new, "other", "Reworded the first question.",
    deviation_report = "The first research question was reworded."))

  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f), add = TRUE)
  write_sframe(am, f)
  expect_no_warning(back <- read_sframe(f))
  expect_identical(
    back$amendments[[length(back$amendments)]]$new_hash,
    sframe_content_hash(back))
  expect_no_error(write_sframe(back, f, overwrite = TRUE))
})

test_that("an empty vector field fingerprints as the file reads it back", {
  ins <- sframe_demo("likert_scale", preview = FALSE)$instrument
  with_empty <- ins
  with_empty$analysis_plan[[1]]$variables <- character(0)
  with_empty$analysis_plan[[1]]$alpha <- numeric(0)
  with_empty$items[[1]]$matrix_items <- character(0)
  expect_identical(sframe_content_hash(with_empty), sframe_content_hash(ins))
})
