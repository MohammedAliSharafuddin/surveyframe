# tests/testthat/test-studio-remove-response.R
#
# Studio offered no way to remove a response: "Record a change to the data"
# recorded words only, so the respondent stayed in every analysis. The
# Quality screen now has a Remove a response card. Removing a response
# excludes that respondent from Quality, Reliability, Analyse and Report,
# records a correction naming the respondent and the reason, and can be
# undone with Put back, which records its own amendment. The responses
# loaded in Studio are never changed.

studio_remove_inputs <- function(session, text, version) {
  do.call(session$setInputs, stats::setNames(
    list("bot_removal", text, "pipeline", version),
    c("amend_dlg-reason_code", "amend_dlg-reason_text", "amend_dlg-tier",
      "amend_dlg-version")))
}

test_that("Studio removes a response from every analysis and puts it back", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("two_group", preview = FALSE)
  ins <- read_sframe(d$instrument_path)
  studio_save_server({
    html <- paste(output$remove_response_card$html, collapse = "")
    expect_match(html, "Remove a response", fixed = TRUE)
    expect_match(html, "DEMO-051", fixed = TRUE)
    expect_identical(nrow(srv$screened_responses()), 60L)

    session$setInputs(remove_response_id = "DEMO-051", remove_response_btn = 1)
    # A reason that no longer names the respondent is refused.
    studio_remove_inputs(session, "A test entry.", "1.0.1")
    session$setInputs(`amend_dlg-action` = list(what = "record", at = 1))
    expect_length(srv$rv$instrument$amendments, 0)
    # So is the filled-in start with no reason after it.
    studio_remove_inputs(session, "Respondent DEMO-051 removed from every analysis because ", "1.0.1")
    session$setInputs(`amend_dlg-action` = list(what = "record", at = 1.5))
    expect_length(srv$rv$instrument$amendments, 0)

    studio_remove_inputs(session,
      "Respondent DEMO-051 removed from every analysis because it is a test entry.", "1.0.1")
    session$setInputs(`amend_dlg-action` = list(what = "record", at = 2))
    expect_length(srv$rv$instrument$amendments, 1)
    log <- sframe_get_amendments(srv$rv$instrument)
    expect_identical(log$tier, "pipeline")
    expect_match(log$reason_text, "DEMO-051", fixed = TRUE)
    expect_identical(sframe_removed_respondents(srv$rv$instrument), "DEMO-051")

    # Quality, Reliability, Analyse and Report all read the screened data.
    expect_true("DEMO-051" %in% srv$quality_result()$exclusions$respondent)
    kept <- srv$screened_responses()
    expect_identical(nrow(kept), 59L)
    expect_false("DEMO-051" %in% kept$respondent_id)
    expect_match(paste(output$quality_output$html, collapse = ""),
                 "removed from the analysis by an amendment", fixed = TRUE)
    # The responses Studio holds are unchanged.
    expect_identical(nrow(srv$rv$responses), 60L)
    expect_true("DEMO-051" %in% srv$rv$responses$respondent_id)

    # Put back.
    html <- paste(output$remove_response_card$html, collapse = "")
    expect_match(html, "Put back", fixed = TRUE)
    session$setInputs(restore_response_id = "DEMO-051", restore_response_btn = 1)
    studio_remove_inputs(session,
      "Respondent DEMO-051 put back into every analysis because the entry is genuine.", "1.0.2")
    session$setInputs(`amend_dlg-reason_code` = "data_correction")
    session$setInputs(`amend_dlg-action` = list(what = "record", at = 3))
    expect_length(srv$rv$instrument$amendments, 2)
    expect_match(sframe_get_amendments(srv$rv$instrument)$reason_text[2], "DEMO-051", fixed = TRUE)
    expect_identical(sframe_removed_respondents(srv$rv$instrument), character(0))
    expect_identical(nrow(srv$screened_responses()), 60L)
  }, instrument = ins, responses = d$responses, screen = "quality")
})

test_that("the removal dialog says what removing does, in a neutral note", {
  d <- sframe_demo("two_group", preview = FALSE)
  after <- sframe_set_removed_respondents(d$instrument, "DEMO-051")
  p <- sframe_amendment_preview(d$instrument, after)
  html <- as.character(sframe_studio_amend_modal(shiny::NS("a"), p, "Start",
    defaults = list(reason_code = "bot_removal",
                    summary = sframe_studio_removal_summary("DEMO-051", restore = FALSE))))
  expect_match(html, "plan-msg neutral", fixed = TRUE)
  expect_match(html, "DEMO-051", fixed = TRUE)
  expect_match(html, "The response file is not changed.", fixed = TRUE)
  expect_false(grepl("Research questions:", html, fixed = TRUE))
})
