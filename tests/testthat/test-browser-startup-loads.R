# tests/testthat/test-browser-startup-loads.R
#
# In the browser build, SurveyStudio tells the builder which optional
# packages the bundle lacks. It must find out without loading them: with
# all 6 loaded at the start of every session, the 0.4.4 preview's report
# and plan downloads failed because commonmark's library would not load.
# Run in a fresh R on the build under test, so no other test has loaded
# the packages first.

test_that("a browser session starts without loading the optional method packages", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("callr")
  optional <- c("tidytext", "topicmodels", "stm", "quanteda", "igraph", "logistf")
  out <- callr::r(function(optional) {
    library(surveyframe)
    options(surveyframe.webr = TRUE)
    before <- optional %in% loadedNamespaces()
    shiny::testServer(surveyframe:::sframe_studio_app(), session$flushReact())
    list(before = before, after = optional %in% loadedNamespaces())
  }, args = list(optional = optional), libpath = sframe_build_libpath())
  expect_false(any(out$before))
  expect_identical(optional[out$after], character(0))
  # The test means something only where some of them are installed.
  expect_true(any(nzchar(vapply(optional, function(p) system.file(package = p), ""))))
})
