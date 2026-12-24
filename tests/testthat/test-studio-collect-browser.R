# tests/testthat/test-studio-collect-browser.R
#
# SurveyStudio's Collect screen: the survey file to deploy, the
# Google Sheets Apps Script collector with its setup steps, and the way on
# to reading the sheet's responses. Driven in a real Chrome against the build
# under test. The downloads are fetched from their links in the page.

test_that("collect is a Studio screen launch_studio() accepts", {
  expect_true("collect" %in% sframe_studio_screens())
  expect_identical(sframe_studio_screen("collect"), "collect")
})

test_that("the Collect screen downloads the survey and its collector", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  # The child loads the build under test with library(), never load_all().
  libpath <- sframe_build_libpath()
  port <- httpuv::randomPort()
  proc <- callr::r_bg(function(port) {
    library(surveyframe)
    launch_studio(demo = "likert_scale", screen = "collect", path = tempdir(), port = port,
                  launch.browser = FALSE)
  }, args = list(port), libpath = libpath)
  on.exit(proc$kill(), add = TRUE)
  url <- paste0("http://127.0.0.1:", port)
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  skip_if(!up, "Studio did not start")
  b <- sframe_chrome_session(width = 1280, height = 900)
  on.exit(b$close(), add = TRUE)
  b$Page$navigate(url)
  js <- function(code) {
    b$Runtime$evaluate(code, returnByValue = TRUE, awaitPromise = TRUE)$result$value
  }
  wait <- function(cond) {
    for (i in 1:300) {
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.5)
    }
    FALSE
  }
  fetch <- function(id) {
    js(paste0("fetch($('#", id, "').attr('href')).then(function(r) { return r.text(); })"))
  }

  expect_true(wait("$('#screen-collect').hasClass('active')"))
  # The screen is active in the page as served, before Shiny connects. The
  # server's first flush sets the web app address from the instrument (empty
  # for this demo), so an address typed before that arrives is wiped and the
  # Host test below counts for no address. Wait for the first output values.
  expect_true(wait(paste0(
    "!!(window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected() && ",
    "Shiny.shinyapp.$values && 'host_passed' in Shiny.shinyapp.$values) && ",
    "!$('html').hasClass('shiny-busy')")))
  # The survey file is locked until the Host test passes.
  expect_true(wait("$('#collect_survey_dl_locked').is(':visible')"))
  expect_false(js("$('#collect_survey_dl').is(':visible')"))

  endpoint <- "https://script.google.com/macros/s/TESTDEPLOYMENT/exec"
  sheet <- "https://docs.google.com/spreadsheets/d/TESTSHEET"
  # The sheet route's 8 steps show, and the PostgreSQL route's stay hidden
  # until it is chosen.
  expect_identical(js("$('#host-sheet-card .sf-stepper > li').length"), 8L)
  # The Host screen is not the active one here, so read the route rule
  # itself: the sheet card is shown and the PostgreSQL card is hidden.
  route_shown <- function(id) js(paste0(
    "getComputedStyle(document.getElementById('", id, "')).display !== 'none'"))
  expect_true(route_shown("host-sheet-card"))
  expect_false(route_shown("host-pg-card"))
  expect_false(route_shown("collect-pg-card"))
  js(paste0("$('#collect_endpoint').val('", endpoint, "').trigger('change'); true"))
  # With the web app address in, Collect points to the Host test, and the
  # survey link to share shows once a test reply for that address passes.
  expect_true(wait("$('#screen-collect .sf-test-first').is(':visible')"))
  expect_false(js("$('#collect_survey_link').is(':visible')"))
  js(paste0("Shiny.setInputValue('host_test_result', { url: '", endpoint, "', ok: true,",
            " reply: { status: 'ok', test: true, literal: true, missing: [], responses: 0 } },",
            " { priority: 'event' }); true"))
  expect_true(wait("$('#collect_survey_link').is(':visible')"))
  expect_false(js("$('#screen-collect .sf-test-first').is(':visible')"))
  expect_true(wait("!!$('#collect_survey_dl').attr('href') && $('#collect_survey_dl').attr('href') !== '#'"))
  expect_false(js("$('#collect_survey_dl_locked').is(':visible')"))
  js(paste0("$('#collect_sheet_url').val('", sheet, "').trigger('change'); true"))
  Sys.sleep(1.5)

  survey <- fetch("collect_survey_dl")
  expect_match(survey, "<!doctype html>", ignore.case = TRUE)
  expect_match(survey, endpoint, fixed = TRUE)
  # The survey keeps a failed send and retries it on the next open, as one
  # exported from R does (the outbox from ad9655b).
  expect_match(survey, "outbox", fixed = TRUE)
  survey_disposition <- js("fetch($('#collect_survey_dl').attr('href')).then(function(r) { return r.headers.get('content-disposition'); })")
  expect_match(survey_disposition, "filename=.+[.]html", perl = TRUE)

  # The sheet route sits on Host.
  js("$('.studio-nav-item a[data-tab=\"host\"], .studio-tab[data-stage=\"host\"]').filter(':visible').first().click(); true")
  expect_true(wait("$('#screen-host').hasClass('active')"))
  expect_true(wait("!!$('#collect_gs_dl').attr('href') && $('#collect_gs_dl').attr('href') !== '#'"))
  script <- fetch("collect_gs_dl")
  expect_match(script, "doPost", fixed = TRUE)
  expect_match(script, sheet, fixed = TRUE)
  script_disposition <- js("fetch($('#collect_gs_dl').attr('href')).then(function(r) { return r.headers.get('content-disposition'); })")
  expect_match(script_disposition, "filename=.+_collector[.]gs", perl = TRUE)

  # The steps end on the screen that reads the sheet, with the sheet given.
  steps <- js("$('#screen-host').text()")
  expect_match(steps, "Who has access", fixed = TRUE)
  js("$('.studio-nav-item a[data-tab=\"collect\"], .studio-tab[data-stage=\"collect\"]').filter(':visible').first().click(); true")
  expect_true(wait("$('#screen-collect').hasClass('active')"))
  js("$('#screen-collect [data-tab=\"responses\"]').first().click(); true")
  expect_true(wait("$('#screen-responses').hasClass('active')"))
  expect_true(wait(paste0("$('#sheet_url').val() === '", sheet, "'")))
})
