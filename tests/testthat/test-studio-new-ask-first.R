# tests/testthat/test-studio-new-ask-first.R
#
# New questionnaire and Start a new questionnaire drop the open
# questionnaire. With unsaved edits or a saved study open, Studio asks
# first, as Open the demo does (finding 79). Whenever Studio drops the open
# questionnaire it tells the builder to start blank, so Design shows no
# questions from the questionnaire that was open.

new_blanks <- function(sent) length(sent("surveyframe-design-blank"))

test_that("Start a new questionnaire asks first while a saved study is open", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_new_btn = 1)
    expect_identical(srv$rv$instrument$meta$title, "Study one")
    expect_identical(new_blanks(sent), 0L)
    session$setInputs(new_questionnaire_confirm = 1)
    expect_null(srv$rv$instrument)
    expect_identical(new_blanks(sent), 1L)
  }, instrument = studio_save_one_question(), screen = "open")
})

test_that("Start a new questionnaire asks first with unsaved edits in Design", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(design_dirty = TRUE, design_has_draft = TRUE)
    session$setInputs(start_new_btn = 1)
    expect_identical(new_blanks(sent), 0L)
    session$setInputs(new_questionnaire_confirm = 1)
    expect_identical(new_blanks(sent), 1L)
  }, screen = "open")
})

test_that("a blank start or an unchanged demo starts new straight away", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_new_btn = 1)
    expect_identical(new_blanks(sent), 1L)
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    expect_identical(srv$rv$demo, "two_group")
    session$setInputs(start_new_btn = 2)
    expect_null(srv$rv$demo)
    expect_null(srv$rv$instrument)
    expect_identical(new_blanks(sent), 2L)
  }, screen = "auto")
})

test_that("Keep working leaves the open questionnaire as it is", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_new_btn = 1)
    expect_identical(srv$rv$instrument$meta$title, "Study one")
    session$setInputs(start_demo_pick = "two_group")
    expect_identical(srv$rv$instrument$meta$title, "Study one")
    expect_identical(new_blanks(sent), 0L)
  }, instrument = studio_save_one_question(), screen = "open")
})

test_that("Leave demo starts the builder blank", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(leave_demo = 1)
    expect_null(srv$rv$demo)
    expect_identical(new_blanks(sent), 1L)
  }, demo = "two_group", screen = "auto")
})

test_that("Studio passes the blank start to the builder", {
  app <- readLines(system.file("shiny", "app.R", package = "surveyframe"),
                   warn = FALSE, encoding = "UTF-8")
  expect_true(any(grepl("addCustomMessageHandler('surveyframe-design-blank'",
                        app, fixed = TRUE)))
  builder <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_true(grepl("d.type==='blank'){\n      studioBlank();", builder, fixed = TRUE))
})

test_that("the builder's blank start drops the survey, its history and its autosave", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("two_group", preview = FALSE)$instrument)
  ctx$eval("snap(); autoSave(); document.getElementById('recBan').hidden = false;")
  expect_gt(ctx$get("S.items.length"), 0)
  expect_false(is.null(ctx$eval("localStorage.getItem('sf_as')")))
  ctx$call("studioBlank")
  expect_identical(ctx$get("S.items.length"), 0L)
  expect_identical(ctx$get("S.meta.title"), "Untitled Survey")
  expect_identical(ctx$get("hist.length"), 0L)
  expect_false(ctx$get("dirty"))
  expect_identical(ctx$eval("String(localStorage.getItem('sf_as'))"), "null")
})
