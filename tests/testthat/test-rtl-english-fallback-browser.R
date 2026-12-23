# tests/testthat/test-rtl-english-fallback-browser.R
#
# A survey in Persian or Dhivehi has no interface strings of its own and
# shows the English ones. Set right to left, the progress line "1 of 2
# answered" read "of 2 answered 1". The line now takes its direction from
# its own words, and an Arabic page keeps its own order.

test_that("the English progress line reads in order on a Persian and a Dhivehi page", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  b <- sframe_chrome_session(width = 900, height = 800)
  on.exit(b$close(), add = TRUE)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  # Where "1" and "answered" sit on the line, from the rendered text.
  where <- "(function(){var el=document.getElementById('progTitle');var n=el.firstChild;var s=n.textContent;
    function x(i){var r=document.createRange();r.setStart(n,i);r.setEnd(n,i+1);return r.getBoundingClientRect().left;}
    var d=s.search(/[0-9]/), a=s.indexOf('answered');
    return {text:s, digit:x(d), word:a<0?null:x(a)};})()"
  for (lang in c("fa", "dv", "ar")) {
    instr <- sframe_instrument(title = "Order", version = "1.0.0", languages = lang, components = list(
      sframe_item("q1", "First", type = "text"),
      sframe_item("q2", "Second", type = "text")))
    path <- tempfile(fileext = ".html")
    suppressMessages(export_survey(instr, path, open = FALSE, preview = TRUE))
    loaded <- b$Page$loadEventFired(wait_ = FALSE)
    b$Page$navigate(paste0("file://", normalizePath(path)), wait_ = FALSE)
    b$wait_for(loaded)
    js("(function(){var b=document.querySelector('#startBtn,.start-btn,button[data-act=start]');if(b)b.click();})()")
    js("(function(){var i=document.getElementById('inp_q1');i.value='yes';i.dispatchEvent(new Event('input',{bubbles:true}));i.dispatchEvent(new Event('change',{bubbles:true}));})()")
    Sys.sleep(0.3)
    expect_identical(js("document.documentElement.dir"), "rtl", info = lang)
    w <- js(where)
    if (lang == "ar") {
      expect_false(grepl("answered", w$text, fixed = TRUE))
      expect_identical(js("document.getElementById('progTitle').getAttribute('dir')"), "auto")
    } else {
      expect_identical(w$text, "1 of 2 answered", info = lang)
      expect_lt(w$digit, w$word)
    }
    unlink(path)
  }
})
