# tests/testthat/test-studio-script-quotes.R
#
# SurveyStudio's page scripts sit in R strings in double quotes. In such a
# string a backslash before a single quote yields the quote alone, so the
# script that reaches the browser loses its escape and stops with a syntax
# error. Every screen switch is then dead. The source holds none.

test_that("no page script in SurveyStudio escapes a single quote with 1 backslash", {
  lines <- strsplit(sframe_installed_text("inst", "shiny", "app.R"), "\n", fixed = TRUE)[[1]]
  bad <- grep("(^|[^\\\\])\\\\'", lines)
  expect_identical(bad, integer(0), info = paste(trimws(lines[bad]), collapse = "\n"))
})
