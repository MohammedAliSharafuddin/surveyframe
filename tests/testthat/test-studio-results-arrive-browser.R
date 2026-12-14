# tests/testthat/test-studio-results-arrive-browser.R
#
# SurveyStudio's Report screen shows a line naming the research question
# that is running, and each result card fills in as its research question
# finishes. The input_types demo has 36 research questions, so its first
# result shows well before its last.

test_that("the Report screen shows results as they arrive", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  libpath <- sframe_build_libpath()
  port <- httpuv::randomPort()
  proc <- callr::r_bg(function(port) {
    options(surveyframe.use_quarto = FALSE)
    library(surveyframe)
    launch_studio(demo = "input_types", screen = "export", path = tempdir(), port = port,
                  launch.browser = FALSE)
  }, args = list(port), libpath = libpath)
  on.exit(proc$kill_tree(), add = TRUE)
  url <- paste0("http://127.0.0.1:", port)
  up <- FALSE
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  skip_if(!up, "Studio did not start")
  b <- sframe_chrome_session(width = 1366, height = 768)
  on.exit(b$close(), add = TRUE)
  # The page records what it shows every 50 ms, so a line or a card that
  # shows briefly is still seen. The recorder is set to run on page load,
  # is put in again once the page loads and on each wait, and starts once
  # per page.
  recorder <- "
    if (!window.sfSeen) {
      window.sfSeen = {running: [], firstCardAt: null, pendingAtFirstCard: null, lastAt: null};
      setInterval(function() {
        var run = document.querySelector('.sf-plan-running');
        if (run && run.innerText) window.sfSeen.running.push(run.innerText.trim());
        var cards = document.querySelectorAll('#export_interpretations_ui .sf-interp-result');
        var pending = document.querySelectorAll('#export_interpretations_ui [data-sf-pending]');
        if (cards.length && window.sfSeen.firstCardAt === null) {
          window.sfSeen.firstCardAt = Date.now();
          window.sfSeen.pendingAtFirstCard = pending.length;
        }
        if (cards.length && !pending.length && window.sfSeen.lastAt === null) window.sfSeen.lastAt = Date.now();
      }, 50);
    }
    true"
  js <- function(code) {
    b$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE,
                       timeout_ = 120)$result$value
  }
  tryCatch(b$Page$addScriptToEvaluateOnNewDocument(source = recorder),
           error = function(e) NULL)
  b$Page$navigate(url)
  for (i in 1:100) {
    ready <- tryCatch(js("document.readyState"), error = function(e) "")
    if (identical(ready, "interactive") || identical(ready, "complete")) break
    Sys.sleep(0.1)
  }
  tryCatch(js(recorder), error = function(e) NULL)
  wait <- function(cond) {
    for (i in 1:400) {
      tryCatch(js(recorder), error = function(e) NULL)
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.5)
    }
    FALSE
  }
  expect_true(wait("window.sfSeen && window.sfSeen.lastAt !== null"))
  seen <- jsonlite::fromJSON(js("JSON.stringify(window.sfSeen)"))
  expect_true(any(grepl("^Running research question [0-9]+ of 36$", seen$running)))
  expect_gt(seen$pendingAtFirstCard, 0)
  expect_lt(seen$firstCardAt, seen$lastAt)
  # The line goes once every result is in.
  expect_true(wait("!document.querySelector('.sf-plan-running')"))
})
