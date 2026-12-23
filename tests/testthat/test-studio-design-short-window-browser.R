# tests/testthat/test-studio-design-short-window-browser.R
#
# MAS's laptop at 125%: Chrome gave the page about 1085 by 426 px. Design
# showed its heading twice, the save state read "No chang...", the closed
# property panel kept an empty column a third of the builder wide, and the
# builder ran past the window's foot, so the page scrolled around a builder
# that scrolls inside. Each is checked here at that size.

test_that("Design fits a 1085 by 426 window with 1 heading, the save state whole and no empty column", {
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
    launch_studio(path = tempdir(), port = port, launch.browser = FALSE)
  }, args = list(port), libpath = libpath)
  on.exit(proc$kill_tree(), add = TRUE)
  url <- paste0("http://127.0.0.1:", port)
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  skip_if(!up, "Studio did not start")
  b <- sframe_chrome_session(width = 1085, height = 426)
  on.exit(b$close(), add = TRUE)
  b$Emulation$setDeviceMetricsOverride(width = 1085, height = 426, deviceScaleFactor = 1.25, mobile = FALSE)
  b$Page$navigate(url)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  wait <- function(cond, n = 120) {
    for (i in 1:n) {
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.5)
    }
    FALSE
  }
  expect_true(wait("$('#start_new_btn').is(':visible')"))
  js("$('#start_new_btn').click(); true")
  expect_true(wait("$('#screen-design').hasClass('active')", n = 30))
  expect_true(wait("!!document.getElementById('design_frame').contentWindow.S", n = 60))
  Sys.sleep(1.5)
  s <- js(paste0(
    "(function(){var f=document.getElementById('design_frame');var fr=f.getBoundingClientRect();",
    "var t=document.getElementById('design_title');var st=document.getElementById('design_saved');",
    "var d=f.contentDocument;var sh=d.querySelector('.build-shell').getBoundingClientRect();",
    "var cv=d.querySelector('.canvas').getBoundingClientRect();var ins=d.querySelector('.inspector');",
    "return {page:document.documentElement.scrollHeight,inner:innerHeight,frameBottom:fr.bottom,frameH:fr.height,",
    "titleShown:t.getBoundingClientRect().width>1,saveClipped:st.scrollWidth>st.clientWidth+1,",
    "saveText:st.textContent,insOpen:ins.classList.contains('open'),gap:sh.right-cv.right};})()"))
  # The page ends at the window's foot, and the builder is still usable.
  expect_lte(s$page, s$inner + 1)
  expect_lte(s$frameBottom, s$inner + 1)
  expect_gte(s$frameH, 200)
  # The head row names the screen, so Design shows no second heading.
  expect_false(s$titleShown)
  expect_false(s$saveClipped, label = s$saveText)
  # With the property panel closed the canvas reaches the builder's edge.
  expect_false(s$insOpen)
  expect_lte(abs(s$gap), 2)
})
