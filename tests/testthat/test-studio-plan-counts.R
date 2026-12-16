# tests/testthat/test-studio-plan-counts.R
#
# Open Questionnaire's summary counted every plan block as a research
# question, so a study with 2 research questions and 3 reliability checks
# read "Research questions 5". The summary now counts them apart, as the
# plan labels them.

counts_instrument <- function() {
  ins <- sframe_demo("likert_scale", preview = FALSE)$instrument
  # The reliability and item checks serve no objective, so the plan labels
  # them Check 1 to Check 3. Scale descriptives and data quality stay RQs.
  for (i in 2:4) ins$analysis_plan[[i]]$objective <- ""
  ins
}

test_that("plan counts follow the plan's own labels", {
  ins <- counts_instrument()
  expect_identical(sframe_plan_labels(ins$analysis_plan),
                   c("RQ 1", "Check 1", "Check 2", "Check 3", "RQ 2"))
  expect_identical(sframe_plan_counts(ins$analysis_plan),
                   c(research_questions = 2L, checks = 3L))
  expect_identical(sframe_plan_counts(list()),
                   c(research_questions = 0L, checks = 0L))
})

stat_pairs <- function(html) {
  val <- regmatches(html, gregexpr('class="stat-val[^"]*"[^>]*>[^<]*<', html))[[1]]
  lbl <- regmatches(html, gregexpr('class="stat-lbl"[^>]*>[^<]*<', html))[[1]]
  setNames(sub(".*>([^<]*)<$", "\\1", val), sub(".*>([^<]*)<$", "\\1", lbl))
}

test_that("Open Questionnaire counts research questions and checks apart", {
  skip_if_not_installed("shiny")
  studio_save_server({
    html <- paste(output$instrument_summary_card$html, collapse = "")
    got <- stat_pairs(html)
    expect_identical(got[["Research questions"]], "2")
    expect_identical(got[["Checks"]], "3")
  }, instrument = counts_instrument(), screen = "open")
})

test_that("a plan with no checks shows no Checks box", {
  skip_if_not_installed("shiny")
  studio_save_server({
    html <- paste(output$instrument_summary_card$html, collapse = "")
    got <- stat_pairs(html)
    expect_identical(got[["Research questions"]], "2")
    expect_false("Checks" %in% names(got))
  }, instrument = sframe_demo("two_group", preview = FALSE)$instrument,
  screen = "open")
})
