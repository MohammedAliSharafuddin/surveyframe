# tests/testthat/test-remove-response.R
#
# Removing a response. Recording the removal of a response changed only the
# version, so the respondent stayed in every analysis. A removal now names
# the respondent on the plan's data quality question
# (options$exclude_respondents), which excludes them from the quality
# screen, reliability, the analyses and the report. It is recorded as a
# correction that names the respondent, and putting the response back is
# recorded the same way. The response data are never changed.

remove_demo <- function(name) {
  d <- sframe_demo(name, preview = FALSE)
  d$instrument <- read_sframe(d$instrument_path)
  d
}

test_that("sframe_quality_results() excludes a named respondent", {
  d <- remove_demo("two_group")
  qr <- sframe_quality_results(d$responses, d$instrument,
                               exclude_respondents = "DEMO-051")
  expect_identical(qr$exclusions$respondent, "DEMO-051")
  expect_match(qr$exclusions$reasons, "removed from the analysis by an amendment", fixed = TRUE)
  expect_identical(qr$summary$n_excluded, 1L)
  expect_identical(qr$removed$ids, "DEMO-051")
  expect_identical(qr$removed$not_found, character(0))
  # An id the data do not hold excludes no one and is named.
  qr2 <- sframe_quality_results(d$responses, d$instrument,
                                exclude_respondents = "NOT-THERE")
  expect_identical(nrow(qr2$exclusions), 0L)
  expect_identical(qr2$removed$not_found, "NOT-THERE")
})

test_that("a removed respondent leaves every analysis on a plan with no quality question", {
  d <- remove_demo("two_group")
  expect_identical(sframe_removed_respondents(d$instrument), character(0))
  after <- sframe_set_removed_respondents(d$instrument, "DEMO-051")
  expect_identical(sframe_removed_respondents(after), "DEMO-051")
  # A data quality question carries the removal.
  q <- Filter(function(b) identical(sframe_analysis_method(b), "quality"), after$analysis_plan)
  expect_length(q, 1)
  expect_identical(as.character(unlist(q[[1]]$options$exclude_respondents)), "DEMO-051")
  expect_true(sframe_is_valid(validate_sframe(after, strict = FALSE)))

  kept <- sframe_with_exclusions(TRUE, sframe_screen_data(d$responses, after))
  expect_identical(nrow(kept), nrow(d$responses) - 1L)
  expect_false("DEMO-051" %in% kept$respondent_id)
  # The response data themselves are untouched.
  expect_true("DEMO-051" %in% d$responses$respondent_id)
  expect_identical(nrow(sframe_plan_quality(d$responses, after)$exclusions), 1L)
  # The declared analyses leave the respondent out.
  res <- suppressWarnings(run_analysis_plan(d$responses, after))
  expect_identical(attr(res, "exclusions")$respondent, "DEMO-051")
  expect_equal(res$RQ1$n_total, nrow(d$responses) - 1L)
})

test_that("removing a response is a correction that names the respondent", {
  d <- remove_demo("two_group")
  after <- sframe_set_removed_respondents(d$instrument, "DEMO-051")
  p <- sframe_amendment_preview(d$instrument, after)
  expect_false(p$design_forced)
  amended <- suppressMessages(amend_sframe(d$instrument, after, reason_code = "bot_removal",
    reason_text = "Respondent DEMO-051 removed from every analysis because it is a test entry.",
    tier = "pipeline", version = "1.0.1"))
  log <- sframe_get_amendments(amended)
  expect_identical(log$tier, "pipeline")
  expect_match(log$reason_text, "DEMO-051", fixed = TRUE)
  path <- tempfile(fileext = ".sframe")
  write_sframe(amended, path)
  back <- read_sframe(path)
  expect_identical(sframe_removed_respondents(back), "DEMO-051")

  # Putting it back is recorded too, and leaves the plan as it was.
  restored <- sframe_set_removed_respondents(back, character(0))
  expect_identical(length(restored$analysis_plan), length(d$instrument$analysis_plan))
  expect_false(sframe_amendment_preview(back, restored)$design_forced)
  again <- suppressMessages(amend_sframe(back, restored, reason_code = "data_correction",
    reason_text = "Respondent DEMO-051 put back into every analysis because the entry is genuine.",
    tier = "pipeline", version = "1.0.2"))
  log2 <- sframe_get_amendments(again)
  expect_identical(nrow(log2), 2L)
  expect_match(log2$reason_text[2], "DEMO-051", fixed = TRUE)
  expect_identical(nrow(sframe_screen_data(d$responses, again)), nrow(d$responses))
})

test_that("a removal on an existing quality question keeps its settings and stays a correction", {
  d <- remove_demo("first_survey")
  before_ex <- sframe_plan_exclusions(d$responses, d$instrument)
  expect_false("DEMO-010" %in% before_ex$respondent)
  after <- sframe_set_removed_respondents(d$instrument, "DEMO-010")
  expect_identical(length(after$analysis_plan), length(d$instrument$analysis_plan))
  q <- Filter(function(b) identical(sframe_analysis_method(b), "quality"), after$analysis_plan)[[1]]
  expect_identical(q$options$speed_ratio, 1 / 3)
  expect_false(sframe_amendment_preview(d$instrument, after)$design_forced)
  ex <- sframe_plan_exclusions(d$responses, after)
  expect_setequal(ex$respondent, c(before_ex$respondent, "DEMO-010"))
  # The plan says who was removed.
  words <- sframe_quality_rule_words(q, after)
  expect_true(any(grepl("DEMO-010", words, fixed = TRUE)))
})

test_that("any other change to the quality question is still a design amendment", {
  d <- remove_demo("first_survey")
  after <- sframe_set_removed_respondents(d$instrument, "DEMO-010")
  k <- which(vapply(after$analysis_plan, function(b) identical(sframe_analysis_method(b), "quality"),
                    logical(1)))
  after$analysis_plan[[k]]$options$exclude <- list("speed")
  expect_true(sframe_amendment_preview(d$instrument, after)$design_forced)
  d2 <- remove_demo("two_group")
  after2 <- sframe_set_removed_respondents(d2$instrument, "DEMO-051")
  k2 <- length(after2$analysis_plan)
  after2$analysis_plan[[k2]]$options$exclude <- list("speed")
  expect_true(sframe_amendment_preview(d2$instrument, after2)$design_forced)
})

test_that("validation names a removal list that is not respondent ids", {
  d <- remove_demo("first_survey")
  after <- d$instrument
  k <- which(vapply(after$analysis_plan, function(b) identical(sframe_analysis_method(b), "quality"),
                    logical(1)))
  after$analysis_plan[[k]]$options$exclude_respondents <- list("")
  v <- validate_sframe(after, strict = FALSE)
  expect_false(sframe_is_valid(v))
  expect_true(any(grepl("exclude_respondents", sframe_problems(v), fixed = TRUE)))
})
