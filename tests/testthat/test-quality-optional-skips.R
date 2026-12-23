# tests/testthat/test-quality-optional-skips.R
#
# A question the respondent may skip, one the instrument does not mark
# required, counted as missing in Quality and flagged a respondent who only
# skipped what they were allowed to skip. Where an instrument marks some
# questions required, the respondent rate and its flag now count only those,
# and the optional skips are reported apart. A respondent who answered none
# of the optional questions may have stopped early, so they are still
# flagged when their rate over every question passes the threshold. An
# instrument that marks no question required does not say which are
# optional, so every question counts there, as before.

optional_instrument <- function(required = c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE)) {
  ids <- paste0("q", seq_along(required))
  items <- Map(function(id, req) sframe_item(id, paste("Question", id), type = "likert",
                                             choice_set = "ag5", required = req),
               ids, required)
  sframe_instrument("Optional", components = c(list(
    sframe_choice_set("ag5", values = 1:5, labels = c("1", "2", "3", "4", "5"))),
    unname(items)))
}

skipped_data <- function() {
  data.frame(q1 = c(4, 3, 5, 4), q2 = c(4, 3, NA, 4), q3 = c(4, 3, NA, 4),
             q4 = c(NA, 2, 5, NA), q5 = c(NA, 2, 5, NA), q6 = c(3, 2, 5, NA))
}

test_that("skipping only optional questions does not flag a respondent", {
  qr <- sframe_quality_results(skipped_data(), optional_instrument())
  # Respondent 1 skipped 2 of the 3 optional questions and answered every
  # required one.
  expect_equal(qr$missing$respondent_miss_required[1], 0)
  expect_false(1L %in% qr$missing$flagged_rows)
  # Respondent 3 left 2 of 3 required questions blank and is still flagged.
  expect_equal(qr$missing$respondent_miss_required[3], 2 / 3)
  expect_true(3L %in% qr$missing$flagged_rows)
  # The optional skips are reported apart, and the old figure stays.
  expect_identical(as.integer(qr$missing$optional_skipped), c(2L, 0L, 0L, 3L))
  expect_equal(qr$missing$respondent_miss, c(2, 0, 2, 3) / 6)
  expect_true(qr$missing$counts_required_only)
  out <- paste(capture.output(print(qr)), collapse = "\n")
  expect_match(out, "threshold on required questions", fixed = TRUE)
  expect_match(out, "Optional questions left blank: 5 by 2 respondents", fixed = TRUE)
})

test_that("a respondent who answered no optional question is flagged as stopping early", {
  qr <- sframe_quality_results(skipped_data(), optional_instrument())
  expect_true(4L %in% qr$missing$flagged_rows)
  expect_identical(qr$missing$stopped_early, 4L)
  why <- qr$flags
  why <- why[why$row == 4L & why$check == "Missing answers", "reason"]
  expect_match(why, "Answered none of the optional questions and left 50% of the questions shown unanswered",
               fixed = TRUE)
})

test_that("an instrument that marks no question required counts every question", {
  qr <- sframe_quality_results(skipped_data(), optional_instrument(rep(FALSE, 6)))
  expect_equal(qr$missing$respondent_miss_required, c(2, 0, 2, 3) / 6)
  expect_false(qr$missing$counts_required_only)
  expect_true(all(c(1L, 3L, 4L) %in% qr$missing$flagged_rows))
})
