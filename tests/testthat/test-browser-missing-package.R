# tests/testthat/test-browser-missing-package.R
#
# The browser build of SurveyStudio lacks some optional packages. A method
# that needs one says in plain words that it needs R on a computer, both in
# the result and beside the method in the builder's plan. On a computer the
# usual install prompt stays.

test_that("in the browser a missing optional package gives the needs-R-on-a-computer message", {
  old <- options(surveyframe.webr = TRUE)
  on.exit(options(old), add = TRUE)
  e <- tryCatch(surveyframe:::sframe_require_optional("surveyframeNoSuchPkg", "for sentiment analysis."),
                error = function(e) e)
  expect_s3_class(e, "sframe_webr")
  msg <- conditionMessage(e)
  expect_match(msg, "needs R on a computer", fixed = TRUE)
  expect_match(msg, "surveyframeNoSuchPkg", fixed = TRUE)
  expect_match(msg, "browser version of surveyframe", fixed = TRUE)
  expect_false(grepl("Would you like to install", msg, fixed = TRUE))
})

test_that("on a computer a missing optional package keeps the install prompt", {
  old <- options(surveyframe.webr = FALSE)
  on.exit(options(old), add = TRUE)
  e <- tryCatch(surveyframe:::sframe_require_optional("surveyframeNoSuchPkg", "for sentiment analysis."),
                error = function(e) e)
  expect_false(inherits(e, "sframe_webr"))
  msg <- surveyframe:::sframe_missing_package_message("surveyframeNoSuchPkg", "for sentiment analysis.")
  expect_match(msg, "install.packages(\"surveyframeNoSuchPkg\")", fixed = TRUE)
  expect_false(grepl("R on a computer", msg, fixed = TRUE))
})

test_that("an installed optional package passes in the browser too", {
  old <- options(surveyframe.webr = TRUE)
  on.exit(options(old), add = TRUE)
  expect_no_error(surveyframe:::sframe_require_optional("stats", "for anything."))
})

test_that("the builder notes a method whose package the browser build lacks", {
  skip_if_not_installed("V8")
  ctx <- builder_context()
  ctx$eval("BROWSER_MISSING=['tidytext'];")
  expect_match(ctx$get("methodBrowserNote('tidy_sentiment')"), "Needs R on a computer", fixed = TRUE)
  expect_match(ctx$get("methodBrowserNote('tidy_sentiment')"), "tidytext package", fixed = TRUE)
  expect_match(ctx$get("methodBrowserNote('topic_model_lda')"), "tidytext package", fixed = TRUE)
  expect_identical(ctx$get("methodBrowserNote('firth_logistic')"), "")
  expect_identical(ctx$get("methodBrowserNote('t_test')"), "")
  ctx$eval("BROWSER_MISSING=[];")
  expect_identical(ctx$get("methodBrowserNote('tidy_sentiment')"), "")
})
