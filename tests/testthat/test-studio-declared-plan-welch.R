# tests/testthat/test-studio-declared-plan-welch.R
# Analyse's Declared plan table names the independent samples t test as it
# runs: Welch's unless the plan sets equal variances (finding 73).

test_that("Declared plan names Welch's t test for an independent t test", {
  inst <- list(analysis_plan = list(
    list(id = "rq1", research_question = "Do the groups differ?",
         method = "t_test_ind", variables = c("g", "y")),
    list(id = "rq2", research_question = "Do they differ with equal variances?",
         method = "t_test_ind", variables = c("g", "y"),
         options = list(var_equal = TRUE))),
    items = list())
  labels <- c(t_test_ind = "Independent t-test")
  tbl <- surveyframe:::sframe_studio_declared_plan(inst, labels)
  expect_identical(tbl$Method[1], "Welch's t test")
  expect_identical(tbl$Method[2], "Student's t test (equal variances)")
})
