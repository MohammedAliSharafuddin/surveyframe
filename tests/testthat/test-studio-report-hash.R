# tests/testthat/test-studio-report-hash.R
#
# Studio's report, plan and registration answers print the questionnaire
# hash. It must be the hash of the file Studio saves, so a reader can match
# the report to the .sframe.

test_that("a valid draft carries the validated stamp and an invalid one does not", {
  demo <- sframe_demo("likert_scale", preview = FALSE)
  state <- sframe_builder_state_from_instrument(demo$instrument)
  draft <- sframe_builder_validate_draft(
    meta = state$meta, choices = state$choices, items = state$items,
    scales = state$scales, branching = state$branching, checks = state$checks)
  expect_true(draft$valid)
  expect_true(isTRUE(draft$instrument$meta$validated))

  empty <- sframe_builder_validate_draft(meta = list(title = ""))
  expect_false(empty$valid)
  expect_false(isTRUE(empty$instrument$meta$validated))
})

test_that("Studio's report hash matches the hash of the file it saves", {
  ins <- sframe_demo("likert_scale", preview = FALSE)$instrument
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins, path)
  opened <- read_sframe(path)
  file_hash <- jsonlite::fromJSON(path, simplifyVector = FALSE)$hash$value

  studio_save_server({
    shown <- srv$studio_report_args()$instrument
    expect_identical(sframe_hash_value(shown), file_hash)
    out <- tempfile(fileext = ".sframe")
    write_sframe(shown, out)
    expect_identical(jsonlite::fromJSON(out, simplifyVector = FALSE)$hash$value, file_hash)
  }, instrument = opened, screen = "export")
})

test_that("an opened demo prints the same hash in Studio as in R", {
  demo <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    session$setInputs(start_demo_pick = "two_group", start_demo_btn = 1)
    shown <- srv$studio_report_args()$instrument
    expect_identical(sframe_hash_value(shown), sframe_hash_value(demo$instrument))
  }, screen = "export")
})
