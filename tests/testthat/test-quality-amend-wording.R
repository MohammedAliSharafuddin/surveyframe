# tests/testthat/test-quality-amend-wording.R
#
# Words on the Quality screen and in the amendment dialog: the check type
# in words, the 2 duplicate lines saying what each compared, the MCAR note
# naming naniar, the suggested version as a sentence, a data change opening
# with a neutral note, and the log naming what changed in words.

test_that("the Quality screen shows the check type in words and the duplicate lines agree", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("likert_scale", preview = FALSE)
  studio_save_server({
    h <- suppressWarnings(output$quality_output$html)
    expect_match(h, "<td>Instructional</td>", fixed = TRUE)
    expect_false(grepl("<td>instructional</td>", h, fixed = TRUE))
    expect_false(grepl("No duplicate response rows", h, fixed = TRUE))
    expect_match(h, "No respondent ID appears on more than one row.", fixed = TRUE)
    expect_match(h, "1 submission repeats the answers of an earlier one", fixed = TRUE)
  }, instrument = d$instrument, responses = d$responses, screen = "quality")
})

test_that("a check type reads in words", {
  expect_identical(sframe_check_type_label(c("attention", "instructional", "trap", "odd_one")),
                   c("Attention", "Instructional", "Trap", "Odd one"))
})

test_that("the MCAR note names naniar when it is missing", {
  local_mocked_bindings(sframe_has_package = function(package) FALSE)
  m <- sframe_mcar_test(data.frame(a = c(1, NA, 3), b = c(2, 3, NA)))
  expect_false(m$available)
  expect_match(m$warning, "naniar package", fixed = TRUE)
  expect_match(m$warning, "install.packages(\"naniar\")", fixed = TRUE)
  expect_false(grepl("optional package", m$warning, fixed = TRUE))
})

test_that("the amendment dialog suggests a version in a sentence", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  after <- d$instrument
  after$items[[1]]$label <- paste(after$items[[1]]$label, "Please answer.")
  p <- sframe_amendment_preview(d$instrument, after)
  html <- as.character(sframe_studio_amend_modal(shiny::NS("a"), p, "Start"))
  expect_false(grepl("Suggested, ", html, fixed = TRUE))
  expect_match(html, "Suggested version 1.1.0, for a design amendment.", fixed = TRUE)
  expect_match(html, "Suggested version 1.0.1, for a correction.", fixed = TRUE)
  expect_match(html, "Changed: questions.", fixed = TRUE)
})

test_that("a change to the data opens with a neutral note and the log reads in words", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  p <- sframe_amendment_preview(d$instrument, d$instrument)
  html <- as.character(sframe_studio_amend_modal(shiny::NS("a"), p, "Start",
                                                 defaults = list(reason_code = "bot_removal")))
  expect_false(grepl("Nothing recorded in the questionnaire has changed", html, fixed = TRUE))
  expect_match(html, "plan-msg neutral", fixed = TRUE)
  expect_match(html, "how a change to the data is recorded", fixed = TRUE)
  amended <- suppressMessages(amend_sframe(d$instrument, d$instrument,
    reason_code = "bot_removal", reason_text = "Removed 1 bot response.",
    tier = "pipeline", version = "1.0.1"))
  expect_identical(sframe_studio_amendment_history(amended)$`What changed`,
                   "Version number and questionnaire details")
  expect_identical(sframe_report_amendments(amended)$`What changed`,
                   "Version number and questionnaire details")
  # The file keeps the field names.
  expect_identical(sframe_get_amendments(amended)$changed_fields, "version, meta")
})
