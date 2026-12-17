# tests/testthat/test-report-missing-summary.R
#
# The full report printed a row for every respondent in its missing-data
# section, 3 pages of zeros for two_group. It now prints how many
# respondents left 0, 1, 2 and more items unanswered, and how many
# listwise deletion keeps. sframe_missing_data_results() still returns its
# per-respondent table.

test_that("the respondent summary counts respondents by items missing", {
  d <- sframe_demo("two_group", preview = FALSE)
  mr <- sframe_missing_data_results(d$responses, d$instrument)
  s <- surveyframe:::sframe_respondent_missing_summary(mr)
  expect_identical(nrow(mr$respondent_missing), nrow(d$responses))
  expect_identical(names(s$table), c("items_missing", "respondents", "percent"))
  expect_identical(sum(s$table$respondents), nrow(d$responses))
  expect_identical(s$table$items_missing, 0L)
  expect_identical(s$sentence,
    "Listwise deletion, which keeps only respondents with an answer in every item column, keeps 60 of 60 respondents (100.0%).")
})

test_that("the summary groups respondents who left items unanswered", {
  d <- sframe_demo("first_survey", preview = FALSE)
  mr <- sframe_missing_data_results(d$responses, d$instrument)
  s <- surveyframe:::sframe_respondent_missing_summary(mr)
  tab <- table(mr$respondent_missing$missing_n)
  expect_identical(s$table$items_missing, as.integer(names(tab)))
  expect_identical(s$table$respondents, as.integer(tab))
  expect_equal(s$table$percent, 100 * as.integer(tab) / nrow(d$responses))
  expect_match(s$sentence, sprintf("keeps %d of %d respondents", mr$deletion$listwise_n,
                                   nrow(d$responses)), fixed = TRUE)
})

test_that("the Quarto missing-data section prints the summary, not a row per respondent", {
  d <- sframe_demo("two_group", preview = FALSE)
  report <- sframe_report_data(instrument = d$instrument, data = d$responses)
  miss <- paste(utils::capture.output(sframe_report_section(report, "missing")), collapse = "\n")
  expect_false(grepl("Respondent-wise missingness", miss, fixed = TRUE))
  expect_match(miss, "Respondents by the number of items they left unanswered", fixed = TRUE)
  expect_match(miss, "keeps 60 of 60 respondents (100.0%)", fixed = TRUE)
  expect_match(miss, "Item-wise missingness", fixed = TRUE)
  expect_lt(length(strsplit(miss, "\n", fixed = TRUE)[[1]]), 50)
  full <- paste(utils::capture.output(sframe_report_section(report, "full_tables")), collapse = "\n")
  expect_false(grepl("Respondent-wise missingness", full, fixed = TRUE))
})

test_that("the full built-in report prints the summary, not a row per respondent", {
  d <- sframe_demo("two_group", preview = FALSE)
  out <- tempfile(fileext = ".html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressMessages(render_report(d$instrument, d$responses, output_file = out,
                                 open = FALSE, sections = "full"))
  html <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_false(grepl("Respondent-wise missingness", html, fixed = TRUE))
  expect_match(html, "Respondents by the number of items they left unanswered", fixed = TRUE)
  expect_match(html, "keeps 60 of 60 respondents (100.0%)", fixed = TRUE)
})
