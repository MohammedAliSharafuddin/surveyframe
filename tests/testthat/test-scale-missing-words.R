# tests/testthat/test-scale-missing-words.R
#
# A two-item scale read "all 2 items needed" in the plan and "all 2 items" in
# the registration, and the registration's scale line used a semicolon. A
# pair now reads "both items", and each rule is its own sentence.

two_item_instrument <- function() {
  comps <- list(
    sframe_choice_set("agree5", values = 1:5,
                      labels = c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")),
    sframe_item("ease_1", "The tool is easy to use.", type = "likert", choice_set = "agree5"),
    sframe_item("ease_2", "Learning the tool was easy.", type = "likert", choice_set = "agree5"),
    sframe_item("use_1", "The tool helps me.", type = "likert", choice_set = "agree5"),
    sframe_item("use_2", "The tool saves time.", type = "likert", choice_set = "agree5"),
    sframe_item("use_3", "The tool improves my work.", type = "likert", choice_set = "agree5"),
    sframe_scale("ease", "Ease of use", items = c("ease_1", "ease_2")),
    sframe_scale("use", "Usefulness", items = c("use_1", "use_2", "use_3"), min_valid = 2))
  sframe_instrument("Two items", components = comps)
}

test_that("the words for all of a scale's items fit the count", {
  expect_identical(surveyframe:::sframe_all_items_words(1), "the one item")
  expect_identical(surveyframe:::sframe_all_items_words(2), "both items")
  expect_identical(surveyframe:::sframe_all_items_words(5), "all 5 items")
  expect_identical(surveyframe:::sframe_capitalise("both items"), "Both items")
})

test_that("the plan says both items needed for a pair", {
  md <- paste(surveyframe:::sframe_plan_md(surveyframe:::sframe_plan_blocks(two_item_instrument())),
              collapse = "\n")
  expect_match(md, "both items needed", fixed = TRUE)
  expect_match(md, "at least 2 of 3 items", fixed = TRUE)
  expect_false(grepl("all 2 items", md, fixed = TRUE))
})

test_that("the registration says both items, in sentences with no semicolon", {
  ins <- two_item_instrument()
  idx <- surveyframe:::sframe_registration_concepts(ins)$indices
  expect_match(idx[1], "Ease of use (ease): the mean of ease_1, ease_2. Both items must be answered.",
               fixed = TRUE)
  expect_match(idx[2], ". At least 2 of 3 items must be answered.", fixed = TRUE)
  expect_false(any(grepl(";", idx, fixed = TRUE)))

  out <- tempfile(fileext = ".md")
  on.exit(unlink(out))
  suppressMessages(sframe_registration_answers(ins, "osf", output_file = out, format = "md"))
  md <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(md, "| mean | both items |", fixed = TRUE)
  expect_false(grepl("all 2 items", md, fixed = TRUE))
})
