# tests/testthat/test-studio-amend-own-tab-browser.R
#
# Finding 85, in a real Chrome. The matrix_likert demo has a history, so Save
# to Studio from the editor in its own tab needs an amendment. The own tab
# asks for it with its own dialog, and the answer given there updates Studio
# with no trip back to Studio's tab.

test_that("the own tab asks for the amendment and Studio records the answer", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  skip_if_not_installed("httpuv")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
  on.exit(ui1_close(), add = TRUE)

  b <- ui1_studio("matrix_likert", "design")
  expect_true(ui2_wait(b, paste0(
    "document.getElementById('design_frame').contentWindow.S &&",
    "document.getElementById('design_frame').contentWindow.S.items.length > 0"), 30))
  # Only the tab this click opens: a tab another test left open has the same address.
  before <- vapply(b$parent$Target$getTargets()$targetInfos, function(t) t$targetId, "")
  b$Runtime$evaluate("document.getElementById('design_newtab').click()", userGesture = TRUE)
  expect_true(ui2_wait(b, "!document.getElementById('design_tab_note').hidden", 10))

  tab_target <- NULL
  for (i in 1:40) {
    targets <- b$parent$Target$getTargets()$targetInfos
    hit <- Filter(function(t) identical(t$type, "page") &&
                    grepl("window=tab", t$url, fixed = TRUE) &&
                    !(t$targetId %in% before), targets)
    if (length(hit)) { tab_target <- hit[[1]]$targetId; break }
    Sys.sleep(0.25)
  }
  expect_false(is.null(tab_target))
  tab <- chromote::ChromoteSession$new(parent = b$parent, targetId = tab_target)
  on.exit(try(tab$close(), silent = TRUE), add = TRUE)
  expect_true(ui2_wait(tab, "typeof STUDIO_TAB !== 'undefined' && STUDIO_TAB && S.items.length > 0", 20))

  # A wording change, saved from the tab.
  ui2_js(tab, "S.items[0].label = 'A reworded first question'; dirty = true; saveSframe(); 1")
  expect_true(ui2_wait(tab, "document.getElementById('m-amend').classList.contains('open')", 20))
  expect_match(ui2_js(tab, "document.getElementById('am-lead').textContent"), "Saved from Design")
  expect_true(nzchar(ui2_js(tab, "document.getElementById('am-version').value")))

  ui2_js(tab, paste0("document.getElementById('am-text').value = 'Clearer wording after the pilot.';",
                     "document.getElementById('am-dev').value = 'The first question was reworded.';",
                     "resAmend(true); 1"))
  expect_true(ui2_wait(tab, "!dirty", 20))
  expect_false(ui2_js(tab, "document.getElementById('m-amend').classList.contains('open')"))
  # Studio holds the amended questionnaire, and its own dialog has closed.
  expect_true(ui2_wait(b, "studioDesignText && studioDesignText.indexOf('A reworded first question') > 0", 20))
  expect_true(ui2_wait(b, "$('.modal.show').length === 0", 10))
})
