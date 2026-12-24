# tests/testthat/test-survey-resume-browser.R
#
# A respondent's resume key lives in their browser. The survey's address
# never holds it, the same browser opens the saved answers again, another
# browser opens nothing without the private link, and the key is forgotten
# after Submit and after Start again. Saved pages go to a folder here, so no
# database is needed. Invented data only.

skip_on_cran()
skip_if_not_slow()
skip_if_not_installed("shiny")
skip_if_not_installed("chromote")
skip_if_not_installed("callr")
chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not available")

resume_app <- function(store) {
  libpath <- sframe_build_libpath()
  port <- httpuv::randomPort()
  proc <- callr::r_bg(function(store, port) {
    library(surveyframe)
    ins <- sframe_instrument(title = "Resume", components = list(
      sframe_item("t1", "First", "text", page = 1),
      sframe_item("t2", "Second", "text", page = 2)))
    file_of <- function(key) file.path(store, paste0(key, ".rds"))
    ui <- shiny::fluidPage(sframe_survey_ui("survey"))
    server <- function(input, output, session) {
      sframe_survey_server("survey", ins,
        on_submit = function(r) for (f in list.files(store, full.names = TRUE)) if (identical(readRDS(f)$respondent_id, r$respondent_id)) unlink(f),
        on_page = function(r) saveRDS(r, file_of(r$sframe_resume_key)),
        resume = function(key) if (file.exists(file_of(key))) readRDS(file_of(key)) else NULL,
        discard = function(key) unlink(file_of(key)))
    }
    shiny::runApp(shiny::shinyApp(ui, server), port = port, launch.browser = FALSE)
  }, args = list(store, port), libpath = libpath)
  url <- paste0("http://127.0.0.1:", port, "/")
  for (i in 1:180) {
    if (tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)) break
    Sys.sleep(0.5)
  }
  list(proc = proc, url = url)
}

test_that("the key stays in the browser, and only a copied private link moves it", {
  store <- tempfile("resume")
  dir.create(store)
  on.exit(unlink(store, recursive = TRUE), add = TRUE)
  app <- resume_app(store)
  on.exit(app$proc$kill(), add = TRUE)
  b <- sframe_chrome_session(width = 1000, height = 1200)
  on.exit(b$close(), add = TRUE)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  wait <- function(code) {
    for (i in 1:60) { if (isTRUE(js(code))) return(TRUE); Sys.sleep(0.25) }
    FALSE
  }
  shows <- function(id) sprintf("!!document.getElementById('survey-%s') && document.getElementById('survey-%s').offsetParent !== null", id, id)
  open <- function(url) { b$Page$navigate("about:blank"); Sys.sleep(0.3); b$Page$navigate(url) }
  press <- function(id) js(sprintf("document.getElementById('survey-%s').click()", id))
  field <- function(n) sprintf("!!document.querySelector('[id^=\"survey-sf\"][id$=\"_%s\"]')", n)
  type <- function(n, text) js(sprintf(
    "var e=document.querySelector('[id^=\"survey-sf\"][id$=\"_%s\"]'); e.value='%s'; e.dispatchEvent(new Event('input',{bubbles:true})); e.dispatchEvent(new Event('change',{bubbles:true})); 1", n, text))
  keys <- "Object.keys(localStorage).filter(function(k){return k.indexOf('sframe_resume_')===0;}).length"
  page_two <- "document.body.innerText.indexOf('Copy my private link') >= 0"

  open(app$url)
  expect_true(wait(shows("sf_start")))
  press("sf_start")
  expect_true(wait(field("t1")))
  type("t1", "kept"); Sys.sleep(1)
  expect_equal(js(keys), 0)
  press("sf_next")
  expect_true(wait(page_two))
  expect_true(wait(paste0(keys, " === 1")))
  # The address and the page's text hold no key.
  key <- js("localStorage.getItem(Object.keys(localStorage).filter(function(k){return k.indexOf('sframe_resume_')===0;})[0])")
  expect_match(key, "^[A-Za-z0-9]{32}$")
  expect_identical(js("location.href"), app$url)
  expect_false(js(sprintf("document.documentElement.innerHTML.indexOf('%s') >= 0", key)))

  # The same browser opens the plain address on page 2, with the answers.
  open(app$url)
  expect_true(wait(page_two))
  expect_true(wait(field("t2")))

  # Copy my private link hands over the address with the key after the #.
  js("window.copied=''; Object.defineProperty(navigator,'clipboard',{configurable:true,value:{writeText:function(t){window.copied=t; return Promise.resolve();}}}); 1")
  js("Array.prototype.filter.call(document.querySelectorAll('button'),function(x){return x.textContent==='Copy my private link';})[0].click()")
  expect_true(wait("document.body.innerText.indexOf('Copied. Keep this link to yourself.') >= 0"))
  link <- js("window.copied")
  expect_identical(link, paste0(app$url, "#resume=", key))

  # Another browser: nothing opens from the plain address, the link opens
  # the answers, and the key leaves the address at once.
  js("localStorage.clear()")
  open(app$url)
  expect_true(wait(shows("sf_start")))
  Sys.sleep(1)
  expect_false(js(page_two))
  open(link)
  expect_true(wait(page_two))
  expect_identical(js("location.href"), app$url)

  # Submit forgets the key. The old link then opens the survey from the start.
  type("t2", "done"); Sys.sleep(1)
  press("sf_next")
  expect_true(wait(paste0(keys, " === 0")))
  expect_length(list.files(store), 0L)
  open(link)
  expect_true(wait(shows("sf_start")))
  expect_true(wait("!!document.querySelector('.shiny-notification')"))
  expect_equal(js("document.querySelectorAll('.shiny-notification').length"), 1)
  expect_true(wait(paste0(keys, " === 0")))

  # Start again forgets the key and deletes the saved answers.
  press("sf_start")
  expect_true(wait(field("t1")))
  type("t1", "again"); Sys.sleep(1)
  press("sf_next")
  expect_true(wait(page_two))
  expect_length(list.files(store), 1L)
  press("sf_start_again")
  expect_true(wait(paste0(keys, " === 0")))
  expect_true(wait(field("t1")))
  expect_length(list.files(store), 0L)
})
