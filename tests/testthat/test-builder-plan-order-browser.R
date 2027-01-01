# tests/testthat/test-builder-plan-order-browser.R
#
# Plan in a real Chrome. Where the 2 panes stack, as on a phone, Research
# questions comes first, and the page order matches the screen order, so a
# screen reader and the Tab key meet the questions first too. On a wide
# screen Variables and model stays on the left. The Model builder sits in a
# closed block at every width, and opens by itself when the study already
# holds a model.
#
# Skipped on CRAN and wherever chromote or Chrome is unavailable.

skip_on_cran()
skip_if_not_slow()
skip_if_not_installed("chromote")
chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome),
        "Chrome not available")

po_order <- "[].map.call(document.querySelector('.an-split').children,function(e){return e.className})"

po_open <- function(width, height, instrument = sframe_demo("two_group")$instrument) {
  s <- ui2_builder(instrument, width = width, height = height)
  expect_true(ui2_wait(s, "typeof setMode==='function' && S.items.length>0", 10))
  ui2_js(s, "setMode('analyse');1")
  s
}

test_that("on a phone Research questions comes first, in the page order too", {
  s <- po_open(390, 844)
  expect_identical(unlist(ui2_js(s, po_order)), c("an-rqs", "an-vars"))
  # On screen the questions stand above the variables.
  top <- function(sel) ui2_js(s, sprintf("document.querySelector('%s').getBoundingClientRect().top", sel))
  expect_lt(top(".an-rqs"), top(".an-vars"))
})

test_that("on a wide screen Variables and model stays on the left", {
  s <- po_open(1280, 900)
  expect_identical(unlist(ui2_js(s, po_order)), c("an-vars", "an-rqs"))
  left <- function(sel) ui2_js(s, sprintf("document.querySelector('%s').getBoundingClientRect().left", sel))
  expect_lt(left(".an-vars"), left(".an-rqs"))
})

test_that("the order follows the width when the window changes", {
  s <- po_open(1280, 900)
  s$Emulation$setDeviceMetricsOverride(width = 390, height = 844, deviceScaleFactor = 1, mobile = FALSE)
  expect_true(ui2_wait(s, sprintf("%s[0]==='an-rqs'", po_order), 5))
  s$Emulation$setDeviceMetricsOverride(width = 1280, height = 900, deviceScaleFactor = 1, mobile = FALSE)
  expect_true(ui2_wait(s, sprintf("%s[0]==='an-vars'", po_order), 5))
})

test_that("the Model builder is closed until it is opened, and named for its models", {
  for (w in c(390, 1280)) {
    s <- po_open(w, 900)
    expect_identical(ui2_js(s, "document.getElementById('mbBlock').tagName"), "DETAILS")
    expect_false(ui2_js(s, "document.getElementById('mbBlock').open"))
    expect_match(ui2_js(s, "document.querySelector('#mbBlock > summary').textContent"),
                 "Model builder, for CFA, SEM and PLS models", fixed = TRUE)
  }
})

test_that("the Model builder opens by itself when the study holds a model", {
  s <- po_open(1280, 900, sframe_demo("sem_pls")$instrument)
  expect_true(ui2_js(s, "S.models.length>0"))
  expect_true(ui2_js(s, "document.getElementById('mbBlock').open"))
})

ui2_close()
