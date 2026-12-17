# tests/testthat/test-studio-demo-ask-first.R
#
# Opening a demo replaces the open questionnaire. With unsaved edits or a
# saved study open, Studio asks first (finding 31). With a blank start, or
# another demo open with no edits, the demo opens straight away.

demo_switches <- function(sent) {
  vapply(sent("surveyframe-switch-tab"), function(m) as.character(m$message), "")
}

test_that("Open the demo asks first while a saved study is open", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    expect_null(srv$rv$demo)
    expect_identical(srv$rv$instrument$meta$title, "Study one")
    session$setInputs(open_demo_confirm = 1)
    expect_identical(srv$rv$demo, "two_group")
    expect_false(is.null(srv$rv$responses))
    expect_identical(tail(demo_switches(sent), 1), "dashboard")
  }, instrument = studio_save_one_question(), screen = "open")
})

test_that("Open the demo asks first with unsaved edits in Design", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(design_dirty = TRUE, design_has_draft = TRUE)
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    expect_null(srv$rv$demo)
    expect_null(srv$rv$instrument)
    session$setInputs(open_demo_confirm = 1)
    expect_identical(srv$rv$demo, "two_group")
  }, screen = "open")
})

test_that("a demo with unsaved edits asks before another demo", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    session$setInputs(design_dirty = TRUE)
    other <- setdiff(unname(get("STUDIO_DEMO_CHOICES", envir = srv)), "two_group")[1]
    session$setInputs(start_demo_pick = other, start_demo_btn = 2)
    expect_identical(srv$rv$demo, "two_group")
    session$setInputs(open_demo_confirm = 1)
    expect_identical(srv$rv$demo, other)
  }, screen = "auto")
})

test_that("a blank start or an unchanged demo opens the demo straight away", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    expect_identical(srv$rv$demo, "two_group")
    other <- setdiff(unname(get("STUDIO_DEMO_CHOICES", envir = srv)), "two_group")[1]
    session$setInputs(start_demo_pick = other, start_demo_btn = 2)
    expect_identical(srv$rv$demo, other)
  }, screen = "auto")
})

test_that("Or load the bundled demo asks first while a saved study is open", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(load_sample_btn = 1)
    expect_null(srv$rv$demo)
    expect_identical(srv$rv$instrument$meta$title, "Study one")
    session$setInputs(open_demo_confirm = 1)
    expect_identical(srv$rv$demo, "input_types")
  }, instrument = studio_save_one_question(), screen = "responses")
})

test_that("Studio sends the builder's unsaved state to the server", {
  app <- readLines(system.file("shiny", "app.R", package = "surveyframe"),
                   warn = FALSE, encoding = "UTF-8")
  expect_true(any(grepl("Shiny.setInputValue('design_dirty', d.dirty === true)",
                        app, fixed = TRUE)))
})
