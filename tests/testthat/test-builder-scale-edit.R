# tests/testthat/test-builder-scale-edit.R
#
# The scale dialog in SurveyBuilder, run under V8 (helper-v8-builder.R).
#
# Found in the 0.4.4 walkthrough. There was no way to see or edit the scales
# already defined. Define Scale always opened blank, and saving a scale under
# an id already in use replaced that scale and its minimum valid items
# without a word.

scale_ticks <- function(ctx, items) {
  ctx$assign("__ticked", items)
  ctx$eval("__registerSelector('#scItemCBs input:checked',
    asArr(__ticked).map(function(v){ return __mkControl(v); }));
    __registerSelector('#scRevCBs input:checked', []);")
}

scale_of <- function(ctx, id) {
  jsonlite::fromJSON(ctx$eval(sprintf(
    "JSON.stringify(S.scales.find(function(s){ return s.id === '%s'; }))", id)))
}

test_that("the scale dialog lists the scales already defined, each with Edit", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("sem_pls")$instrument)
  ctx$call("openScaleModal")
  list_html <- ctx$eval("document.getElementById('scList').innerHTML")
  for (id in c("content_quality", "satisfaction", "intention")) {
    expect_match(list_html, sprintf('data-sc="%s"', id), fixed = TRUE)
  }
  expect_match(list_html, "Content quality", fixed = TRUE)
  expect_match(list_html, ">Edit<", fixed = TRUE)
  expect_false(ctx$get(V8::JS("document.getElementById('scListF').hidden")))
  # A new scale still opens blank.
  expect_identical(ctx$eval("document.getElementById('sc-id').value"), "")
  expect_identical(ctx$eval("document.getElementById('sc-title').textContent"), "Define scale")
})

test_that("Edit fills the dialog with the scale, its items and reverse items", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("collected_elsewhere")$instrument)
  ctx$eval("S.scales.find(function(s){ return s.id === 'conscientious'; }).min_valid = 4;")
  ctx$call("openScaleModal", "conscientious")
  expect_identical(ctx$eval("document.getElementById('sc-title').textContent"), "Edit scale")
  expect_identical(ctx$eval("document.getElementById('sc-id').value"), "conscientious")
  expect_identical(ctx$eval("document.getElementById('sc-lbl').value"), "Conscientiousness")
  expect_identical(ctx$eval("document.getElementById('sc-minv').value"), "4")
  expect_identical(ctx$eval("document.getElementById('sc-meth').value"), "mean")
  items <- ctx$eval("document.getElementById('scItemCBs').innerHTML")
  for (id in paste0("C", 1:5)) {
    expect_match(items, sprintf('value="%s" checked', id), fixed = TRUE)
  }
  expect_no_match(items, 'value="E1" checked', fixed = TRUE)
  rev <- ctx$eval("document.getElementById('scRevCBs').innerHTML")
  expect_match(rev, 'value="C4" checked', fixed = TRUE)
  expect_match(rev, 'value="C5" checked', fixed = TRUE)
  expect_no_match(rev, 'value="C1" checked', fixed = TRUE)
})

test_that("Edit shows the scale's source", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("citing_sources")$instrument)
  ref <- ctx$eval("S.references.find(function(r){ return (r.cited_by||[]).indexOf('scale:trust') >= 0; }).id")
  ctx$call("openScaleModal", "trust")
  expect_identical(ctx$eval("document.getElementById('sc-src').value"), ref)
})

test_that("a new scale under an id in use asks before replacing it", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("sem_pls")$instrument)
  ctx$call("openScaleModal")
  ctx$eval("sv('sc-id','content_quality'); sv('sc-lbl','Other'); sv('sc-minv','1');")
  scale_ticks(ctx, "cq_1")
  ctx$call("saveScale")
  expect_true(ctx$get(V8::JS("document.getElementById('confOv').classList.contains('open')")))
  expect_match(ctx$eval("document.getElementById('confM').textContent"),
               "content_quality", fixed = TRUE)
  expect_identical(ctx$eval("document.getElementById('confOkBtn').textContent"), "Replace")
  # Cancelling keeps the scale as it was.
  ctx$eval("resConf(false)")
  kept <- scale_of(ctx, "content_quality")
  expect_identical(kept$items, c("cq_1", "cq_2", "cq_3"))
  expect_identical(kept$label, "Content quality")
  # Replacing takes the new scale.
  ctx$call("saveScale")
  ctx$eval("resConf(true)")
  now <- scale_of(ctx, "content_quality")
  expect_identical(now$items, "cq_1")
  expect_identical(now$label, "Other")
  expect_identical(now$min_valid, 1L)
})

test_that("saving the scale being edited replaces it without asking", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("sem_pls")$instrument)
  ctx$call("openScaleModal", "content_quality")
  ctx$eval("sv('sc-minv','2');")
  scale_ticks(ctx, c("cq_1", "cq_2"))
  ctx$call("saveScale")
  expect_false(ctx$get(V8::JS("document.getElementById('confOv').classList.contains('open')")))
  expect_identical(length(ctx$get("S.scales")$id), 3L)
  back <- read_sframe(builder_save(ctx))
  sc <- Filter(function(s) identical(s$id, "content_quality"), back$scales)[[1]]
  expect_identical(unlist(sc$items), c("cq_1", "cq_2"))
  expect_identical(as.integer(sc$min_valid), 2L)
})
