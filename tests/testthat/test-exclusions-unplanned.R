# tests/testthat/test-exclusions-unplanned.R
#
# A study's exclusion rule was written only in the preregistration, and the
# plan had no data quality question, so the Quality screen set no time
# cut-off and excluded no one. Nothing said so. The validator now notes it,
# and Before you register lists it.

no_quality <- function() {
  ins <- sframe_demo("likert_scale", preview = FALSE)$instrument
  ins$analysis_plan <- ins$analysis_plan[-5]
  ins
}

test_that("exclusion rules in words with no data quality question give a note", {
  ins <- no_quality()
  expect_true(nzchar(ins$study$preregistration$exclusion_rules))
  v <- validate_sframe(ins, strict = FALSE)
  expect_true(v$valid)
  expect_true(any(grepl("exclusion rules in words only", sframe_notes(v), fixed = TRUE)))
  todo <- sframe_plan_todo(ins)
  expect_true(any(grepl("^A data quality question for the exclusion rules", todo)))
})

test_that("a plan with a data quality question gives no such note", {
  ins <- sframe_demo("likert_scale", preview = FALSE)$instrument
  v <- validate_sframe(ins, strict = FALSE)
  expect_false(any(grepl("exclusion rules in words only", sframe_notes(v), fixed = TRUE)))
  expect_false(any(grepl("data quality question", sframe_plan_todo(ins), fixed = TRUE)))
})

test_that("a study with no exclusion rules gives no such note", {
  ins <- no_quality()
  ins$study$preregistration$exclusion_rules <- NULL
  v <- validate_sframe(ins, strict = FALSE)
  expect_false(any(grepl("exclusion rules in words only", sframe_notes(v), fixed = TRUE)))
})

test_that("Before you register lists the missing data quality question", {
  skip_if_not_installed("shiny")
  studio_save_server({
    html <- paste(output$plan_todo_ui$html, collapse = "")
    expect_match(html, "A data quality question for the exclusion rules", fixed = TRUE)
  }, instrument = no_quality(), screen = "report")
})
