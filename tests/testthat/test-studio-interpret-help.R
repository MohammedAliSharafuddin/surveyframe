# tests/testthat/test-studio-interpret-help.R
#
# The Interpret help said "the right-hand column shows how the report reads
# it". On a phone that box sits under the text box, so there is no
# right-hand column, and the sentence had a semicolon. It now holds on both
# layouts.

test_that("the Interpret help fits a wide screen and a phone, with no semicolon", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  help <- regmatches(src, regexpr('"Read each result and write what it means[^"]*"', src))
  expect_length(help, 1)
  expect_false(grepl("right-hand column", help, fixed = TRUE))
  expect_false(grepl(";", help, fixed = TRUE))
  expect_match(help, "The box beside or below it shows how the report reads it.", fixed = TRUE)
})
