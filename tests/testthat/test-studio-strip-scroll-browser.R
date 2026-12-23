# tests/testthat/test-studio-strip-scroll-browser.R
#
# Walkthrough finding W2. The 64 px icon menu showed 10 of its 15 icons in
# a window about 550 px tall, and the rest could not be reached. The strip
# now scrolls, and the label of an icon still shows beside it, inside the
# window, wherever the strip is scrolled to.

strip_state <- function(b) {
  ui2_js(b, paste0(
    "(function(){var s=document.querySelector('.studio-sidebar');",
    "var items=[...s.querySelectorAll('.studio-nav-item a')].filter(a=>a.offsetParent!==null);",
    "var last=items[items.length-1];last.scrollIntoView({block:'end'});",
    "var r=last.getBoundingClientRect();",
    "return {n:items.length,overflow:getComputedStyle(s).overflowY,width:s.getBoundingClientRect().width,",
    "lastTop:r.top,lastBottom:r.bottom,inner:innerHeight,scrolls:s.scrollHeight>s.clientHeight};})()"))
}

label_state <- function(b) {
  ui2_js(b, paste0(
    "new Promise(function(done){var s=document.querySelector('.studio-sidebar');",
    "var items=[...s.querySelectorAll('.studio-nav-item a')].filter(a=>a.offsetParent!==null);",
    "var a=items[items.length-1];a.focus();setTimeout(function(){requestAnimationFrame(function(){",
    "var l=a.querySelector('.nav-label');var lr=l.getBoundingClientRect(),ar=a.getBoundingClientRect();",
    "done({shown:getComputedStyle(l).display!=='none',left:lr.left,right:lr.right,top:lr.top,bottom:lr.bottom,",
    "mid:(lr.top+lr.bottom)/2,icon:(ar.top+ar.bottom)/2,inner:innerHeight,outer:innerWidth});});},600);})"), await = TRUE)
}

test_that("the icon strip scrolls to its last icon in a short window, and the label shows beside it", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  skip_if_not_installed("httpuv")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
  on.exit(ui1_close(), add = TRUE)

  # Design at about the owner's own window, where the strip is the menu.
  b <- ui1_studio("likert_scale", "design", width = 1338, height = 550)
  expect_true(ui2_wait(b, "$('.studio-shell').hasClass('studio-strip')", 30))
  s <- strip_state(b)
  expect_equal(s$width, 64)
  expect_identical(s$overflow, "auto")
  expect_true(s$scrolls)
  expect_gte(s$lastTop, 0)
  expect_lte(s$lastBottom, s$inner)
  l <- label_state(b)
  expect_true(l$shown)
  expect_gte(l$left, 56)
  expect_lte(l$right, l$outer)
  expect_gte(l$top, 0)
  expect_lte(l$bottom, l$inner)
  expect_lt(abs(l$mid - l$icon), 2)

  # From 900 to 1279 px every screen has the strip, in a short window too.
  for (w in c(900, 1024, 1279)) {
    b <- ui1_studio("likert_scale", "design", width = w, height = 550)
    for (screen in c("open", "design", "quality", "analysis", "export")) {
      ui1_screen(b, screen)
      s <- strip_state(b)
      info <- sprintf("%s at %d px", screen, w)
      expect_equal(s$width, 64, info = info)
      expect_gte(s$lastTop, 0)
      expect_lte(s$lastBottom, s$inner + 0.5)
      l <- label_state(b)
      expect_true(l$shown, info = info)
      expect_lte(l$bottom, l$inner, label = info)
      expect_lt(abs(l$mid - l$icon), 2, label = info)
    }
  }
})
