# tests/testthat/test-studio-copies-and-versions.R
#
# Studio says whether the work is in a file, whether the plan is a draft,
# names each downloaded copy differently, and lists what a returned file
# changes before it takes the place of the open study.

cv_study <- function(label = "First wording", title = "Copies", created = "2026-12-25T08:00:00Z") {
  ins <- sframe_instrument(title, components = list(sframe_item("q1", label, type = "text")))
  ins$meta$created_at <- created
  ins
}
cv_file <- function(ins, name = "returned.sframe") {
  f <- tempfile(fileext = ".sframe"); write_sframe(ins, f)
  list(name = name, size = file.size(f), type = "application/json", datapath = f)
}

test_that("times read in the reader's own time zone", {
  now <- as.POSIXct("2026-12-25 20:00:00", tz = "UTC")
  expect_identical(sframe_studio_when("2026-12-25T19:30:00Z", 0, now), "today at 19:30")
  # Maldives is 5 hours ahead, so the same moment is after midnight there.
  expect_identical(sframe_studio_when("2026-12-25T19:30:00Z", -300, now), "today at 00:30")
  expect_identical(sframe_studio_when("2026-12-03T08:05:00Z", 0, now), "3 December 2026 at 08:05")
  expect_identical(sframe_studio_when(NULL), "")
  expect_identical(
    sframe_studio_return_message("Copies", list(changed_at = "2026-12-03T08:05:00Z"), 0, now),
    "Your saved work from your last visit is open again: Copies. Last changed 3 December 2026 at 08:05. No copy has been downloaded yet.")
})

test_that("each copy's name holds the version, the state and the time", {
  ins <- cv_study(title = "AI: tools")
  a <- sframe_studio_copy_filename(ins, "draft", "2026-12-25_1015")
  expect_identical(a, "AI_ tools_v0.1.0_draft_2026-12-25_1015.sframe")
  expect_false(identical(a, sframe_studio_copy_filename(ins, "fixed", "2026-12-25_1015")))
  expect_false(identical(a, sframe_studio_copy_filename(ins, "draft", "2026-12-25_1016")))
})

test_that("a change that is in no file is noticed, references and address included", {
  skip_if_not_installed("shiny")
  studio_save_server({
    expect_true(srv$studio_written())
    ins <- sframe_set_collection_endpoint(srv$rv$instrument, "https://script.google.com/macros/s/INVENTED/exec")
    srv$rv$builder <- sframe_builder_state_from_instrument(ins)
    srv$rv$instrument <- ins
    session$flushReact()
    expect_false(srv$studio_written())
    expect_true(nzchar(srv$rv$work$changed_at))
    expect_null(srv$rv$work$file_at)
    path <- output$design_sframe_dl
    expect_match(basename(path), "^Copies_v0.1.0_draft_\\d{4}-\\d{2}-\\d{2}_\\d{6}\\.sframe$")
    session$flushReact()
    expect_true(srv$studio_written())
    expect_true(nzchar(srv$rv$work$file_at))
  }, instrument = cv_study())
})

test_that("the badge reads Draft, then Sealed, or Plan fixed with the reason", {
  skip_if_not_installed("shiny")
  studio_save_server({
    expect_match(as.character(output$studio_plan_badge$html), ">Draft<", fixed = TRUE)
    session$setInputs(seal_storage = "own_file", seal_confirm = 1)
    expect_match(as.character(output$studio_plan_badge$html), ">Sealed<", fixed = TRUE)
    expect_match(as.character(output$open_keeps$html), "Sealed as version 0.1.0 on", fixed = TRUE)
    expect_match(basename(output$design_sframe_dl), "_v0.1.0_sealed_", fixed = TRUE)
  }, instrument = cv_study())
  expect_match(sframe_studio_plan_state(TRUE, responses = TRUE)$text, "Plan fixed: .* because responses are loaded")
  # Work kept by an earlier version, whose plan was fixed by an export.
  expect_match(sframe_studio_plan_state(TRUE)$text, "because the plan was exported", fixed = TRUE)
})

test_that("a returned file names what changed and waits for a yes", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(instr_file = cv_file(cv_study("Second wording")))
    expect_identical(srv$rv$instrument$items[[1]]$label, "First wording")
    expect_identical(srv$studio_pending_open()$items[[1]]$label, "Second wording")
    session$setInputs(open_file_confirm = 1)
    expect_identical(srv$rv$instrument$items[[1]]$label, "Second wording")
    # The same version again opens with no question.
    session$setInputs(instr_file = cv_file(cv_study("Second wording")))
    expect_null(srv$studio_pending_open())
    # Another study, with nothing unsaved, opens straight away.
    session$setInputs(instr_file = cv_file(cv_study("Other", title = "Else", created = "2026-12-01T08:00:00Z")))
    expect_identical(srv$rv$instrument$meta$title, "Else")
  }, instrument = cv_study())
})

test_that("another study does not replace work that is in no file without asking", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(builder_draft = studio_save_builder_text(cv_study("Edited")))
    session$setInputs(instr_file = cv_file(cv_study("Other", title = "Else", created = "2026-12-01T08:00:00Z")))
    expect_identical(srv$rv$instrument$items[[1]]$label, "Edited")
    expect_identical(srv$studio_pending_open()$meta$title, "Else")
  }, instrument = cv_study())
})

test_that("the changes are named in plain sentences", {
  a <- cv_study(); b <- cv_study("Second wording")
  expect_identical(sframe_studio_changes(a, b),
                   "Question q1 now reads \"Second wording\". It read \"First wording\".")
  b$items <- c(b$items, list(sframe_item("q2", "Added", type = "text")))
  expect_true("Question q2 is new: \"Added\"." %in% sframe_studio_changes(a, b))
  expect_true("Question q2 is removed: \"Added\"." %in% sframe_studio_changes(b, a))
  expect_length(sframe_studio_changes(a, a), 0)
})
