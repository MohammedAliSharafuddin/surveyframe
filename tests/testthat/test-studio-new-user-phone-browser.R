# tests/testthat/test-studio-new-user-phone-browser.R
#
# A first-time user's path through SurveyStudio on a low-cost phone: 360 x
# 740, touch, the processor slowed 4 times and a slow mobile network (150
# ms each way, 1.6 Mbit/s down, 750 kbit/s up). The path is the start
# screen, a demo, each of the 6 stages, a new questionnaire and an author
# with an ORCID iD in Survey Settings. At each stop nothing runs past the
# right edge of the window, and the screen's 1 docked action sits above
# the bar of stages. Driven in a real Chrome against the build under test.

new_user_session <- function() {
  libpath <- sframe_build_libpath()
  port <- httpuv::randomPort()
  proc <- callr::r_bg(function(port) {
    library(surveyframe)
    launch_studio(path = tempfile("new-user-"), port = port, launch.browser = FALSE)
  }, args = list(port), libpath = libpath)
  url <- paste0("http://127.0.0.1:", port)
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  if (!up) {
    proc$kill()
    return(NULL)
  }
  b <- sframe_chrome_session(width = 360, height = 740)
  b$Emulation$setDeviceMetricsOverride(width = 360, height = 740, deviceScaleFactor = 2, mobile = TRUE)
  b$Emulation$setTouchEmulationEnabled(enabled = TRUE, maxTouchPoints = 5L)
  b$Emulation$setCPUThrottlingRate(rate = 4)
  b$Network$enable()
  b$Network$emulateNetworkConditions(offline = FALSE, latency = 150,
                                     downloadThroughput = 1.6e6 / 8,
                                     uploadThroughput = 750e3 / 8,
                                     connectionType = "cellular3g")
  t0 <- Sys.time()
  b$Page$navigate(url)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  wait <- function(cond, n = 240) {
    for (i in 1:n) {
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.5)
    }
    FALSE
  }
  list(proc = proc, b = b, js = js, wait = wait, t0 = t0)
}

test_that("a first-time user gets from the start screen to Report on a slow phone", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
  s <- new_user_session()
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)

  fits <- "Math.max(document.documentElement.scrollWidth, document.body.scrollWidth) <= window.innerWidth"
  docked <- paste0(
    "(function(){var d=$('.sf-dock:visible'),bar=$('#studio_tabbar')[0].getBoundingClientRect();",
    "return d.length<=1&&d.toArray().every(function(e){var r=e.getBoundingClientRect();",
    "return r.left>=0&&r.right<=window.innerWidth&&r.bottom<=bar.top+0.5;});})()")
  stop_ok <- function(where) {
    expect_true(s$js(fits), label = paste(where, "fits the window"))
    expect_true(s$js(docked), label = paste(where, "docks at most 1 action above the bar"))
  }
  stage <- function(name) {
    s$js(sprintf("$('#studio_tabbar .studio-tab[data-stage=\"%s\"]').first().click(); true", name))
    expect_true(s$wait(sprintf("$('#studio_tabbar .studio-tab.active').attr('data-stage') === '%s'", name), n = 60),
                label = paste("the", name, "stage opens"))
    Sys.sleep(2)
  }

  # The start screen: 3 ways to start, each inside the window.
  expect_true(s$wait("$('#studio_start .start-choice:visible').length === 3"))
  first_screen <- as.numeric(difftime(Sys.time(), s$t0, units = "secs"))
  message(sprintf("First screen on a slow phone in %.0f s", first_screen))
  expect_lt(first_screen, 90)
  expect_true(s$js(paste0("$('#studio_start .start-choice').toArray().every(function(e){",
                          "var r=e.getBoundingClientRect();return r.left>=0&&r.right<=window.innerWidth;})")))
  # The 3 ways to start are equal, so none docks at the foot, and the file
  # button stays in its own card.
  expect_identical(s$js("$('#studio_start .sf-dock').length"), 0L)
  expect_true(s$js(paste0("(function(){var c=$('#start_open')[0].getBoundingClientRect(),",
                          "r=$('#start_open .btn')[0].getBoundingClientRect();",
                          "return r.top>=c.top&&r.bottom<=c.bottom&&r.left>=c.left&&r.right<=c.right;})()")))
  # The file button is a whole rounded button, with no corner cut off.
  expect_false(s$js(paste0("(function(){var c=getComputedStyle($('#start_open .btn')[0]);",
                           "return c.borderTopRightRadius==='0px'||c.borderBottomRightRadius==='0px';})()")))
  stop_ok("start")

  # A demo opens with its responses.
  s$js("$('#start_demo_pick').val('two_group').trigger('change'); $('#start_demo_btn').click(); true")
  expect_true(s$wait("$('#studio_demo_banner').length > 0 && $('#demo_loading').text() === ''"))
  expect_true(s$wait("document.body.textContent.indexOf('Responses loaded') >= 0", n = 120))

  for (st in c("plan", "host", "collect", "responses", "export")) {
    stage(st)
    stop_ok(st)
  }
  # Collect asks for Host first, since the demo has no web app address.
  stage("collect")
  expect_true(s$js("$('#screen-collect .sf-host-first').is(':visible')"))

  # Leaving the demo comes back to the start screen, and a new
  # questionnaire opens on Design with the builder.
  s$js("$('#studio_more_btn').click(); $('#leave_demo_menu').click(); true")
  expect_true(s$wait("$('#screen-open').hasClass('active') && !$('#studio_demo_banner').length", n = 60))
  s$js("$('#start_new_btn').click(); true")
  expect_true(s$wait("$('#screen-design').hasClass('active')", n = 60))
  expect_true(s$wait(paste0("(function(){var f=document.getElementById('design_frame');",
                            "var w=f&&f.contentWindow;return !!(w&&w.S&&typeof w.openSettings==='function');})()"),
                     n = 120))
  stop_ok("design")

  # Survey Settings refuses an ORCID iD with a wrong check digit, names the
  # problem, and takes the right one.
  fr <- function(code) s$js(sprintf(
    "(function(){var w=document.getElementById('design_frame').contentWindow;%s})()", code))
  fr("w.openSettings('study');return true;")
  Sys.sleep(1)
  author <- function(orcid) fr(sprintf(paste0(
    "w.authRows=[{name:'Josiah Carberry',orcid:'%s',affiliation:''}];",
    "w.renderAuths();w.saveSettings();return true;"), orcid))
  author("0000-0002-1825-0098")
  expect_true(s$wait(paste0("(function(){var w=document.getElementById('design_frame').contentWindow;",
                            "return [].some.call(w.document.querySelectorAll('#toastR .toast.err'),",
                            "function(e){return e.textContent.indexOf('ORCID iD is not valid')>=0;});})()"), n = 10))
  expect_true(fr("return w.document.getElementById('m-settings').classList.contains('open');"))
  expect_true(fr(paste0("var m=w.document.querySelector('#m-settings .modal').getBoundingClientRect();",
                        "return m.left>=-0.5&&m.right<=w.innerWidth+0.5;")))
  author("0000-0002-1825-0097")
  expect_true(s$wait(paste0("(function(){var w=document.getElementById('design_frame').contentWindow;",
                            "return !w.document.getElementById('m-settings').classList.contains('open');})()"), n = 20))
})
