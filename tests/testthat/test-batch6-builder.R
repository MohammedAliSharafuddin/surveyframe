# tests/testthat/test-batch6-builder.R
#
# Builder findings from the preview retest of the matrix_likert demo.
# 90: a reload, or the editor opened in its own tab, offered an Autosaved
# session from 0 min ago with nothing left unsaved, because the autosave
# written before a save outlived the save.

test_that("a save clears the session's own autosave, and an older one stays offered", {
  ctx <- builder_context()
  # The banner starts hidden, as the page's markup has it.
  ctx$eval("document.getElementById('recBan').hidden = true;")
  ctx$eval("S.items.push({ id:'q1', type:'text', label:'First' }); dirty = true; autoSave();")
  expect_false(is.null(ctx$get("localStorage.getItem('sf_as')")))
  ctx$eval("var Blob = function(){}; var URL = { createObjectURL:function(){ return ''; } };")
  ctx$eval("(async function(){ await saveSframe(); })()", await = TRUE)
  expect_null(ctx$get("localStorage.getItem('sf_as')"))

  # A page opened after the save offers nothing.
  ctx$eval("chkAutoSave();")
  expect_true(ctx$get("document.getElementById('recBan').hidden"))

  # Work from an earlier visit, offered on the banner, is kept by a save.
  ctx$eval("localStorage.setItem('sf_as', JSON.stringify({state:{meta:{title:'Older'},items:[]}, ts: Date.now() - 3600000}));")
  ctx$eval("chkAutoSave();")
  expect_false(ctx$get("document.getElementById('recBan').hidden"))
  ctx$eval("(async function(){ await saveSframe(); })()", await = TRUE)
  expect_false(is.null(ctx$get("localStorage.getItem('sf_as')")))
})

test_that("a save to Studio clears the autosave too", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  # Only when no edit was made while the save was on its way.
  expect_match(src, "if(editSeq===studioSentSeq){dirty=false;updSave();clearOwnAutoSave();}", fixed = TRUE)
  expect_identical(lengths(regmatches(src, gregexpr("clearOwnAutoSave\\(\\)", src))), 3L)
})
