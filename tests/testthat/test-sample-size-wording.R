# tests/testthat/test-sample-size-wording.R
#
# The sample size message read "f2 = 0.15, power 0.8, alpha 0.05" beside a
# Plan dialog that shows .80 and .05. It now reads f squared as f², and power
# and alpha with no leading zero, as the dialog shows them.

test_that("the sample size basis reads f², power .80 and alpha .05", {
  msg <- sframe_sample_size_for_method("regression_linear", 0.15)$message
  expect_match(msg, "f² = 0.15, power .80, alpha .05", fixed = TRUE)
  expect_false(grepl("f2", msg, fixed = TRUE))
  expect_false(grepl("0.8,", msg, fixed = TRUE))
  msg <- sframe_sample_size_for_method("t_test_ind", 0.5, alpha = 0.005)$message
  expect_match(msg, "d = 0.5, power .80, alpha .005", fixed = TRUE)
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
