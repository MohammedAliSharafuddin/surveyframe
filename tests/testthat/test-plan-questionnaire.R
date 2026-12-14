# tests/testthat/test-plan-questionnaire.R
#
# The plan prints the questionnaire as a respondent meets it: each question
# on its own numbered line with its item id and type, its answer options
# below it 1 per line, section breaks as headings, and the shared answer set
# of a run of Likert items printed once above the run.

questionnaire_instrument <- function() {
  sframe_instrument("Visit study", components = list(
    sframe_choice_set("freq", values = c("never", "monthly"), labels = c("Never", "Monthly")),
    sframe_choice_set("agree3", values = 1:3, labels = c("Disagree", "Neutral", "Agree")),
    sframe_item("visits", "How often do you visit?", type = "single_choice",
                choice_set = "freq", required = TRUE),
    sframe_item("part2", "About the centre", type = "section_break"),
    sframe_item("a1", "The centre is clean.", type = "likert", choice_set = "agree3"),
    sframe_item("a2", "The staff are helpful.", type = "likert", choice_set = "agree3"),
    sframe_item("a3", "The hours suit me.", type = "likert", choice_set = "agree3")))
}

plan_section <- function(lines) {
  from <- match("## The questionnaire", lines)
  to <- match("## Scales and scoring", lines)
  lines[from:(to - 1L)]
}

test_that("each question has its own numbered line with id and type", {
  md <- plan_section(sframe_plan_md(sframe_plan_blocks(questionnaire_instrument())))
  expect_true("1. How often do you visit? (`visits`, Single choice, required)" %in% md)
  expect_true(all(c("    - Never", "    - Monthly") %in% md))
  expect_true("### About the centre" %in% md)
  expect_true("2. The centre is clean. (`a1`, Rating scale)" %in% md)
  expect_true("4. The hours suit me. (`a3`, Rating scale)" %in% md)
})

test_that("a Likert run that shares 1 answer set prints the set once", {
  md <- plan_section(sframe_plan_md(sframe_plan_blocks(questionnaire_instrument())))
  expect_identical(sum(md == "- Agree" | md == "    - Agree"), 1L)
  expect_true("Questions 2 to 4 share these answer options:" %in% md)
  expect_lt(match("Questions 2 to 4 share these answer options:", md),
            match("2. The centre is clean. (`a1`, Rating scale)", md))
})

test_that("the HTML plan nests the options under their question", {
  html <- sframe_plan_html(sframe_plan_blocks(questionnaire_instrument()))
  expect_match(html, paste0("<li>How often do you visit? <code>visits</code> ",
                            "(Single choice, required)<ul class=\"sf-options\">",
                            "<li>Never</li><li>Monthly</li></ul></li>"), fixed = TRUE)
  expect_match(html, "<h3>About the centre</h3>", fixed = TRUE)
})
