# tests/testthat/test-studio-save.R
#
# Saving in SurveyStudio. Save to Studio writes `<title>.sframe` to the
# folder SurveyStudio was launched from and reads it back. A questionnaire
# built from a blank start saves again and again with no amendment until
# its plan is exported or responses are loaded. The Report download names
# the file after the title and always writes a file.

test_that("Save to Studio writes the questionnaire to the launch folder", {
  skip_if_not_installed("shiny")
  text <- studio_save_builder_text(studio_save_one_question())
  dir <- studio_save_server({
    session$setInputs(builder_sframe = text)
    saved <- sent("surveyframe-design-saved")
    expect_true(saved[[length(saved)]]$message$ok)
  })
  path <- file.path(dir, "Study one.sframe")
  expect_true(file.exists(path))
  back <- read_sframe(path)
  expect_true(isTRUE(attr(back, "sframe_origin")$verified))
  expect_identical(back$items[[1]]$id, "q1")
  expect_identical(back$items[[1]]$label, "How was your visit?")
})

test_that("a new survey saved in Design has no revision problem and downloads", {
  skip_if_not_installed("shiny")
  text <- studio_save_builder_text(studio_save_one_question())
  studio_save_server({
    session$setInputs(builder_sframe = text)
    expect_null(srv$draft_result()$revision_problem)
    file <- output$download_sframe_btn
    expect_true(file.exists(file))
    back <- read_sframe(file)
    expect_identical(back$items[[1]]$id, "q1")
  })
})

test_that("the Report download is named after the title and is a .sframe", {
  skip_if_not_installed("shiny")
  text <- studio_save_builder_text(studio_save_one_question("Visitor study: wave 2"))
  studio_save_server({
    session$setInputs(builder_sframe = text)
    expect_identical(sframe_studio_sframe_filename(srv$draft_result()$instrument),
                     "Visitor study_ wave 2.sframe")
    file <- output$download_sframe_btn
    expect_false(grepl("<html", paste(readLines(file, warn = FALSE), collapse = "\n"),
                       ignore.case = TRUE))
    expect_s3_class(read_sframe(file), "sframe")
  })
})

test_that("a blank start saves, gains a research question, saves and downloads", {
  skip_if_not_installed("shiny")
  first <- studio_save_one_question()
  studio_save_server({
    session$setInputs(builder_sframe = studio_save_builder_text(first))
    saved <- sent("surveyframe-design-saved")
    expect_true(saved[[1]]$message$ok)
    expect_null(srv$design_out()$problem)

    second <- read_sframe(text = srv$design_out()$text)
    second$analysis_plan <- list(list(
      id = "rq1", research_question = "How do visitors rate the visit?",
      family = "descriptive", method = "descriptives",
      roles = list(variables = "q1")))
    session$setInputs(builder_sframe = studio_save_builder_text(second))
    saved <- sent("surveyframe-design-saved")
    expect_length(saved, 2L)
    expect_true(saved[[2]]$message$ok)
    expect_null(srv$design_out()$problem)
    expect_null(srv$draft_result()$revision_problem)
    expect_s3_class(read_sframe(output$download_sframe_btn), "sframe")
  })
})

test_that("a blank start saves 3 times with no amendment dialog", {
  skip_if_not_installed("shiny")
  studio_save_server({
    for (k in 1:3) {
      ins <- studio_save_one_question(wording = paste("Wording", k))
      session$setInputs(builder_sframe = studio_save_builder_text(ins))
    }
    saved <- sent("surveyframe-design-saved")
    expect_length(saved, 3L)
    expect_true(all(vapply(saved, function(m) isTRUE(m$message$ok), logical(1))))
    # The dialog path answers with no saved message, so 3 answers that each
    # report a save mean no dialog opened.
    expect_identical(srv$rv$instrument$items[[1]]$label, "Wording 3")
    expect_length(srv$rv$instrument$amendments, 0L)
  })
})

test_that("under webR the save stays in the session until the download", {
  skip_if_not_installed("shiny")
  withr_opt <- options(surveyframe.webr = TRUE)
  on.exit(options(withr_opt), add = TRUE)
  text <- studio_save_builder_text(studio_save_one_question())
  dir <- studio_save_server({
    session$setInputs(builder_sframe = text)
    saved <- sent("surveyframe-design-saved")
    expect_true(saved[[1]]$message$ok)
    expect_identical(saved[[1]]$message$label, "Saved")
    expect_false(srv$studio_written())
    expect_false(sent("surveyframe-written")[[length(sent("surveyframe-written"))]]$message$written)
    file <- output$download_sframe_btn
    expect_s3_class(read_sframe(file), "sframe")
    session$flushReact()
    expect_true(srv$studio_written())
  })
  expect_length(list.files(dir), 0L)
})

