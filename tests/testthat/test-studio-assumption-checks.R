# tests/testthat/test-studio-assumption-checks.R
#
# Studio's Run results showed no assumption checks and no fallback. A t test
# card had no normality or variance check, and when the plan switched to its
# pre-declared Mann-Whitney test the card carried a Mann-Whitney badge under
# a plan row naming the t test, with no reason and no planned t result,
# though the result keeps both in `assumptions`, `assumption_switch` and
# `planned`. Each card now lists the checks run (test, statistic, p and
# verdict) and, after a switch, gives the reason with the reported and the
# planned results side by side.

sac_env <- function() {
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  env
}

# first_survey's RQ3 is a t test on groups of 27 and 21. Declaring its
# Mann-Whitney alternative is a plan option: the responses are the demo's own.
sac_switched <- function() {
  d <- sframe_demo("first_survey", preview = FALSE)
  ins <- d$instrument
  ins$analysis_plan[[3]]$options$if_assumptions_fail <- "mann_whitney"
  suppressWarnings(run_analysis_plan(d$responses, ins))[[3]]
}

test_that("a switched t test shows its checks, the reason and the planned result beside the fallback", {
  skip_if_not_installed("shiny")
  env <- sac_env()
  r <- sac_switched()
  expect_identical(r$test, "mann_whitney")
  html <- as.character(env$studio_run_result_body(3, r))
  # The checks the planned t test ran, each with its statistic, p and verdict.
  expect_match(html, "Assumption checks", fixed = TRUE)
  expect_match(html, "Normality (Shapiro-Wilk)", fixed = TRUE)
  expect_match(html, "<em>W</em> = 0.96, skewness = -0.23", fixed = TRUE)
  expect_match(html, "<td class=\"num\">.357</td>", fixed = TRUE)
  expect_match(html, "<em>n</em> = 27", fixed = TRUE)
  expect_match(html, "<td>Not met</td>", fixed = TRUE)
  expect_match(html, "<td>Met</td>", fixed = TRUE)
  # Welch's t test does not assume equal variances, and the card says so.
  expect_match(html, "Equal variances", fixed = TRUE)
  expect_match(html, "Not needed for Welch's t test", fixed = TRUE)
  # The switch: its reason, then the reported and the planned results.
  expect_match(html, "Pre-declared fallback", fixed = TRUE)
  expect_match(html, r$assumption_switch$reason, fixed = TRUE)
  expect_match(html, "Reported: Mann-Whitney U test", fixed = TRUE)
  expect_match(html, "Planned: Welch's t test (independent samples)", fixed = TRUE)
  expect_match(html, "class=\"sf-switch-pair\"", fixed = TRUE)
  expect_match(html, sprintf("<em>t</em>(%.2f) = %.2f", r$planned$df, r$planned$t), fixed = TRUE)
  expect_match(html, "<em>U</em> = ", fixed = TRUE)
  # The badge under the plan row names what the reported test stands in for.
  expect_match(html, "Fallback for Welch's t test", fixed = TRUE)
  expect_match(html, paste0("The plan's test was Welch's t test (independent samples). Its pre-declared ",
                            "alternative, Mann-Whitney U test, is reported in its place because ",
                            r$assumption_switch$reason, "."), fixed = TRUE)
})

test_that("a t test that keeps its plan shows its checks, a mild departure and no switch", {
  skip_if_not_installed("shiny")
  env <- sac_env()
  d <- sframe_demo("two_group", preview = FALSE)
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  html <- as.character(env$studio_run_result_body(1, res$RQ1))
  expect_match(html, "Assumption checks", fixed = TRUE)
  expect_match(html, "<td class=\"num\">.040</td>", fixed = TRUE)
  expect_match(html, "<td class=\"num\">.023</td>", fixed = TRUE)
  # Shapiro-Wilk p under .05 with a skewness under 1 is never called met.
  expect_match(html, "<td>Mild departure</td>", fixed = TRUE)
  expect_match(html, "Not needed for Welch's t test", fixed = TRUE)
  expect_false(grepl("Pre-declared fallback", html, fixed = TRUE))
  expect_false(grepl("sf-switch-pair", html, fixed = TRUE))
  # A Mann-Whitney test planned as such carries no checks.
  expect_null(env$studio_assumption_block(res$RQ2))
})

test_that("a one-way ANOVA shows Brown-Forsythe's test of equal variances with its checks", {
  skip_if_not_installed("shiny")
  env <- sac_env()
  d <- sframe_demo("multi_group", preview = FALSE)
  r <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))[[1]]
  html <- as.character(env$studio_assumption_block(r))
  expect_match(html, "Equal variances (Brown-Forsythe)", fixed = TRUE)
  expect_match(html, sprintf("<em>F</em>(%d, %d) = %.2f", as.integer(r$brown_forsythe$df1),
                             as.integer(r$brown_forsythe$df2), r$brown_forsythe$F), fixed = TRUE)
  expect_match(html, "<em>n</em> = 25", fixed = TRUE)
})

test_that("a declared alternative that was not needed is named under the checks", {
  skip_if_not_installed("shiny")
  env <- sac_env()
  d <- sframe_demo("two_group", preview = FALSE)
  ins <- d$instrument
  ins$analysis_plan[[1]]$options$if_assumptions_fail <- "mann_whitney"
  r <- suppressWarnings(run_analysis_plan(d$responses, ins))[[1]]
  expect_identical(r$test, "t_test_ind")
  html <- as.character(env$studio_assumption_block(r))
  expect_match(html, "The pre-declared alternative, Mann-Whitney U test, was not needed", fixed = TRUE)
})

test_that("the Run result card builds its body from the shared helper", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(src, "studio_run_result <- function(i, result) {\n    tagList(\n      studio_run_result_body(i, result),",
               fixed = TRUE)
})

test_that("the Run screen's result card shows the checks and the fallback", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("first_survey", preview = FALSE)
  ins <- d$instrument
  ins$analysis_plan[[3]]$options$if_assumptions_fail <- "mann_whitney"
  studio_save_server({
    for (j in 1:20) {
      session$elapse(1)
      session$flushReact()
    }
    html <- as.character(output$sf_run_result_3$html)
    expect_match(html, "Pre-declared fallback", fixed = TRUE)
    expect_match(html, "Assumption checks", fixed = TRUE)
    expect_match(html, "Planned: Welch's t test (independent samples)", fixed = TRUE)
  }, instrument = ins, responses = d$responses, screen = "analysis")
})

test_that("a question's wording in the checks table is marked, so a phone keeps it readable", {
  skip_if_not_installed("shiny")
  env <- sac_env()
  d <- sframe_demo("correlation_regression", preview = FALSE)
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  i <- which(vapply(res, function(r) identical(r$test, "regression_linear"), logical(1)))[1]
  html <- as.character(env$studio_run_result_body(i, res[[i]]))
  checks <- sub(".*Assumption checks</div>", "", html)
  expect_match(checks, "<td class=\"sf-text\">\"How many times did you use the service in the last 12 months?\"</td>", fixed = TRUE)
})
