# tests/testthat/test-survey-native-digits-browser.R
# A number question takes the digits of Arabic-Indic, Persian, Devanagari,
# Bengali, Tamil and Thai keyboards as typed on the exported page. Chrome's
# number field refused them in a browser set to English, so the field
# stayed empty and the answer could not be given.
# Typed as key presses in a real Chrome, the way a keyboard sends them.

test_that("digits of other scripts typed into a number question are kept as numbers", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  b <- sframe_chrome_session(width = 1000, height = 800)
  on.exit(b$close(), add = TRUE)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  typed <- list(
    list(lang = "ar", keys = c("\u0661", "\u0662", "\u066B", "\u0665"), want = "12.5"),
    list(lang = "fa", keys = c("\u06F4", "\u06F2"), want = "42"),
    list(lang = "hi", keys = c("\u0968", "\u096B"), want = "25"),
    list(lang = "bn", keys = c("\u09E9", "\u09ED"), want = "37"),
    list(lang = "ta", keys = c("\u0BE7", "\u0BE8"), want = "12"),
    list(lang = "th", keys = c("\u0E58", "\u0E50"), want = "80"),
    list(lang = "en", keys = c("\u0663", "0"), want = "30"),
    list(lang = "en", keys = c("7"), want = "7"))
  for (case in typed) {
    instr <- sframe_instrument(title = "Digits", version = "1.0.0", languages = case$lang, components = list(
      sframe_item("age", "Age", type = "numeric", slider_min = 0, slider_max = 120)))
    path <- tempfile(fileext = ".html")
    suppressMessages(export_survey(instr, path, open = FALSE, preview = TRUE))
    loaded <- b$Page$loadEventFired(wait_ = FALSE)
    b$Page$navigate(paste0("file://", normalizePath(path)), wait_ = FALSE)
    b$wait_for(loaded)
    js("document.getElementById('inp_age').focus()")
    for (k in case$keys) b$Input$dispatchKeyEvent(type = "char", text = k)
    js("document.getElementById('inp_age').dispatchEvent(new Event('change',{bubbles:true}))")
    expect_identical(js("document.getElementById('inp_age').value"), case$want, info = case$lang)
    expect_identical(js("String(responses['age'])"), case$want, info = case$lang)
    unlink(path)
  }
})

test_that("the Shiny survey's number fields take Arabic-Indic and Persian digits too", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  # The script run_survey() and the survey module load, on a page with a
  # number field as shiny::numericInput() writes it.
  path <- tempfile(fileext = ".html")
  on.exit(unlink(path), add = TRUE)
  writeLines(c("<!DOCTYPE html><html lang=\"ar\" dir=\"rtl\"><head><meta charset=\"utf-8\"></head><body>",
               "<input id=\"age\" type=\"number\" class=\"form-control\">",
               "<script>var Shiny = {setInputValue: function() {}};</script>",
               "<script>", sframe_survey_js(), "</script></body></html>"), path, useBytes = TRUE)
  b <- sframe_chrome_session(width = 800, height = 600)
  on.exit(b$close(), add = TRUE)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  loaded <- b$Page$loadEventFired(wait_ = FALSE)
  b$Page$navigate(paste0("file://", normalizePath(path)), wait_ = FALSE)
  b$wait_for(loaded)
  js("document.getElementById('age').focus()")
  for (k in c("\u0661", "\u06F2", "\u066B", "\u0665")) b$Input$dispatchKeyEvent(type = "char", text = k)
  expect_identical(js("document.getElementById('age').value"), "12.5")
  js("document.getElementById('age').value = ''")
  for (k in c("\u0968", "\u096B")) b$Input$dispatchKeyEvent(type = "char", text = k)
  expect_identical(js("document.getElementById('age').value"), "25")
})
