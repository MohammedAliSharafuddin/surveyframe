# tests/testthat/test-cochran-q.R
#
# C1. Cochran's Q recoded each value by testing membership of a list of
# positive codes, so NA became 0 before complete-case filtering and a missing
# response was counted as an observed failure. Any unrecognised code, such as
# 2 or "maybe", also became 0. The review's case: rows (1,0,0), (0,1,0) and
# (1,NA,0) give Q = 1 on N = 2 complete rows, and the package reported Q = 2 on
# N = 3. There was no Cochran test at all.

# Textbook Cochran's Q on a complete 0/1 matrix, written independently.
reference_q <- function(m) {
  k <- ncol(m); cs <- colSums(m); rs <- rowSums(m)
  (k - 1) * (k * sum(cs^2) - sum(cs)^2) / (k * sum(rs) - sum(rs^2))
}

test_that("C1: a missing response removes the row, never counts as 0", {
  d <- data.frame(a = c(1, 0, 1), b = c(0, 1, NA), c = c(0, 0, 0))
  res <- sframe_run_cochran_q(d, list(measures = c("a", "b", "c")))

  expect_null(res$error)
  expect_identical(res$n, 2L)
  expect_equal(res$Q, 1)
  expect_equal(res$p, stats::pchisq(1, df = 2, lower.tail = FALSE))
})

test_that("C1: Q matches the reference on a larger fixture with missing cells", {
  set.seed(11)
  m <- matrix(rbinom(120, 1, c(.3, .5, .7)), ncol = 3, byrow = TRUE)
  m[c(4, 17, 30)] <- NA
  d <- as.data.frame(m)
  complete <- m[stats::complete.cases(m), ]
  res <- sframe_run_cochran_q(d, list(measures = names(d)))

  expect_identical(res$n, nrow(complete))
  expect_equal(res$Q, reference_q(complete))
})

test_that("C1: yes/no and TRUE/FALSE codes are read as 1 and 0", {
  d <- data.frame(a = c("yes", "no", "Yes", "no"), b = c(TRUE, TRUE, FALSE, FALSE),
                  c = c("1", "0", "0", "0"), stringsAsFactors = FALSE)
  res <- sframe_run_cochran_q(d, list(measures = c("a", "b", "c")))
  m <- cbind(c(1, 0, 1, 0), c(1, 1, 0, 0), c(1, 0, 0, 0))
  expect_equal(res$Q, reference_q(m))
})

test_that("C1: a value that is not a binary code is reported, not read as 0", {
  d <- data.frame(a = c(1, 0, 2), b = c(0, 1, 1), c = c(0, 0, 1))
  res <- sframe_run_cochran_q(d, list(measures = c("a", "b", "c")))
  expect_false(is.null(res$error))
  expect_match(res$error, "2")
})

test_that("C1: rows with no variation give an explained result, not NaN", {
  d <- data.frame(a = c(1, 0, 1), b = c(1, 0, 1), c = c(1, 0, 1))
  res <- sframe_run_cochran_q(d, list(measures = c("a", "b", "c")))
  expect_false(is.null(res$error))
  expect_false(isTRUE(is.nan(res$Q)))
})

test_that("the follow-up pairs use the package's own McNemar rule", {
  # They used R's default, which applies Edwards' correction whatever the
  # number of changed pairs, so a pair could differ from the same pair tested
  # by a McNemar question.
  d <- sv_fixture("repeated")
  vars <- c("b1", "b2", "b3")
  ph <- sframe_posthoc_results(d, method = "cochran_q", measures = vars)$tables$pairwise_mcnemar
  for (i in seq_len(nrow(ph))) {
    one <- sframe_run_mcnemar(d, list(variables = c(ph$measure_1[i], ph$measure_2[i])))
    expect_equal(ph$statistic[i], one$statistic)
    expect_equal(ph$p[i], one$p)
    expect_identical(ph$p_method[i], one$p_method)
  }
  # b1 against b3 has 17 and 9 changed pairs, 26 in all: chi-square, uncorrected.
  k <- ph$measure_1 == "b1" & ph$measure_2 == "b3"
  expect_equal(ph$statistic[k], (17 - 9)^2 / 26)
  expect_equal(ph$p[k], stats::pchisq((17 - 9)^2 / 26, 1, lower.tail = FALSE))
  # b1 against b2 has 7 and 7: the exact test.
  k <- ph$measure_1 == "b1" & ph$measure_2 == "b2"
  expect_equal(ph$p[k], stats::binom.test(7, 14)$p.value)
  expect_equal(ph$p_adjusted, stats::p.adjust(ph$p, "holm"))
})

test_that("a pair nobody changed between has no follow-up test", {
  d <- data.frame(a = c(1, 0, 1, 0, 1, 0), b = c(1, 0, 1, 0, 1, 0), c = c(0, 0, 1, 1, 0, 1))
  ph <- sframe_posthoc_results(d, method = "cochran_q", measures = c("a", "b", "c"))$tables$pairwise_mcnemar
  expect_identical(nrow(ph), 3L)
  expect_true(is.na(ph$p[1]) && is.na(ph$statistic[1]) && is.na(ph$p_adjusted[1]))
  expect_false(anyNA(ph$p[2:3]))
})
