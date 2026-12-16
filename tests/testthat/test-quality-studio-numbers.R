# tests/testthat/test-quality-studio-numbers.R

test_that("sframe_plan_quality() gives Studio's numbers on the likert_scale demo", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  plain <- sframe_quality_results(d$responses, d$instrument)
  plan <- sframe_plan_quality(d$responses, d$instrument)

  # The defaults set no speed cut-off and exclude no one.
  expect_identical(length(unique(plain$flags$respondent)), 5L)
  expect_identical(nrow(plain$exclusions %||% data.frame()), 0L)
  # The plan's speed cut-off (a third of the 31 second median) adds DEMO-055,
  # and its exclusions take out every flag but a failed attention check.
  expect_identical(length(unique(plan$flags$respondent)), 6L)
  expect_identical(nrow(plan$exclusions), 6L)
  expect_setequal(setdiff(plan$flags$respondent, plain$flags$respondent), "DEMO-055")
})

test_that("the printed report names the function that applies the plan", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  plain <- sframe_quality_results(d$responses, d$instrument)
  plan <- sframe_plan_quality(d$responses, d$instrument)
  expect_output(print(plain), "sframe_plan_quality\\(\\) applies them")
  expect_false(any(grepl("sframe_plan_quality", capture.output(print(plan)))))
  expect_null(attr(plan, "sframe_plan_settings"))
})

test_that("a plan without quality settings prints no note", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  ins <- d$instrument
  ins$analysis_plan <- Filter(function(b) !identical(sframe_analysis_method(b), "quality"),
                              ins$analysis_plan)
  qr <- sframe_quality_results(d$responses, ins)
  expect_false(any(grepl("sframe_plan_quality", capture.output(print(qr)))))
})

test_that("the Quality screen names sframe_plan_quality() for R users", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("likert_scale", preview = FALSE)
  # The other screens' reactives warn about scoring on this demo.
  suppressWarnings(studio_save_server(instrument = d$instrument, responses = d$responses,
                     screen = "quality", {
    html <- as.character(output$quality_output$html)
    expect_match(html, "quality-r-function", fixed = TRUE)
    expect_match(html, "In R, sframe_plan_quality() gives the numbers on this screen.",
                 fixed = TRUE)
  }))
})
