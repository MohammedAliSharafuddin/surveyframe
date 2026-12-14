# tests/testthat/test-group-too-few.R
#
# A group comparison where 1 group has fewer than 2 respondents with a
# value used to repeat the base R error ("not enough 'y' observations").
# The message now names the group and its n. The fixture is a visits
# question where 1 respondent answered "never".

group_few_instrument <- function(method) {
  ins <- sframe_instrument("Visits", components = list(
    sframe_choice_set("freq", values = c("never", "monthly", "weekly"),
                      labels = c("Never", "Monthly", "Weekly")),
    sframe_item("visits", "How often do you visit?", type = "single_choice",
                choice_set = "freq"),
    sframe_item("spend", "Spend per visit", type = "numeric")))
  ins$analysis_plan <- list(list(id = "RQ1", research_question = "Q",
                                 method = method,
                                 roles = list(group = "visits", outcome = "spend")))
  ins
}

group_few_run <- function(method, visits, spend) {
  data <- data.frame(respondent_id = sprintf("r%02d", seq_along(visits)),
                     visits = visits, spend = spend, stringsAsFactors = FALSE)
  suppressWarnings(run_analysis_plan(data, group_few_instrument(method),
                                     scored = FALSE))[[1]]
}

test_that("a t test names the group with 1 respondent and its n", {
  r <- group_few_run("t_test_ind",
                     c("never", "weekly", "weekly", "weekly", "weekly"),
                     c(10, 12, 15, 11, 14))
  expect_match(r$error, "Too few responses in group 'Never' (n = 1) for this test.",
               fixed = TRUE)
  expect_match(r$error, "Each group needs at least 2.", fixed = TRUE)
  expect_no_match(r$error, "'y' observations", fixed = TRUE)
})

test_that("a group whose only respondent left the outcome blank counts n = 0", {
  r <- group_few_run("mann_whitney",
                     c("never", "weekly", "weekly", "weekly", "weekly"),
                     c(NA, 12, 15, 11, 14))
  expect_match(r$error, "Too few responses in group 'Never' (n = 0) for this test.",
               fixed = TRUE)
})

test_that("the message is the same through sframe_test_failure() for k groups", {
  data <- data.frame(visits = c("a", "b", "b", "c", "c"),
                     spend = c(10, 12, 15, 11, 14), stringsAsFactors = FALSE)
  e <- simpleError("not enough observations")
  msg <- sframe_test_failure(e, data, "spend", group = "visits")
  expect_identical(msg, paste("Too few responses in group 'a' (n = 1) for",
                              "this test. Each group needs at least 2."))
})
