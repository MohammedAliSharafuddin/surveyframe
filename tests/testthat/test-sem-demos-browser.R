# tests/testthat/test-sem-demos-browser.R
# The cb_sem and pls_sem demos open in SurveyStudio, run and reach the report
# preview, at 1280 px and at 360 px, with nothing past the right edge.

skip_on_cran()
skip_if_not_slow()
skip_if_not_installed("shiny")
skip_if_not_installed("chromote")
skip_if_not_installed("callr")
skip_if_not_installed("lavaan")
skip_if_not_installed("seminr")
chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

fits <- "Math.max(document.documentElement.scrollWidth, document.body.scrollWidth) <= window.innerWidth"
# What each demo's Analyse screen has to show once its models have run.
shows <- list(
  cb_sem = c("RQ 1:", "RQ 2:", "RQ 3:", "RQ 4:", "CFI = .98", "4 of 32 measurement checks were missed"),
  pls_sem = c("RQ 1:", "RQ 2:", "RQ 3:", "Event organisation to Perceived value"))

for (demo in names(shows)) {
  test_that(paste(demo, "opens, runs and reaches the report at both widths"), {
    title <- sframe_demo(demo, preview = FALSE)$instrument$meta$title
    for (width in c(1280, 360)) {
      b <- ui1_studio(demo, "analysis", width = width, height = if (width == 360) 740 else 900)
      at <- paste(demo, width)
      expect_true(ui1_screen(b, "design"), info = at)
      expect_true(ui2_wait(b, paste0("(function(){var f=document.getElementById('design_frame');",
                                     "var w=f&&f.contentWindow;return !!(w&&w.S&&w.S.items&&w.S.items.length);})()"), 90), info = at)
      expect_true(ui2_js(b, fits), info = paste(at, "design"))
      for (screen in c("responses", "quality", "analysis")) {
        expect_true(ui1_screen(b, screen), info = paste(at, screen))
        Sys.sleep(1)
        expect_true(ui2_js(b, fits), info = paste(at, screen))
      }
      has <- function(text) sprintf("document.getElementById('screen-analysis').textContent.indexOf(%s) >= 0",
                                    jsonlite::toJSON(text, auto_unbox = TRUE))
      for (text in shows[[demo]]) expect_true(ui2_wait(b, has(text), 120), info = paste(at, text))
      expect_true(ui2_js(b, fits), info = paste(at, "results"))

      expect_true(ui1_screen(b, "export"), info = at)
      ui2_js(b, "$('#rtab-preview').click(); true")
      ui2_js(b, "if (!$('#rpt_preview_iframe').length) $('#rpt_preview_btn').click(); true")
      expect_true(ui2_wait(b, paste0("(function(){var f=document.getElementById('rpt_preview_iframe'),d=f&&f.contentDocument;",
                                     "return !!d&&!!d.body&&d.body.textContent.indexOf(", jsonlite::toJSON(title, auto_unbox = TRUE),
                                     ")>=0&&d.body.textContent.indexOf('emonstration data')>=0;})()"), 240), info = at)
      expect_true(ui2_js(b, fits), info = paste(at, "report"))
    }
  })
}
ui1_close()
