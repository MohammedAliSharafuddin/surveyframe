# tests/testthat/test-sample-size-wording.R
#
# The sample size message read "f2 = 0.15, power 0.8, alpha 0.05" beside a
# Plan dialog that shows .80 and .05. It now reads f squared as f², power and
# alpha with no leading zero, as the dialog shows them, and the effect as the
# report example sets it: r = .30, d = 0.50.

test_that("the sample size basis reads f², power = .80 and α = .05", {
  msg <- sframe_sample_size_for_method("regression_linear", 0.15)$message
  expect_match(msg, "for f² = 0.15, power = .80 and α = .05.", fixed = TRUE)
  expect_false(grepl("f2", msg, fixed = TRUE))
  expect_false(grepl("0.8,", msg, fixed = TRUE))
  msg <- sframe_sample_size_for_method("t_test_ind", 0.5, alpha = 0.005)$message
  expect_match(msg, "d = 0.50, power = .80 and α = .005", fixed = TRUE)
  msg <- sframe_sample_size_for_method("correlation_spearman")$message
  expect_match(msg, "for Pearson's r (more for a rank correlation", fixed = TRUE)
  expect_match(msg, "r = .30, power = .80, α = .05.", fixed = TRUE)
})

test_that("a method with no calculation says what sets its size", {
  expect_match(sframe_sample_size_for_method("ahp")$message,
               "The AHP needs a panel of expert judges", fixed = TRUE)
  expect_match(sframe_sample_size_for_method("term_freq")$message,
               "This method has no power calculation.", fixed = TRUE)
  expect_match(sframe_sample_size_for_method("chi_square")$message,
               "for the chi-squared test. Use G*Power or the pwr package, and enter the planned size in Survey settings, under Study.",
               fixed = TRUE)
  expect_match(sframe_sample_size_for_method("crosstab")$message,
               "for a cross-tabulation with its chi-squared test.", fixed = TRUE)
})

test_that("a probability loses its leading zero and keeps 2 decimals", {
  expect_identical(surveyframe:::sframe_no_lead_zero(c(0.8, 0.05, 0.005, 0.9)),
                   c(".80", ".05", ".005", ".90"))
})

test_that("the builder's effect box shows f² for a regression", {
  ctx <- builder_context()
  ctx$eval("document.getElementById('rq-test').value = 'regression_linear'; rqSizeRender();")
  expect_identical(ctx$eval("document.getElementById('rq-size-effect').placeholder"),
                   "Expected f²")
  ctx$eval("document.getElementById('rq-test').value = 't_test_ind'; rqSizeRender();")
  expect_identical(ctx$eval("document.getElementById('rq-size-effect').placeholder"),
                   "Expected d")
})
