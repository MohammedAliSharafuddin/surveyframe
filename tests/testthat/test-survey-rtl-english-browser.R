# tests/testthat/test-survey-rtl-english-browser.R
# A right-to-left page in a language with no wording set of its own (here
# Dhivehi) shows English messages. Laid out right to left, their full stop
# went to the start of the line: ".This question is required". The
# messages now take their direction from their own text.

test_that("an English message on a right-to-left page keeps its full stop at the end", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  instr <- sframe_instrument(title = "Direction", version = "1.0.0", languages = "dv", components = list(
    sframe_choice_set("yn", values = c("y", "n"), labels = c("Yes", "No")),
    sframe_item("q", "A question", type = "single_choice", choice_set = "yn", required = TRUE),
    sframe_item("q2", "Another question", type = "text", page = 2)))
  path <- tempfile(fileext = ".html")
  on.exit(unlink(path), add = TRUE)
  suppressMessages(export_survey(instr, path, open = FALSE, preview = TRUE))
  b <- sframe_chrome_session(width = 360, height = 780)
  on.exit(b$close(), add = TRUE)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  loaded <- b$Page$loadEventFired(wait_ = FALSE)
  b$Page$navigate(paste0("file://", normalizePath(path)), wait_ = FALSE)
  b$wait_for(loaded)
  expect_identical(js("document.documentElement.dir"), "rtl")
  # Next with the required question unanswered shows both messages.
  js("(function(){var s=[].slice.call(document.querySelectorAll('button')).filter(function(x){return x.offsetParent!==null;}); s[s.length-1].click(); return 1;})()")
  Sys.sleep(0.4)
  # Where the last character (the full stop) sits against the first letter.
  stop_after_text <- function(id) js(sprintf(
    "(function(){var el=document.getElementById('%s');var n=el.firstChild;var s=n.textContent;
      var r1=document.createRange();r1.setStart(n,0);r1.setEnd(n,1);
      var r2=document.createRange();r2.setStart(n,s.length-1);r2.setEnd(n,s.length);
      return r2.getBoundingClientRect().left>r1.getBoundingClientRect().left;})()", id))
  expect_match(js("document.getElementById('err_q').textContent"), "required.$")
  expect_true(stop_after_text("err_q"))
  expect_true(stop_after_text("survey-err"))
})
