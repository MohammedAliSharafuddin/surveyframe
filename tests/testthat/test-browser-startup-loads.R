# tests/testthat/test-browser-startup-loads.R
#
# In the browser build, SurveyStudio tells the builder which optional
# packages the bundle lacks. It must find out without loading them: with
# all 6 loaded at the start of every session, the 0.4.4 preview's report
# and plan downloads failed because commonmark's library would not load.
# Run in a fresh R, so no other test has loaded the packages first.

test_that("a browser session starts without loading the optional method packages", {
  skip_on_cran()
  skip_if_not_installed("callr")
  src <- sframe_build_source()
  skip_if(!nzchar(src), "package source not found")
  optional <- c("tidytext", "topicmodels", "stm", "quanteda", "igraph", "logistf")
  out <- callr::r(function(src, optional) {
    pkgload::load_all(src, quiet = TRUE)
    options(surveyframe.webr = TRUE)
    before <- optional %in% loadedNamespaces()
    shiny::testServer(surveyframe:::sframe_studio_app(), session$flushReact())
    list(before = before, after = optional %in% loadedNamespaces())
  }, args = list(src = src, optional = optional))
  expect_false(any(out$before))
  expect_identical(optional[out$after], character(0))
  # The test means something only where some of them are installed.
  expect_true(any(nzchar(vapply(optional, function(p) system.file(package = p), ""))))
})
