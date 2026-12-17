# tests/testthat/test-studio-start.R
#
# The first screen of SurveyStudio offers 3 ways to start: open a saved
# file, start a new questionnaire or try a demo. A demo shows a banner,
# keeps its saves in the session and can be left for the first screen.
# The head row names the save state in words.

switches <- function(sent) {
  vapply(sent("surveyframe-switch-tab"), function(m) as.character(m$message), "")
}

test_that("the demo list puts two_group first and labels it as the place to start", {
  skip_if_not_installed("shiny")
  studio_save_server({
    choices <- get("STUDIO_DEMO_CHOICES", envir = srv)
    expect_identical(unname(choices[[1]]), "two_group")
    expect_match(names(choices)[1], "^Start here")
    expect_setequal(unname(choices), sframe_list_demos()$name)
  }, screen = "auto")
})

test_that("Try a demo opens the demo with its responses and a banner", {
  skip_if_not_installed("shiny")
  studio_save_server({
    expect_identical(srv$studio_save_label(), "No questionnaire open")
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    expect_identical(srv$rv$demo, "two_group")
    expect_false(is.null(srv$rv$instrument))
    expect_false(is.null(srv$rv$responses))
    expect_identical(tail(switches(sent), 1), "dashboard")
    expect_true(length(sent("studio-loaded")) >= 1L)
    expect_match(as.character(output$demo_banner$html), "You are in a demo")
    expect_identical(srv$studio_save_label(), "Demo, not saved")
  }, screen = "auto")
})

test_that("a demo saved from Design stays in the session", {
  skip_if_not_installed("shiny")
  dir <- studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    ins <- srv$rv$instrument
    ins$meta$title <- "Changed demo"
    session$setInputs(builder_sframe = studio_save_builder_text(ins))
  }, screen = "auto")
  expect_length(list.files(dir, pattern = "[.]sframe$"), 0L)
})

test_that("Leave demo clears the demo and returns to the first screen", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    session$setInputs(leave_demo = 1)
    expect_null(srv$rv$demo)
    expect_null(srv$rv$instrument)
    expect_null(srv$rv$responses)
    expect_identical(tail(switches(sent), 1), "open")
    expect_identical(srv$studio_save_label(), "No questionnaire open")
  }, screen = "auto")
})

test_that("Start a new questionnaire clears the open one and goes to Design", {
  skip_if_not_installed("shiny")
  studio_save_server({
    # A saved study is open, so Studio asks first (finding 79).
    session$setInputs(start_new_btn = 1)
    expect_false(is.null(srv$rv$instrument))
    session$setInputs(new_questionnaire_confirm = 1)
    expect_null(srv$rv$instrument)
    expect_identical(tail(switches(sent), 1), "design")
    session$setInputs(design_has_draft = TRUE)
    expect_identical(srv$studio_save_label(), "Not yet saved to Studio")
  }, instrument = studio_save_one_question())
})

test_that("a launch with a demo shows the banner from the start", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    expect_identical(srv$rv$demo, "two_group")
    expect_match(as.character(output$demo_banner$html), "Leave demo")
  }, instrument = d$instrument, responses = d$responses, demo = "two_group")
})

test_that("a file saved to the launch folder reads as saved to file", {
  skip_if_not_installed("shiny")
  text <- studio_save_builder_text(studio_save_one_question())
  studio_save_server({
    session$setInputs(builder_sframe = text)
    expect_identical(srv$studio_save_label(), "Saved to file")
  })
})
