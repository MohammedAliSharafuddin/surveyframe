# tests/testthat/test-studio-charts-stay-open-browser.R
#
# Walkthrough finding W12. Charts are drawn to the width of the results
# column, and a width change cleared them so they could be drawn again. Only
# the charts then in view came back, and a chart the reader had opened
# further down the page was shut. Every chart that was open is drawn again.

test_that("every open chart is drawn again after the window changes width", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  skip_if_not_installed("httpuv")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  libpath <- sframe_build_libpath()
  port <- httpuv::randomPort()
  proc <- callr::r_bg(function(port) {
    library(surveyframe)
    launch_studio(demo = "correlation_regression", screen = "analysis", path = tempdir(), port = port,
                  launch.browser = FALSE)
  }, args = list(port), libpath = libpath)
  on.exit(proc$kill_tree(), add = TRUE)
  url <- paste0("http://127.0.0.1:", port)
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  skip_if(!up, "Studio did not start")
  b <- sframe_chrome_session(width = 1280, height = 600)
  on.exit(b$close(), add = TRUE)
  b$Page$navigate(url)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE,
                                          timeout_ = 120)$result$value
  wait <- function(cond, n = 300) {
    for (i in 1:n) {
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.5)
    }
    FALSE
  }
  slots <- "#analysis_results_output .sf-chart-slot"
  expect_true(wait(sprintf("document.querySelectorAll('%s').length >= 4", slots)))
  # Open every chart at once, as a reader pressing Show chart down the page.
  js(sprintf("(function(){document.querySelectorAll('%s .sf-show-chart').forEach(function(b){b.click();});return true;})()", slots))
  expect_true(wait(sprintf("[].every.call(document.querySelectorAll('%s'), function(s){return s.getAttribute('data-drawn')==='true'&&!!s.querySelector('img');})", slots)))
  js("window.scrollTo(0, 0); var m = document.querySelector('.studio-main'); if (m) m.scrollTop = 0; true")
  below <- js(sprintf("[].filter.call(document.querySelectorAll('%s'), function(s){return s.getBoundingClientRect().top > innerHeight + 200;}).length", slots))
  expect_gt(below, 0)
  # Each drawn chart is marked, so a chart drawn again can be told apart.
  js(sprintf("document.querySelectorAll('%s img').forEach(function(i){i.setAttribute('data-old','1');}); true", slots))
  # A window narrow enough that charts are drawn smaller, as a laptop window
  # dragged narrower or a tablet turned upright.
  b$Emulation$setDeviceMetricsOverride(width = 760, height = 600, deviceScaleFactor = 1, mobile = FALSE)
  # Every chart is drawn again, those below the window too.
  expect_true(wait(sprintf(paste0("[].every.call(document.querySelectorAll('%s'), function(s){",
    "var i=s.querySelector('img');return s.getAttribute('data-drawn')==='true'&&!!i&&!i.hasAttribute('data-old');})"), slots)))
})
