# tests/testthat/test-studio-plan-on-demand.R
#
# SurveyStudio runs the declared plan when a screen that shows its results
# first opens: Analyse or Report. It used to start as soon as a
# questionnaire and its responses were open, so a slow block, such as a
# bootstrapped model fit, held every other screen until it finished.

skip_if_not_installed("shiny")

studio_demo_app <- function(demo, screen) {
  d <- sframe_demo(demo, preview = FALSE)
  shiny::shinyOptions(surveyframe_instrument = d$instrument, surveyframe_responses = d$responses,
                      surveyframe_initial_screen = screen)
  sframe_studio_app()
}
studio_options_reset <- function() {
  shiny::shinyOptions(surveyframe_instrument = NULL, surveyframe_responses = NULL,
                      surveyframe_initial_screen = NULL)
}

test_that("the plan waits until Analyse opens", {
  on.exit(studio_options_reset(), add = TRUE)
  shiny::testServer(studio_demo_app("two_group", "quality"), {
    session$flushReact()
    expect_false(is.null(rv$instrument))
    expect_false(is.null(rv$responses))
    expect_identical(plan_run$total, 0L)
    session$setInputs(current_tab = "analysis")
    session$flushReact()
    expect_gt(plan_run$total, 0L)
  })
})

test_that("the plan starts when Report opens", {
  on.exit(studio_options_reset(), add = TRUE)
  shiny::testServer(studio_demo_app("two_group", "responses"), {
    session$flushReact()
    expect_identical(plan_run$total, 0L)
    session$setInputs(current_tab = "export")
    session$flushReact()
    expect_gt(plan_run$total, 0L)
  })
})

test_that("a demo that opens on Analyse runs its plan at once", {
  on.exit(studio_options_reset(), add = TRUE)
  shiny::testServer(studio_demo_app("two_group", "analysis"), {
    session$setInputs(current_tab = "analysis")
    session$flushReact()
    expect_gt(plan_run$total, 0L)
  })
})
