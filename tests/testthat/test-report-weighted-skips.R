# tests/testthat/test-report-weighted-skips.R
# The weighted counts a result sentence names are in the report, and a
# question the skip logic never showed is not counted as missing.

test_that("a weighted frequency block reports the weighted shares", {
  d <- sframe_demo("weighted_survey")
  r <- run_analysis_plan(d$responses, d$instrument)
  s <- sframe_result_supplement(r$RQ2)
  expect_equal(s$table$Value, c("North", "South", "East"))
  expect_equal(s$table$`Weighted %`, c(40, 35, 25))
  expect_equal(s$table$n, c(77, 26, 17))
  expect_match(r$RQ2$apa, "are in the weighted table")
  expect_null(sframe_result_supplement(r$RQ1))
})

test_that("a weighted cross-tab shows its weighted counts, with percentages or without", {
  d <- sframe_demo("weighted_survey")
  s <- sframe_result_supplement(run_analysis_plan(d$responses, d$instrument)$RQ4)
  expect_match(s$table$No[1], "11.2 (23.4%)", fixed = TRUE)
  p <- d$instrument
  p$analysis_plan[[4]]$options <- list(percent = "row")
  both <- sframe_result_supplement(run_analysis_plan(d$responses, p)$RQ4)$table
  expect_setequal(both$Counts, c("Unweighted", "Weighted"))
})

test_that("the code beside a weighted mean gives the weighted mean", {
  d <- sframe_demo("weighted_survey")
  r <- run_analysis_plan(d$responses, d$instrument)
  code <- sframe_syntax_result(r$RQ3, data_expr = "analysed")
  env <- list2env(list(analysed = d$responses))
  got <- NULL
  for (e in parse(text = code)) got <- eval(e, env)
  expect_equal(unname(got), 3.52109, tolerance = 1e-5)
})

test_that("descriptives count only the respondents a question was shown to", {
  d <- sframe_demo("branching")
  r <- run_analysis_plan(d$responses, d$instrument)$RQ2
  expect_equal(unname(unlist(r$table[1, c("N", "Valid N", "Missing")])), c(38, 38, 0))
  expect_match(r$table_note, "Not asked, by skip logic")
})
