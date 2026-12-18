# tests/testthat/test-studio-amend-own-tab.R
#
# Finding 85. Save to Studio from the builder in its own tab sent the change,
# but only Studio's tab asked for the amendment, so a user who stayed in the
# own tab waited with nothing happening. Studio now sends the same question
# to the own tab, the tab asks it with its own amendment dialog, and Studio
# records the answer the tab sends back.

own_tab_demo <- function() sframe_demo("two_group", preview = FALSE)

own_tab_changed <- function(demo) {
  changed <- demo$instrument
  changed$items[[2]]$label <- "How many sessions did you attend in total?"
  changed
}

test_that("a Design save that needs an amendment asks the own tab and records its answer", {
  skip_if_not_installed("shiny")
  demo <- own_tab_demo()
  studio_save_server({
    expect_true(srv$studio_locked())
    before_version <- srv$rv$instrument$meta$version
    session$setInputs(builder_sframe = studio_save_builder_text(own_tab_changed(demo)))
    expect_length(sent("surveyframe-design-saved"), 0L)
    asked <- sent("surveyframe-amend-needed")
    expect_length(asked, 1L)
    info <- asked[[1]]$message
    expect_match(info$lead, "Saved from Design")
    expect_identical(info$version, before_version)
    expect_true(nzchar(info$suggest_design$version))
    expect_true(info$allow_new)
    expect_identical(info$error, "")
    # The question is plain values, as a message to the page has to be.
    expect_silent(jsonlite::toJSON(info, auto_unbox = TRUE))

    # An answer with no reason is refused, and the own tab is asked again
    # with the reason it was refused.
    session$setInputs(builder_amend_answer = list(at = 1, answer = list(
      mode = "amend", reason_code = "instrument_revision", reason_text = "",
      tier = "design", deviation_report = "Wording only.", version = "9.9.0")))
    expect_length(sent("surveyframe-design-saved"), 0L)
    again <- sent("surveyframe-amend-needed")
    expect_length(again, 2L)
    expect_match(again[[2]]$message$error, "Not recorded")

    session$setInputs(builder_amend_answer = list(at = 2, answer = list(
      mode = "amend", reason_code = "instrument_revision", reason_text = "Clearer wording.",
      tier = "design", deviation_report = "Wording only.", author = "A. Researcher",
      signoff = "", version = "9.9.0")))
    saved <- sent("surveyframe-design-saved")
    expect_length(saved, 1L)
    expect_true(saved[[1]]$message$ok)
    expect_identical(srv$rv$instrument$meta$version, "9.9.0")
    expect_identical(srv$rv$instrument$items[[2]]$label,
                     "How many sessions did you attend in total?")
    log <- sframe_get_amendments(srv$rv$instrument)
    expect_identical(tail(log$reason_text, 1), "Clearer wording.")
    expect_identical(tail(log$author, 1), "A. Researcher")
  }, instrument = demo$instrument, responses = demo$responses)
})

test_that("Cancel and Save as new in the own tab reach Studio", {
  skip_if_not_installed("shiny")
  demo <- own_tab_demo()
  studio_save_server({
    session$setInputs(builder_sframe = studio_save_builder_text(own_tab_changed(demo)))
    session$setInputs(builder_amend_answer = list(at = 1))
    saved <- sent("surveyframe-design-saved")
    expect_length(saved, 1L)
    expect_false(saved[[1]]$message$ok)
    expect_match(saved[[1]]$message$message, "Nothing was saved")
    expect_false(identical(srv$rv$instrument$items[[2]]$label,
                           "How many sessions did you attend in total?"))
    # An answer with no question waiting changes nothing.
    session$setInputs(builder_amend_answer = list(at = 2, answer = list(mode = "amend")))
    expect_length(sent("surveyframe-design-saved"), 1L)

    session$setInputs(builder_sframe = studio_save_builder_text(own_tab_changed(demo)))
    session$setInputs(builder_amend_answer = list(at = 3,
      answer = list(mode = "new", version = "2.0.0")))
    saved <- sent("surveyframe-design-saved")
    expect_length(saved, 2L)
    expect_true(saved[[2]]$message$ok)
    expect_identical(srv$rv$instrument$meta$version, "2.0.0")
    expect_length(srv$rv$instrument$amendments, 0L)
  }, instrument = demo$instrument, responses = demo$responses)
})

