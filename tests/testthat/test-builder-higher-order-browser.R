# tests/testthat/test-builder-higher-order-browser.R
#
# The builder's model editor declares a higher-order construct, refuses a
# second-order factor over 2 constructs in a lavaan model with its reason,
# refuses a path at a lower-order construct, writes the higher order into
# the exported syntax, and saves a file that R reads and validates.
#
# Skipped on CRAN and wherever chromote or Chrome is unavailable.

skip_on_cran()
skip_if_not_slow()
skip_if_not_installed("chromote")
chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome),
        "Chrome not available")

hoc_b_instrument <- function() {
  ids <- paste0(rep(c("a", "b", "c", "d"), each = 3), 1:3)
  cs <- sframe_choice_set("ag5", 1:5, paste("Level", 1:5))
  items <- lapply(ids, function(i) sframe_item(i, paste("Item", i), type = "likert", choice_set = "ag5"))
  scales <- lapply(c("a", "b", "c", "d"), function(s) sframe_scale(s, paste("Scale", s), items = paste0(s, 1:3)))
  sframe_instrument("Higher order in the builder", version = "1.0.0",
                    components = c(list(cs), items, scales))
}

hoc_b_watch <- function(session) {
  ui2_js(session, paste0(
    "window.__toasts=[];var __t=toast;",
    "toast=function(m,k,d){window.__toasts.push(m);return __t(m,k,d);};1"))
}

hoc_b_tick <- function(session, ids) {
  ui2_js(session, paste0(
    "document.querySelectorAll('#mb-hoc-locs input').forEach(function(b){b.checked=",
    jsonlite::toJSON(ids), ".indexOf(b.value)>=0;});1"))
}

hoc_b_save <- function(session) {
  ui2_js(session, paste0(
    "window.__blob=null;",
    "URL.createObjectURL=function(b){window.__blob=b;return 'blob:x';};",
    "HTMLAnchorElement.prototype.click=function(){};",
    # Saved as a new questionnaire, so no amendment dialog waits for an answer.
    "delete S._origin;1"))
  ui2_js(session, "saveSframe().then(function(){return 1;})", await = TRUE)
  json <- ui2_js(session, "window.__blob ? window.__blob.text() : ''", await = TRUE)
  path <- tempfile(fileext = ".sframe")
  writeLines(json, path, useBytes = TRUE)
  path
}

test_that("the builder declares a higher-order construct and R reads it", {
  on.exit(ui2_close(), add = TRUE)
  s <- ui2_builder(hoc_b_instrument())
  hoc_b_watch(s)
  ui2_js(s, "document.getElementById('mb-type').value='cfa';modelFromScales();1")
  expect_true(ui2_wait(s, "document.querySelectorAll('#mb-hoc-locs input').length===4"))
  # 2 lower-order constructs in a lavaan model are refused, with the reason.
  ui2_js(s, "document.getElementById('mb-hoc-id').value='h';1")
  hoc_b_tick(s, c("a", "b"))
  ui2_js(s, "addHigherOrder();1")
  toasts <- unlist(ui2_js(s, "window.__toasts"))
  expect_true(any(grepl("Tick at least 3 constructs", toasts, fixed = TRUE)))
  expect_true(any(grepl("declare them correlated instead", toasts, fixed = TRUE)))
  expect_identical(ui2_js(s, "S.models[0].measurement.constructs.length"), 4L)
  # 4 are taken.
  hoc_b_tick(s, c("a", "b", "c", "d"))
  ui2_js(s, "addHigherOrder();1")
  top <- ui2_js(s, "S.models[0].measurement.constructs[4]")
  expect_identical(top$id, "h")
  expect_identical(unlist(top$constructs), c("a", "b", "c", "d"))
  expect_true(ui2_wait(s, "document.querySelector('#modelList .model-hoc').textContent.indexOf('h: made of a, b, c, d')>=0"))
  # The ticked constructs leave the list, so none is grouped twice.
  expect_identical(ui2_js(s, "document.querySelectorAll('#mb-hoc-locs input').length"), 0L)
  # The exported syntax carries the second-order line.
  ui2_js(s, "exportModelSyntax();1")
  out <- ui2_js(s, "document.getElementById('modelSyntaxOut').value")
  expect_match(out, "h =~ a + b + c + d", fixed = TRUE)
  path <- hoc_b_save(s)
  on.exit(unlink(path), add = TRUE)
  back <- read_sframe(path)
  m <- back$models[[1]]
  hcon <- Filter(function(con) identical(con$id, "h"), sframe_model_constructs(m))[[1]]
  expect_identical(hcon$constructs, c("a", "b", "c", "d"))
  expect_true(sframe_validate_model(m, instrument = back, strict = FALSE)$valid)
})

test_that("a path at a lower-order construct is refused with its reason", {
  on.exit(ui2_close(), add = TRUE)
  s <- ui2_builder(hoc_b_instrument())
  hoc_b_watch(s)
  ui2_js(s, "document.getElementById('mb-type').value='cb_sem';modelFromScales();1")
  ui2_js(s, "document.getElementById('mb-hoc-id').value='h';1")
  hoc_b_tick(s, c("a", "b", "c"))
  ui2_js(s, "addHigherOrder();1")
  ui2_js(s, "document.getElementById('mb-from').value='a';document.getElementById('mb-to').value='d';addModelPath();1")
  toasts <- unlist(ui2_js(s, "window.__toasts"))
  expect_true(any(grepl("a is part of h. Point the path at h.", toasts, fixed = TRUE)))
  expect_identical(ui2_js(s, "(S.models[0].structural.paths||[]).length"), 0L)
  ui2_js(s, "document.getElementById('mb-from').value='h';document.getElementById('mb-to').value='d';addModelPath();1")
  expect_identical(ui2_js(s, "S.models[0].structural.paths[0].from"), "h")
})

test_that("a PLS-SEM model takes 2 lower-order constructs and exports higher_composite", {
  on.exit(ui2_close(), add = TRUE)
  s <- ui2_builder(hoc_b_instrument())
  ui2_js(s, "document.getElementById('mb-type').value='pls_sem';modelFromScales();1")
  ui2_js(s, "document.getElementById('mb-hoc-id').value='h';1")
  hoc_b_tick(s, c("a", "b"))
  ui2_js(s, "addHigherOrder();1")
  expect_identical(ui2_js(s, "S.models[0].measurement.constructs.length"), 5L)
  ui2_js(s, "document.getElementById('mb-from').value='h';document.getElementById('mb-to').value='c';addModelPath();exportModelSyntax();1")
  out <- ui2_js(s, "document.getElementById('modelSyntaxOut').value")
  expect_match(out, 'higher_composite("h", c("a", "b"), method = two_stage)', fixed = TRUE)
  expect_lt(regexpr('composite("d"', out, fixed = TRUE), regexpr("higher_composite", out, fixed = TRUE))
})
