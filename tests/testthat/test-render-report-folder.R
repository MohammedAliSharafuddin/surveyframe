# tests/testthat/test-render-report-folder.R
#
# render_report() writes 1 file. A folder given as `output_file` stops at
# the start with a message that names the folder and shows the call with a
# file name inside it. The qmd source is a folder, so it is the exception.

test_that("render_report() stops when output_file is a folder", {
  d <- sframe_demo("two_group", preview = FALSE)
  dir <- tempfile("report-dir-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  err <- expect_error(
    render_report(d$instrument, d$responses, output_file = dir, open = FALSE),
    class = "sframe_error")
  expect_match(conditionMessage(err), "names a folder", fixed = TRUE)
  expect_match(conditionMessage(err), dir, fixed = TRUE)
  expect_match(conditionMessage(err), "file.path(", fixed = TRUE)
  expect_match(conditionMessage(err), "report.html", fixed = TRUE)
  expect_length(list.files(dir), 0L)
})

test_that("render_report() names the format of the call in the suggested file", {
  d <- sframe_demo("two_group", preview = FALSE)
  err <- expect_error(
    render_report(d$instrument, d$responses, output_file = tempdir(), format = "docx",
                  open = FALSE),
    class = "sframe_error")
  expect_match(conditionMessage(err), "report.docx", fixed = TRUE)
})

test_that("the qmd source is a folder, so an empty folder is written into", {
  d <- sframe_demo("likert_scale")
  dir <- tempfile("source-dir-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  suppressMessages(render_report(d$instrument, data = d$responses, output_file = dir,
                                 format = "qmd", open = FALSE))
  expect_true(file.exists(file.path(dir, "report.qmd")))
})