test_that("a start that does not come from Design asks Studio's tab only", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    # Remove a response, on Quality, opens the same dialog in Studio only.
    session$setInputs(remove_response_id = "DEMO-051", remove_response_btn = 1)
    expect_length(sent("surveyframe-amend-needed"), 0L)
    # The dialog was open: Studio's own Record amendment records it.
    do.call(session$setInputs, stats::setNames(
      list("bot_removal", "Respondent DEMO-051 removed because it is a test entry.",
           "pipeline", "1.0.1"),
      c("amend_dlg-reason_code", "amend_dlg-reason_text", "amend_dlg-tier", "amend_dlg-version")))
    session$setInputs(`amend_dlg-action` = list(what = "record", at = 1))
    expect_length(srv$rv$instrument$amendments, 1L)
  }, instrument = read_sframe(d$instrument_path), responses = d$responses, screen = "quality")
})

test_that("Studio's Design save asks the own tab, and its page passes the answer on", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(src, "ask_tab = TRUE", fixed = TRUE)
  expect_match(src, "amend_dlg$answer(input$builder_amend_answer$answer)", fixed = TRUE)
  expect_match(src, "Shiny.addCustomMessageHandler('surveyframe-amend-needed'", fixed = TRUE)
  expect_match(src, "d.type === 'sframe-amend'", fixed = TRUE)
})

test_that("the builder in its own tab asks the question and sends the answer to Studio", {
  ctx <- builder_context()
  ctx$eval("var __posted = []; studioPost = function(m){ __posted.push(m); return true; }; STUDIO_TAB = true;")
  info <- list(lead = "Saved from Design. The questionnaire open before this save is kept as the earlier version.",
               summary = list("Changed: the question wording."), version = "1.1.0",
               changed_fields = list("items"), design_changes = list(), design_forced = FALSE,
               wording_only = FALSE, can_amend = TRUE,
               suggest_design = list(version = "1.2.0", reason = "A design amendment."),
               suggest_pipeline = list(version = "1.1.1", reason = "A correction."),
               new_version = "1.2.0",
               defaults = list(reason_code = "model_respecification", reason_text = "",
                               deviation_report = "RQ 2 changed."),
               allow_new = TRUE, error = "")
  ctx$assign("__info", info)
  ctx$eval("studioAmendAsk(__info);")
  expect_true(ctx$get("document.getElementById('m-amend').classList.contains('open')"))
  expect_identical(ctx$get("document.getElementById('am-lead').textContent"), info$lead)
  expect_identical(ctx$get("document.getElementById('am-changed').textContent"),
                   "Changed: the question wording.")
  expect_identical(ctx$get("document.getElementById('am-code').value"), "model_respecification")
  expect_identical(ctx$get("document.getElementById('am-dev').value"), "RQ 2 changed.")
  expect_identical(ctx$get("document.getElementById('am-version').value"), "1.2.0")

  ctx$eval("document.getElementById('am-text').value = 'Clearer wording.'; resAmend(true);")
  # The answer is a promise callback, so it lands once the job queue runs.
  ctx$eval("1")
  posted <- ctx$get("__posted")
  expect_identical(posted$type, "sframe-amend")
  expect_identical(posted$answer$mode, "amend")
  expect_identical(posted$answer$reason_text, "Clearer wording.")
  expect_identical(posted$answer$version, "1.2.0")
  expect_false(ctx$get("document.getElementById('m-amend').classList.contains('open')"))

  # Answered in Studio's tab instead: Studio's save closes the question here
  # and nothing more is sent.
  ctx$eval("__posted = []; studioAmendAsk(__info);")
  expect_true(ctx$get("document.getElementById('m-amend').classList.contains('open')"))
  ctx$eval("studioAmendOpen=false;_amRes=null;closeModal('m-amend');")
  ctx$eval("1")
  expect_length(ctx$get("__posted"), 0L)
})
