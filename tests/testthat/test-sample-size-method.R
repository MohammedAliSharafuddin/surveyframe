# The Plan dialog's "How many respondents?" numbers come from R:
# sframe_sample_size_plan(), power.t.test() for paired designs, and the rank
# tests' efficiency (0.955 normal, 0.864 at least) on top.

test_that("each method's size matches its base R or pwr calculation", {
  expect_identical(sframe_sample_size_for_method("t_test_ind", 0.5)$n, 128L)
  expect_identical(sframe_sample_size_for_method("t_test_ind", 0.5)$per_group, 64L)
  expect_identical(sframe_sample_size_for_method("t_test_pair", 0.5)$n,
                   as.integer(ceiling(stats::power.t.test(delta = 0.5, sd = 1, power = 0.8, type = "paired")$n)))
  mw <- sframe_sample_size_for_method("mann_whitney", 0.5)
  expect_identical(c(mw$n_rank_normal, mw$n_rank_any), as.integer(ceiling(128 / c(0.955, 0.864))))
})

test_that("an assumed effect is flagged, and an unsupported method says so", {
  expect_true(sframe_sample_size_for_method("t_test_ind")$assumed)
  expect_match(sframe_sample_size_for_method("t_test_ind")$message, "placeholder", fixed = TRUE)
  expect_false(sframe_sample_size_for_method("chi_square")$supported)
})

test_that("a one-sided plan gets the one-sided sample size", {
  # The calculator took no direction, so a plan declaring options$alternative
  # as greater or less was given the two-sided number, which is too many.
  ind <- sframe_sample_size_for_method("t_test_ind", effect = 0.5, alternative = "greater")
  expect_identical(ind$n, as.integer(2 * ceiling(stats::power.t.test(
    delta = 0.5, sd = 1, sig.level = 0.05, power = 0.8, alternative = "one.sided")$n)))
  expect_lt(ind$n, sframe_sample_size_for_method("t_test_ind", effect = 0.5)$n)
  expect_match(ind$message, "one-sided", fixed = TRUE)
  pair <- sframe_sample_size_for_method("wilcoxon_pair", effect = 0.5, alternative = "less")
  expect_identical(pair$n, as.integer(ceiling(stats::power.t.test(
    delta = 0.5, sd = 1, sig.level = 0.05, power = 0.8, type = "paired",
    alternative = "one.sided")$n)))
  cor1 <- sframe_sample_size_for_method("correlation_pearson", effect = 0.3, alternative = "greater")
  expect_identical(cor1$n, as.integer(ceiling(((stats::qnorm(0.95) + stats::qnorm(0.8)) /
                                                 atanh(0.3))^2 + 3)))
  expect_identical(sframe_sample_size_for_method("t_test_ind", effect = 0.5,
                                                 alternative = "two.sided")$n,
                   sframe_sample_size_for_method("t_test_ind", effect = 0.5)$n)
  # An F test has no direction, so the option leaves ANOVA as it was.
  expect_identical(sframe_sample_size_for_method("anova_one", effect = 0.25, alternative = "greater")$n,
                   sframe_sample_size_for_method("anova_one", effect = 0.25)$n)
})

test_that("SurveyStudio passes the plan's direction to the calculator", {
  src <- paste(readLines(system.file("shiny", "app.R", package = "surveyframe"), warn = FALSE),
               collapse = "\n")
  expect_true(grepl("alternative = as.character(q$alternative %||% \"two.sided\")", src, fixed = TRUE))
  b <- paste(readLines(system.file("builder", "survey_builder.html", package = "surveyframe"), warn = FALSE),
             collapse = "\n")
  expect_true(grepl("alternative:", sub("(?s).*function rqSizeAsk\\(\\)(.*?)\nfunction rqSizeShow.*", "\\1", b, perl = TRUE), fixed = TRUE))
})
