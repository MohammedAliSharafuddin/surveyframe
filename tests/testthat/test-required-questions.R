# tests/testthat/test-required-questions.R
#
# A survey with no required question sent a blank response ("0 of 10
# answered") without a word, and an optional screening question let a
# respondent pass it over. validate_sframe() now notes both, the instrument
# stays valid, and the Design screen says the same.

rq_instr <- function(required = c(FALSE, FALSE), branch = FALSE) {
  cs <- sframe_choice_set("yn", c("yes", "no"), c("Yes", "No"))
  ag <- sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA"))
  items <- list(
    sframe_item("eligible", "Have you stayed at a resort this year?",
                type = "single_choice", choice_set = "yn", required = required[1]),
    sframe_item("sat_1", "The stay met my expectations.", type = "likert",
                choice_set = "ag5", required = required[2]))
  x <- sframe_instrument("Required", components = c(list(cs, ag), items))
  if (branch) {
    x$branching <- list(sframe_branch("sat_1", depends_on = "eligible",
                                      operator = "==", value = "yes"))
  }
  x
}

rq_notes <- function(x) sframe_notes(validate_sframe(x, strict = FALSE))

test_that("an instrument with no required question is noted and stays valid", {
  v <- validate_sframe(rq_instr(), strict = FALSE)
  expect_true(sframe_is_valid(v))
  notes <- sframe_notes(v)
  expect_true(any(grepl("No question is required", notes, fixed = TRUE)),
              label = paste(notes, collapse = " | "))
  expect_match(paste(utils::capture.output(print(v)), collapse = "\n"),
               "No question is required", fixed = TRUE)
  expect_no_error(validate_sframe(rq_instr(), strict = TRUE))
})

test_that("1 required question clears the note", {
  expect_false(any(grepl("No question is required",
                         rq_notes(rq_instr(c(FALSE, TRUE))), fixed = TRUE)))
})

test_that("text and section breaks alone ask nothing, so there is no note", {
  x <- sframe_instrument("Only text", components = list(
    sframe_item("intro", "Welcome", type = "text_block"),
    sframe_item("part1", "Part 1", type = "section_break")))
  expect_false(any(grepl("No question is required", rq_notes(x), fixed = TRUE)))
})

test_that("an optional screening question is noted by name", {
  notes <- rq_notes(rq_instr(c(FALSE, TRUE), branch = TRUE))
  hit <- grep("'eligible'", notes, fixed = TRUE, value = TRUE)
  expect_length(hit, 1L)
  expect_match(hit, "screening question", fixed = TRUE)
  expect_match(hit, "'sat_1'", fixed = TRUE)
  expect_match(hit, "Make it required.", fixed = TRUE)
  # Required, it is no longer noted.
  expect_false(any(grepl("'eligible'", rq_notes(rq_instr(c(TRUE, FALSE), branch = TRUE)),
                         fixed = TRUE)))
})

test_that("the notes use no dash, semicolon or Oxford comma", {
  notes <- rq_notes(rq_instr(branch = TRUE))
  expect_length(notes, 2L)
  expect_false(any(grepl(";| - |–|—|, and ", notes)))
})

test_that("the Design screen says what validate_sframe() notes", {
  skip_if_not_installed("shiny")
  studio_save_server({
    html <- as.character(output$design_warnings$html)
    expect_match(html, "No question is required", fixed = TRUE)
    expect_match(html, "screening question", fixed = TRUE)
  }, instrument = rq_instr(branch = TRUE))
  studio_save_server({
    html <- as.character(output$design_warnings$html %||% "")
    expect_false(grepl("No question is required", html, fixed = TRUE))
    expect_false(grepl("screening question", html, fixed = TRUE))
  }, instrument = rq_instr(c(TRUE, TRUE), branch = TRUE))
})
