# tests/testthat/test-studio-mcda-steps-browser.R
#
# Under each MCDA result, Analyse and Report show a closed "Calculation
# steps" panel with 1 tab per step and a "Download steps (.csv)" button, at
# 1440 px and at 390 px.

steps_panel_checks <- function(b, scope, width) {
  panel <- sprintf("document.querySelector('%s details.sf-steps-panel')", scope)
  expect_true(ui2_wait(b, sprintf("!!%s", panel), 120), info = paste(scope, width))
  # Closed until asked for.
  expect_false(ui2_js(b, sprintf("%s.open", panel)), info = paste(scope, width))
  ui2_js(b, sprintf("(function(){ var p = %s; p.open = true; p.scrollIntoView(); return true; })()", panel))
  tabs <- ui2_js(b, sprintf("%s.querySelectorAll('.sf-steps-tabs a[data-toggle=tab]').length", panel))
  panes <- ui2_js(b, sprintf("%s.querySelectorAll('.tab-pane').length", panel))
  expect_gte(tabs, 4L)
  expect_identical(tabs, panes)
  # The second tab shows its own table.
  ui2_js(b, sprintf("%s.querySelectorAll('.sf-steps-tabs a[data-toggle=tab]')[1].click(); true", panel))
  expect_true(ui2_wait(b, sprintf(
    "(function(){ var p = %s; var a = p.querySelectorAll('.tab-pane')[1]; return a.classList.contains('active') && a.querySelector('table') && a.offsetParent !== null; })()",
    panel), 10), info = paste(scope, width))
  # The panel fits the screen: the tab strip scrolls inside it.
  right <- ui2_js(b, sprintf("%s.getBoundingClientRect().right", panel))
  expect_lte(right, width + 1)
  # The tab strip scrolls across only, with no up and down arrows.
  expect_true(ui2_js(b, sprintf(
    "(function(){ var u = %s.querySelector('.sf-steps-tabs'); return u.scrollHeight <= u.clientHeight; })()",
    panel)), info = paste(scope, width))
  # The download is a long CSV with step, row, column and value.
  href <- ui2_js(b, sprintf("%s.querySelector('a.sf-steps-csv').getAttribute('href')", panel))
  expect_match(href, "^data:text/csv")
  csv <- utils::URLdecode(sub("^data:text/csv[^,]*,", "", href))
  got <- utils::read.csv(text = csv, stringsAsFactors = FALSE)
  expect_named(got, c("step", "row", "column", "value"))
  expect_true(is.numeric(got$value))
  expect_match(ui2_js(b, sprintf("%s.querySelector('a.sf-steps-csv').getAttribute('download')", panel)),
               "_steps\\.csv$")
  expect_match(ui2_js(b, sprintf("%s.querySelector('a.sf-steps-csv').textContent", panel)),
               "Download steps (.csv)", fixed = TRUE)
  ui2_js(b, sprintf("%s.open = false; true", panel))
}

test_that("Analyse and Report show the calculation steps at 1440 and 390 px", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  skip_if_not_installed("httpuv")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
  on.exit(ui1_close(), add = TRUE)

  for (width in c(1440, 390)) {
    b <- ui1_studio("mcdm_choice", "analysis", width = width, height = 900)
    expect_true(ui1_screen(b, "analysis"))
    ui2_js(b, "if ($('input[name=analysis_stage]').length) Shiny.setInputValue('analysis_stage', 'Run'); true")
    steps_panel_checks(b, "#screen-analysis", width)
    expect_true(ui2_wait(b, "$('#screen-analysis details.sf-steps-panel').length >= 10", 60))
    expect_match(ui1_text(b, "screen-analysis"), "About this method", fixed = TRUE)

    expect_true(ui1_screen(b, "export"))
    js_open <- "document.querySelectorAll('#export_interpretations_ui details.sf-interp-more').forEach(function(d){ d.open = true; }); true"
    expect_true(ui2_wait(b, "$('#export_interpretations_ui .result-canvas-block').length > 0", 120))
    ui2_js(b, js_open)
    steps_panel_checks(b, "#export_interpretations_ui", width)
    ui2_js(b, "document.querySelectorAll('#export_interpretations_ui details[open]').forEach(function(d){ d.open = false; }); true")
  }
})
