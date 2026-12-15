# tests/testthat/test-plot-quality-empty.R
# Found while retaking the site's sem_pls screenshots. plot() of a quality
# report stopped with "argument is of length zero" for an instrument with no
# scales (first_survey), and SurveyStudio left an empty 260 pixel chart above
# the Quality tables whenever there was nothing to draw.

test_that("a quality report with no scale to chart gives no chart, not an error", {
  skip_if_not_installed("ggplot2")
  d <- sframe_demo("first_survey", preview = FALSE)
  qr <- sframe_quality_results(d$responses, d$instrument)
  expect_length(qr$straightline, 0)
  expect_null(graphics::plot(qr))
  # scales too short to check have no rate to draw either
  d <- sframe_demo("sem_pls", preview = FALSE)
  expect_null(graphics::plot(sframe_quality_results(d$responses, d$instrument)))
})

test_that("Quality draws no chart where it has nothing to plot", {
  # A 1 pixel chart rounds to 0 pixels at a browser zoom under 100%, and
  # the graphics device then stops with "invalid 'height' argument".
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_demo_pick = "first_survey", start_demo_btn = 1)
    box <- paste(output$studio_quality_chart_box$html, collapse = "")
    expect_false(grepl("studio_quality_chart", box, fixed = TRUE))
    session$setInputs(start_demo_pick = "likert_scale", start_demo_btn = 2)
    box <- paste(output$studio_quality_chart_box$html, collapse = "")
    expect_true(grepl("studio_quality_chart", box, fixed = TRUE))
    expect_true(grepl("studio_missing_chart",
                      paste(output$studio_missing_chart_box$html, collapse = ""), fixed = TRUE))
  }, screen = "quality")
})
