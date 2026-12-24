# tests/testthat/test-pls-bootstrap-failed.R
#
# In the browser seminr's bootstrap cannot start, and the PLS result then
# reported its paths with no interval and no p value and no word why: the
# reason was kept only in a table note that SurveyStudio did not show. A
# failed bootstrap is now a plain warning beside the result, and Studio shows
# a model table's note under it as the reports do. The bootstrap is made to
# fail here as it fails in the browser. Demo data only.

skip_if_not_installed("seminr")

pbf_result <- function() {
  d <- sframe_demo("sem_pls", preview = FALSE)
  testthat::local_mocked_bindings(
    bootstrap_model = function(...) stop("cannot open the connection"),
    .package = "seminr")
  res <- run_analysis_plan(d$responses, d$instrument)
  Filter(function(z) identical(z$test, "pls_sem_fit"), res)[[1]]
}

test_that("a PLS result says beside it that the bootstrap could not run", {
  r <- pbf_result()
  expect_false("ci_lower" %in% names(r$table) && any(!is.na(r$table$ci_lower)))
  expect_match(r$advisory, "bootstrap could not be run", fixed = TRUE)
  expect_match(r$advisory, "no interval or p value", fixed = TRUE)
  # The note is plain: the R error is not in the respondent-facing words.
  expect_false(grepl("cannot open the connection", r$advisory, fixed = TRUE))
})

test_that("SurveyStudio shows a model table's note under the table", {
  skip_if_not_installed("shiny")
  r <- pbf_result()
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  html <- as.character(env$studio_result_tables(r, "RQ8"))
  expect_match(html, "mode A composites", fixed = TRUE)
  expect_match(html, "bootstrap could not be run", fixed = TRUE)
})

test_that("a PLS result with its bootstrap gives no such warning", {
  d <- sframe_demo("sem_pls", preview = FALSE)
  res <- run_analysis_plan(d$responses, d$instrument)
  r <- Filter(function(z) identical(z$test, "pls_sem_fit"), res)[[1]]
  expect_false(grepl("bootstrap could not be run", r$advisory %||% "", fixed = TRUE))
})
