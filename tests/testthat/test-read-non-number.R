# tests/testthat/test-read-non-number.R
#
# One word ("ten") in a numeric item's column kept the whole column as
# text, so every number in it was lost to the analyses. Under
# values = "warn" the column is now read as numbers, that value is set to
# missing, and the problem table names its row, column and value. Under
# values = "error" the read stops and names them.

non_number_case <- function() {
  ins <- sframe_instrument("Spend", components = list(
    sframe_choice_set("agree5", values = 1:5,
                      labels = c("Strongly disagree", "Disagree", "Neutral", "Agree",
                                 "Strongly agree")),
    sframe_item("spend", "Spend per visit", type = "numeric"),
    sframe_item("happy", "I enjoy the visit.", type = "likert", choice_set = "agree5")))
  resp <- data.frame(respondent_id = sprintf("r%02d", 1:5),
                     spend = c("12", "15", "ten", "9", "20"),
                     happy = c("4", "5", "3", "Agree", "2"),
                     stringsAsFactors = FALSE)
  list(instrument = ins, responses = resp)
}

test_that("a word in a numeric column is read as missing and reported", {
  d <- non_number_case()
  expect_warning(r <- read_responses(d$responses, d$instrument,
                                     respondent_id = "respondent_id"),
                 "spend")
  expect_type(r$spend, "double")
  expect_identical(r$spend, c(12, 15, NA, 9, 20))
  p <- attr(r, "sframe_problems")
  hit <- p[p$problem == "not_number", , drop = FALSE]
  expect_identical(nrow(hit), 1L)
  expect_identical(hit$column, "spend")
  expect_identical(hit$value, "ten")
  expect_identical(hit$rows, "3")
})

test_that("the quality results list the value that was read as missing", {
  d <- non_number_case()
  r <- suppressWarnings(read_responses(d$responses, d$instrument,
                                       respondent_id = "respondent_id"))
  qr <- suppressWarnings(sframe_quality_results(r, d$instrument))
  shown <- qr$problems
  expect_false(is.null(shown))
  expect_true(any(shown$value == "ten" & shown$column == "spend"))
})

test_that("a label typed in a coded column is still reported as a label", {
  d <- non_number_case()
  r <- suppressWarnings(read_responses(d$responses, d$instrument,
                                       respondent_id = "respondent_id"))
  p <- attr(r, "sframe_problems")
  expect_true(any(p$problem == "label" & p$column == "happy"))
})

test_that("values = \"error\" stops and names the row, column and value", {
  d <- non_number_case()
  expect_error(read_responses(d$responses, d$instrument,
                              respondent_id = "respondent_id", values = "error"),
               "spend = \"ten\".*row 3")
})
