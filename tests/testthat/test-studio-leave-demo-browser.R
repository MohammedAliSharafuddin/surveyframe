# tests/testthat/test-studio-leave-demo-browser.R
#
# Start a new questionnaire straight after leaving a demo. SurveyBuilder
# reports that it is empty some time after Studio clears it, 1 second or more
# on a slow phone. Studio went by the report before that one, so it warned of
# unsaved changes when there were none, and Design did not open.

test_that("a new questionnaire opens at once after a demo, and still asks about a real draft", {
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
    library(surveyframe)
    launch_studio(path = tempfile("leave-demo-"), port = port, launch.browser = FALSE)
  }, args = list(port), libpath = libpath)
  on.exit(proc$kill(), add = TRUE)
  url <- paste0("http://127.0.0.1:", port)
  up <- FALSE
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  skip_if(!up, "Studio did not start")
  b <- sframe_chrome_session(width = 1280, height = 800)
  on.exit(b$close(), add = TRUE, after = FALSE)
  b$Page$navigate(url)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  wait <- function(cond, n = 120) {
    for (i in 1:n) {
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.25)
    }
    FALSE
  }
  flag <- function(name) sprintf("Shiny.shinyapp.$inputValues['%s']", name)

  expect_true(wait("$('#studio_start .start-choice:visible').length === 3", n = 240))
  js("$('#start_demo_pick').val('two_group').trigger('change'); $('#start_demo_btn').click(); true")
  expect_true(wait("$('#studio_demo_banner').length > 0 && $('#demo_loading').text() === ''"))
  expect_true(wait(paste(flag("design_has_draft"), "=== true")))

  # A slow builder: each report of its state arrives 3 seconds late.
  js(paste0("(function(){var w=document.getElementById('design_frame').contentWindow,now=w.studioPostState;",
            "w.slowReports=true;w.studioPostState=function(){if(w.slowReports)setTimeout(now,3000);else now();};",
            "return true;})()"))
  js("$('#studio_more_btn').click(); $('#leave_demo_menu').click(); true")
  expect_true(wait("$('#screen-open').hasClass('active') && !$('#studio_demo_banner').length"))
  # A report about the demo that was already on its way.
  js(paste0("document.getElementById('design_frame').contentWindow.studioPost(",
            "{type:'state',undo:false,redo:false,saveDisabled:false,dirty:false,items:4,label:'Saved'}); true"))
  Sys.sleep(0.3)
  expect_false(js(flag("design_has_draft")))
  js("$('#start_new_btn').click(); true")
  expect_true(wait("$('#screen-design').hasClass('active')", n = 10))
  expect_identical(js("$('.modal:visible').length"), 0L)

  # A question added to the new questionnaire is a draft, and Studio asks.
  Sys.sleep(3.5)
  js(paste0("(function(){var w=document.getElementById('design_frame').contentWindow;w.slowReports=false;",
            "w.S.items.push({id:'q1',label:'A new question',type:'text'});w.studioPostState();return true;})()"))
  expect_true(wait(paste(flag("design_has_draft"), "=== true"), n = 20))
  js("$('.studio-more-new').first().click(); true")
  expect_true(wait("$('.modal:visible').text().indexOf('Start a new questionnaire?') >= 0", n = 40))
})
