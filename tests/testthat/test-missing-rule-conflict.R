# tests/testthat/test-missing-rule-conflict.R
#
# A scale's own rule (min_valid, or every item when it has none) and the
# preregistration's missing data answer could say 2 different things, such
# as "all 3 items needed" under Scales and "at least 2 answered items" under
# Preregistration, and nothing said so. The validator now notes a clear
# disagreement, and Before you register lists it. A text with no clear
# number gives no note.

with_missing_text <- function(text, demo = "likert_scale", min_valid = NULL) {
  ins <- sframe_demo(demo, preview = FALSE)$instrument
  if (is.null(ins$study)) ins$study <- list()
  ins$study$preregistration$missing_data <- text
  if (!is.null(min_valid)) ins$scales[[1]]$min_valid <- as.integer(min_valid)
  ins
}
conflict_notes <- function(ins) {
  v <- expect_no_warning(validate_sframe(ins, strict = FALSE))
  expect_true(v$valid)
  grep("missing data answer", sframe_notes(v), fixed = TRUE, value = TRUE)
}

test_that("at least 2 answered items against a scale that needs every item gives a note", {
  ins <- with_missing_text("A scale score needs at least 2 answered items.")
  notes <- conflict_notes(ins)
  expect_length(notes, 1)
  expect_match(notes, "Scale 'organisation' needs all 4 items", fixed = TRUE)
  expect_match(notes, "at least 2 answered items", fixed = TRUE)
  todo <- sframe_plan_todo(ins)
  hit <- grep("^Missing data to match scale 'organisation'", todo, value = TRUE)
  expect_length(hit, 1)
  expect_match(hit, "at least 2 answered items", fixed = TRUE)
})

test_that("all items needed against a scale with min_valid gives a note", {
  ins <- with_missing_text("Scores are computed only when all items are answered.", min_valid = 2)
  notes <- conflict_notes(ins)
  expect_length(notes, 1)
  expect_match(notes, "Scale 'organisation' needs at least 2 of 4 items", fixed = TRUE)
  expect_match(notes, "all items", fixed = TRUE)
})

test_that("number words and other phrasings are read", {
  expect_length(conflict_notes(with_missing_text("We require a minimum of two valid items per scale.")), 1)
  expect_length(conflict_notes(with_missing_text("Score when 3 of 4 items are answered.")), 1)
  expect_length(conflict_notes(with_missing_text("Three or more answered items are needed for a score.")), 1)
})

test_that("a text that agrees with every scale gives no note", {
  expect_length(conflict_notes(with_missing_text("A score needs all items answered.")), 0)
  expect_length(conflict_notes(with_missing_text("A score needs at least 4 answered items.")), 0)
  expect_length(conflict_notes(with_missing_text("At least 2 answered items.", min_valid = 2)), 0)
  # input_types: 2 scales, each with min_valid 2.
  expect_length(conflict_notes(with_missing_text("Each scale needs at least two valid items.",
                                                 demo = "input_types")), 0)
})

test_that("a text with no clear number gives no note", {
  for (text in c("Missing answers are left missing and reported.",
                 "Item missingness is reported for all items.",
                 "Scores need at least 80% of items answered.",
                 "Not all items are required.",
                 "At least 2 answered items, or at least 3 for the long scales.",
                 "Score when 2 of 3 items are answered.")) {
    expect_length(conflict_notes(with_missing_text(text)), 0)
  }
})

test_that("only the scales that disagree are named", {
  ins <- with_missing_text("A score needs at least 2 answered items.", demo = "tourism_services")
  notes <- conflict_notes(ins)
  # digital_marketing and service_quality hold 3 items each, the others 2.
  expect_length(notes, 2)
  expect_true(any(grepl("Scale 'digital_marketing'", notes, fixed = TRUE)))
  expect_true(any(grepl("Scale 'service_quality'", notes, fixed = TRUE)))
  expect_false(any(grepl("Scale 'sustainability'", notes, fixed = TRUE)))
})

test_that("Before you register lists the disagreement", {
  skip_if_not_installed("shiny")
  studio_save_server({
    html <- paste(output$plan_todo_ui$html, collapse = "")
    expect_match(html, "Missing data to match scale 'organisation'", fixed = TRUE)
  }, instrument = with_missing_text("A score needs at least 2 answered items."), screen = "report")
})
