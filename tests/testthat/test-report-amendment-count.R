# tests/testthat/test-report-amendment-count.R
#
# The top of a report says how many amendments the questionnaire has, and
# names the Amendments section after the study, which lists each one in the
# standard and the full report alike.

amended_first_survey <- function() {
  ins <- sframe_demo("first_survey", branded = TRUE)$instrument
  ins$meta$version <- "1.0.1"
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins, path, new_instrument = TRUE)
  published <- read_sframe(path)
  revised <- published
  revised$render$welcome$consent_text <- "I agree to take part."
  amend_sframe(published, revised, "other", "Consent wording shortened", tier = "pipeline")
}

builtin_html <- function(instrument, responses, sections) {
  out <- tempfile(fileext = ".html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressMessages(render_report(instrument, responses, output_file = out,
                                 open = FALSE, sections = sections))
  paste(readLines(out, warn = FALSE), collapse = "\n")
}

test_that("the sentence counts the amendments and says where they are listed", {
  ins <- amended_first_survey()
  expect_null(surveyframe:::sframe_report_amendment_sentence(sframe_demo("first_survey")$instrument))
  expect_identical(surveyframe:::sframe_report_amendment_sentence(ins),
                   "The questionnaire has 1 amendment, listed under Amendments.")
})

test_that("standard and full built-in reports give the count at the top", {
  ins <- amended_first_survey()
  dat <- sframe_demo("first_survey")$responses
  std <- builtin_html(ins, dat, "standard")
  full <- builtin_html(ins, dat, "full")
  expect_match(std, "sf-amendments\">The questionnaire has 1 amendment, listed under Amendments.", fixed = TRUE)
  expect_match(full, "sf-amendments\">The questionnaire has 1 amendment, listed under Amendments.", fixed = TRUE)
  expect_match(std, "<h2>Amendments</h2>", fixed = TRUE)
  expect_match(full, "Amendments (1)", fixed = TRUE)
  plain <- builtin_html(sframe_demo("first_survey")$instrument, dat, "standard")
  expect_false(grepl("sf-amendments", plain, fixed = TRUE))
  expect_false(grepl("<h2>Amendments</h2>", plain, fixed = TRUE))
})

test_that("a long y-axis title wraps in the scatter charts", {
  skip_if_not_installed("ggplot2")
  long <- "How satisfied were you with the speed of the service overall"
  dat <- data.frame(a = c(1, 2, 3, 4, 5, 3), b = c(2, 3, 3, 5, 4, 4))
  names(dat) <- c("Wait time", long)
  res <- list(vars = names(dat), apa = NULL, method = "pearson")
  p <- surveyframe:::sframe_plot_correlation(res, dat)
  expect_match(p$labels$y, "\n", fixed = TRUE)
})
