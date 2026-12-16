# tests/testthat/test-studio-save-state-once.R
#
# The save state showed in 3 places at once: the head row, the sidebar and
# Design's hint, each with "Saved in this session". "No questionnaire open"
# showed in the head row and the sidebar. The head row now says it once,
# Design's hint says only what to do, and a demo reads "Demo, not saved",
# as its banner does.

sidebar_text <- function(output) as.character(output$sidebar_status$html)

test_that("with nothing open only the head row says No questionnaire open", {
  skip_if_not_installed("shiny")
  studio_save_server({
    expect_identical(srv$studio_save_label(), "No questionnaire open")
    side <- sidebar_text(output)
    expect_false(grepl("No questionnaire open", side, fixed = TRUE))
    expect_false(grepl("status_saved", side, fixed = TRUE))
    design <- as.character(output$design_status$html)
    expect_false(grepl("No questionnaire open", design, fixed = TRUE))
    expect_match(design, "Build a questionnaire here or open a file.", fixed = TRUE)
  }, screen = "auto")
})

test_that("a save kept in the session is named once, in the head row", {
  skip_if_not_installed("shiny")
  missing <- file.path(tempfile("studio-save-"), "no-such-folder")
  text <- studio_save_builder_text(studio_save_one_question())
  studio_save_server({
    session$setInputs(builder_sframe = text)
    expect_identical(srv$studio_save_label(), "Saved in this session")
    expect_identical(sent("surveyframe-design-saved")[[1]]$message$label, "Saved")
    side <- sidebar_text(output)
    expect_false(grepl("Saved in this session", side, fixed = TRUE))
    expect_match(side, "Questionnaire ", fixed = TRUE)
    design <- as.character(output$design_status$html)
    expect_false(grepl("Saved in this session", design, fixed = TRUE))
    expect_match(design, "Download the .sframe to keep it.", fixed = TRUE)
  }, path = missing, create = FALSE)
})

test_that("a demo says Demo, not saved, in the head row and on a save", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    expect_identical(srv$studio_save_label(), "Demo, not saved")
    expect_match(as.character(output$demo_banner$html), "Changes are not saved.", fixed = TRUE)
    ins <- srv$rv$instrument
    ins$meta$title <- "Changed demo"
    session$setInputs(builder_sframe = studio_save_builder_text(ins))
    expect_identical(srv$studio_save_label(), "Demo, not saved")
    labels <- vapply(sent("surveyframe-design-saved"), function(m) m$message$label %||% "", "")
    expect_false(any(labels == "Saved in this session"))
  }, screen = "auto")
})

test_that("the phone's demo tag says the demo is not saved", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_true(grepl('tags$span(class = "studio-head-demo", "Demo, not saved")', src, fixed = TRUE))
})
