# tests/testthat/test-render-report-output-path.R
#
# output_path is an alias of output_file. A file name in output_file and a
# folder in output_path write that file in that folder, as the
# documentation reads, and a folder alone still stops with its message.

test_that("a file name in output_file and a folder in output_path write the file there", {
  d <- sframe_demo("two_group", preview = FALSE)
  dir <- tempfile("report-out-")
  dir.create(dir)
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  out <- suppressMessages(render_report(d$instrument, d$responses,
    output_file = "study.html", output_path = dir, open = FALSE))
  expect_true(file.exists(file.path(dir, "study.html")))
  expect_identical(normalizePath(out), normalizePath(file.path(dir, "study.html")))
})

test_that("a folder named alone still stops and names the argument", {
  d <- sframe_demo("two_group", preview = FALSE)
  dir <- tempfile("report-out-")
  dir.create(dir)
  expect_error(render_report(d$instrument, d$responses, output_path = dir, open = FALSE),
               "`output_path` names a folder", fixed = TRUE)
})