test_that("a folder Studio cannot write to keeps the save in the session", {
  skip_if_not_installed("shiny")
  missing <- file.path(tempfile("studio-save-"), "no-such-folder")
  text <- studio_save_builder_text(studio_save_one_question())
  studio_save_server({
    session$setInputs(builder_sframe = text)
    saved <- sent("surveyframe-design-saved")
    expect_true(saved[[1]]$message$ok)
    expect_identical(saved[[1]]$message$label, "Saved")
    expect_match(saved[[1]]$message$message, "Studio cannot write to the folder", fixed = TRUE)
  }, path = missing, create = FALSE)
  expect_false(dir.exists(missing))
})

test_that("a save never replaces a file it did not write", {
  skip_if_not_installed("shiny")
  dir <- tempfile("studio-save-")
  dir.create(dir)
  other <- file.path(dir, "Study one.sframe")
  writeLines("kept", other)
  studio_save_server({
    for (k in 1:2) {
      ins <- studio_save_one_question(wording = paste("Wording", k))
      session$setInputs(builder_sframe = studio_save_builder_text(ins))
    }
  }, path = dir)
  expect_identical(readLines(other), "kept")
  expect_setequal(list.files(dir), c("Study one.sframe", "Study one (2).sframe"))
  expect_identical(read_sframe(file.path(dir, "Study one (2).sframe"))$items[[1]]$label,
                   "Wording 2")
})

test_that("the safe file name keeps the title readable", {
  expect_identical(sframe_safe_filename("Visit: wave 2/3?"), "Visit_ wave 2_3_")
  expect_identical(sframe_safe_filename("  .Caf\u00e9 study. "), "Caf\u00e9 study")
  expect_identical(sframe_safe_filename(""), "survey")
  expect_identical(sframe_safe_filename(NULL), "survey")
  expect_identical(sframe_safe_filename("a\tb"), "a_b")
})

test_that("after the survey is sealed a changed save is an amendment", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(builder_sframe = studio_save_builder_text(studio_save_one_question()))
    expect_length(sent("surveyframe-design-saved"), 1L)
    expect_false(srv$studio_locked())
    session$setInputs(seal_storage = "own_file", seal_confirm = 1)
    expect_true(srv$studio_locked())
    changed <- read_sframe(text = srv$design_out()$text)
    changed$items[[1]]$label <- "Changed after the seal"
    session$setInputs(builder_sframe = studio_save_builder_text(changed))
    # The amendment dialog opened, so no save was reported.
    expect_length(sent("surveyframe-design-saved"), 1L)
    expect_false(identical(srv$rv$instrument$items[[1]]$label,
                           "Changed after the seal"))
  })
})

test_that("with responses loaded a plan change is a design amendment", {
  skip_if_not_installed("shiny")
  demo <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    expect_true(srv$studio_locked())
    changed <- demo$instrument
    changed$analysis_plan[[1]]$research_question <- "A reworded research question"
    session$setInputs(builder_sframe = studio_save_builder_text(changed))
    expect_length(sent("surveyframe-design-saved"), 0L)
  }, instrument = demo$instrument, responses = demo$responses)
})

test_that("Quit SurveyStudio stops the app, and asks first with unwritten changes", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(studio_quit = list(unwritten = TRUE, at = 1))
    expect_length(sent("surveyframe-stopped"), 0L)
    session$setInputs(studio_quit_confirm = 1)
    expect_length(sent("surveyframe-stopped"), 1L)
    session$setInputs(studio_quit = list(unwritten = FALSE, at = 2))
    expect_length(sent("surveyframe-stopped"), 2L)
  })
})

test_that("the open badge names a demo and saved work from a last visit", {
  lab <- surveyframe:::sframe_studio_open_label
  expect_identical(lab("r", "two_group"), list(state = "wait", text = "Demo: two_group"))
  expect_identical(lab("restored", NULL),
                   list(state = "wait", text = "Saved work from your last visit"))
  expect_identical(lab("r", NULL), list(state = "wait", text = "Loaded from R"))
  expect_identical(lab("file", NULL), list(state = "ok", text = "File checked: hash verified"))
  expect_identical(lab("design", NULL),
                   list(state = "ok", text = "Saved from Design: hash verified"))
  # A file opened after a demo is the file, so its check wins.
  expect_identical(lab("file", "two_group")$text, "File checked: hash verified")
  expect_null(lab(NULL, NULL))
  expect_null(lab("The hash does not match.", NULL))
})

test_that("leaving a demo clears its badge", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    expect_identical(srv$rv$open_verification, "r")
    session$setInputs(leave_demo = 1)
    expect_null(srv$rv$demo)
    expect_null(srv$rv$open_verification)
    badge <- as.character(output$open_status$html)
    expect_false(grepl("Loaded from R", badge, fixed = TRUE))
    expect_true(grepl("No file checked", badge, fixed = TRUE))
  }, screen = "open")
})
