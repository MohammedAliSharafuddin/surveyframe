# tests/testthat/test-writer-folder.R
#
# The 3 functions that write files take their folder as a required
# argument, so nothing lands in the working directory unasked. A call with
# no folder stops and names the argument, with `"."` and `tempdir()` as
# the 2 choices.

test_that("sframe_demo_qmd() stops when no folder is named", {
  before <- list.files(getwd())
  err <- expect_error(sframe_demo_qmd("two_group"), class = "sframe_error")
  expect_match(conditionMessage(err), "`dir` is required", fixed = TRUE)
  expect_match(conditionMessage(err), "dir = \".\"", fixed = TRUE)
  expect_match(conditionMessage(err), "dir = tempdir()", fixed = TRUE)
  expect_identical(list.files(getwd()), before)
})

test_that("sframe_analysis_qmd() stops when no folder is named", {
  d <- sframe_demo("two_group", preview = FALSE)
  before <- list.files(getwd())
  err <- expect_error(sframe_analysis_qmd(d$instrument, d$responses), class = "sframe_error")
  expect_match(conditionMessage(err), "`dir` is required", fixed = TRUE)
  expect_identical(list.files(getwd()), before)
})

test_that("export_google_sheet() stops when no folder is named", {
  d <- sframe_demo("two_group", preview = FALSE)
  before <- list.files(getwd())
  err <- expect_error(
    export_google_sheet(d$instrument, sheet_url = "https://docs.google.com/spreadsheets/d/demo"),
    class = "sframe_error")
  expect_match(conditionMessage(err), "`output_dir` is required", fixed = TRUE)
  expect_match(conditionMessage(err), "output_dir = tempdir()", fixed = TRUE)
  expect_identical(list.files(getwd()), before)
})

test_that("a printed demo names a folder for its notebook", {
  out <- paste(utils::capture.output(print(sframe_demo("two_group"))), collapse = "\n")
  expect_match(out, "sframe_demo_qmd(\"two_group\", dir = tempdir())", fixed = TRUE)
})
