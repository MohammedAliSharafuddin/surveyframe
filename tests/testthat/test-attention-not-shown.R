# tests/testthat/test-attention-not-shown.R
#
# An attention check that branching hid from a respondent is not
# applicable to them. It counts as neither a pass nor a fail, the result
# gives the number not shown, and the pass rate is over the respondents
# who were shown the check. The fixture is a visits question whose answer
# "never" hides the usage items and the check among them.

attention_branch_case <- function() {
  ins <- sframe_instrument("Visits", components = list(
    sframe_choice_set("freq", values = c("never", "monthly", "weekly"),
                      labels = c("Never", "Monthly", "Weekly")),
    sframe_choice_set("agree5", values = 1:5,
                      labels = c("Strongly disagree", "Disagree", "Neutral", "Agree",
                                 "Strongly agree")),
    sframe_item("visits", "How often do you visit?", type = "single_choice",
                choice_set = "freq"),
    sframe_item("use1", "The centre is easy to reach.", type = "likert", choice_set = "agree5"),
    sframe_item("check", "Choose Agree for this line.", type = "likert", choice_set = "agree5"),
    sframe_item("use2", "The staff are helpful.", type = "likert", choice_set = "agree5"),
    sframe_branch("use1", depends_on = "visits", operator = "!=", value = "never"),
    sframe_branch("check", depends_on = "visits", operator = "!=", value = "never"),
    sframe_branch("use2", depends_on = "visits", operator = "!=", value = "never"),
    sframe_attention_check("attn", "check", pass_values = 4)
  ))
  resp <- data.frame(
    respondent_id = sprintf("r%02d", 1:8),
    visits = c("never", "monthly", "weekly", "never", "monthly", "weekly", "monthly", "never"),
    use1   = c(NA, 4, 5, NA, 3, 4, 2, NA),
    check  = c(NA, 4, 4, NA, 2, 4, 4, NA),
    use2   = c(NA, 5, 4, NA, 3, 4, 2, NA),
    stringsAsFactors = FALSE)
  list(instrument = ins, responses = resp)
}

test_that("a respondent who was not shown the check neither passes nor fails it", {
  d <- attention_branch_case()
  qr <- sframe_quality_results(d$responses, d$instrument)
  a <- qr$attention$attn
  expect_identical(a$n_not_shown, 3L)
  expect_identical(a$n_pass, 4L)
  expect_identical(a$n_fail, 1L)
  expect_equal(a$pass_rate, 4 / 5)
  expect_identical(a$failed_rows, 5L)
  # Respondents 1, 4 and 8 answered "never" and are not flagged for the check.
  expect_false(any(c(1L, 4L, 8L) %in% a$failed_rows))
})

test_that("the printed result and the quality table name the count not shown", {
  d <- attention_branch_case()
  qr <- sframe_quality_results(d$responses, d$instrument)
  out <- paste(utils::capture.output(print(qr)), collapse = "\n")
  expect_match(out, "not shown 3", fixed = TRUE)
  tab <- surveyframe:::sframe_quality_checks_table(qr)
  expect_match(tab$Result[tab$Type == "Attention check"], "3 not shown", fixed = TRUE)
})

test_that("a check shown to everyone reports 0 not shown and the same rates as before", {
  d <- attention_branch_case()
  ins <- d$instrument
  ins$branching <- list()
  resp <- d$responses
  resp$check <- c(4, 4, 4, 2, 2, 4, 4, 4)
  a <- sframe_quality_results(resp, ins)$attention$attn
  expect_identical(a$n_not_shown, 0L)
  expect_identical(a$n_fail, 2L)
  expect_equal(a$pass_rate, 6 / 8)
})
