# tests/testthat/test-page-csv-final-newline.R
#
# The response CSV a respondent downloads from the survey page ends with a
# line break, so every reader takes its last row as a complete line. Before
# 0.4.4 it ended without one. Runs the page's own toCsv() under V8.

test_that("the survey page's CSV ends with a line break", {
  skip_if_not_installed("V8")
  src <- paste(readLines(system.file("static_survey", "template.html",
                                     package = "surveyframe"), warn = FALSE),
               collapse = "\n")
  grab <- function(name) {
    m <- regmatches(src, regexpr(paste0("function ", name, "\\([\\s\\S]*?\n}\n"),
                                 src, perl = TRUE))
    expect_length(m, 1L)
    m
  }
  ctx <- V8::v8()
  ctx$eval(paste(grab("toCsv"), grab("csvCell"), sep = "\n"))
  csv <- ctx$call("toCsv", list(list(respondent_id = "r1", q1 = "4")))
  expect_identical(csv, "respondent_id,q1\r\nr1,4\r\n")
})
