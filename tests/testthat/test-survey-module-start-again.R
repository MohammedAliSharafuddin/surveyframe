# tests/testthat/test-survey-module-start-again.R
#
# Start again on a resumed survey deletes the respondent's saved answers
# through `discard`, as well as the key in the page's address, and opens a
# new response from page 1 with a new key. Invented data only.

skip_if_not_installed("shiny")

start_again_instrument <- function() {
  sframe_instrument(title = "Start again", components = list(
    sframe_item("t1", "First", "text", page = 1),
    sframe_item("t2", "Second", "text", page = 2)))
}

test_that("Start again deletes the saved row under the old key and starts a new response", {
  old_key <- paste(rep("a", 32), collapse = "")
  saved <- data.frame(respondent_id = "R_old", started_at = "2026-12-24T01:00:00Z", t1 = "kept", t2 = NA,
                      sframe_complete = "false", sframe_page = "2", sframe_resume_key = "hash",
                      sframe_answers = '{"t1":"kept"}', stringsAsFactors = FALSE)
  discarded <- character()
  local_mocked_bindings(sframe_module_resume_key = function(session) old_key)
  shiny::testServer(sframe_survey_server, args = list(
    instrument = start_again_instrument(),
    on_page = function(r) invisible(NULL),
    resume = function(key) if (identical(key, old_key)) saved else NULL,
    discard = function(key) { discarded <<- c(discarded, key); 1 }), {
    session$flushReact()
    expect_identical(state$page, 2L)
    expect_identical(state$response_id, "R_old")
    expect_match(as.character(output$resume_note$html), "Start again with no answers", fixed = TRUE)
    session$setInputs(sf_start_again = 1)
    expect_identical(discarded, old_key)
    expect_identical(state$page, 1L)
    expect_false(identical(state$response_id, "R_old"))
    expect_false(identical(state$resume_key, old_key))
    expect_identical(state$seed, list())
    expect_false(isTRUE(state$page_saved))
  })
})

test_that("without discard there is no Start again", {
  old_key <- paste(rep("b", 32), collapse = "")
  saved <- data.frame(respondent_id = "R_old", started_at = "2026-12-24T01:00:00Z", t1 = "kept", t2 = NA,
                      sframe_complete = "false", sframe_page = "2", sframe_resume_key = "hash",
                      sframe_answers = '{"t1":"kept"}', stringsAsFactors = FALSE)
  local_mocked_bindings(sframe_module_resume_key = function(session) old_key)
  shiny::testServer(sframe_survey_server, args = list(
    instrument = start_again_instrument(), on_page = function(r) invisible(NULL),
    resume = function(key) saved), {
    session$flushReact()
    expect_no_match(as.character(output$resume_note$html), "Start again", fixed = TRUE)
  })
})
