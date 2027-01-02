# tests/testthat/test-report-decision.R
#
# Every research question with a planned decision rule says what its result
# means for that rule: "H0 rejected: p = .001 is below .05." or "H0 not rejected".
# A regression or a factorial ANOVA says it for each term. A rule with no p
# threshold leaves the judgement to the reader, in plain words. The line
# prints in the built-in HTML report, the Markdown sections behind the Word,
# OpenDocument and PDF reports, and the single result render.

decision <- function(r) surveyframe:::sframe_result_decision(r)

two_group_results <- function() {
  d <- sframe_demo("two_group", preview = FALSE)
  list(demo = d, results = run_analysis_plan(d$responses, d$instrument, plots = FALSE))
}

test_that("a p threshold rule is applied to the test's p", {
  r <- two_group_results()$results
  expect_identical(decision(r[[1]]), "H0 rejected: p = .001 is below .05.")
  # The Mann-Whitney p is exact with ties from R 4.6.0 (.008) and the normal
  # approximation before it (.009), so the decision must quote the p that the
  # result's own APA line prints.
  p_apa <- regmatches(r[[2]]$apa, regexpr("p = \\.[0-9]{3}", r[[2]]$apa))
  expect_match(p_apa, "^p = \\.00[89]$")
  expect_identical(decision(r[[2]]), paste0("H0 rejected: ", p_apa, " is below .05."))
  kept <- r[[1]]
  kept$p <- 0.21
  expect_identical(decision(kept), "H0 not rejected: p = .210 is not below .05.")
})

test_that("a regression says the decision for the model and each predictor", {
  d <- sframe_demo("correlation_regression", preview = FALSE)
  res <- run_analysis_plan(d$responses, d$instrument, plots = FALSE)
  reg <- Filter(function(r) identical(r$test, "regression_linear"), res)[[1]]
  out <- decision(reg)
  expect_length(out, 3)
  expect_identical(out[1], "H0 rejected for the whole model: p < .001 is below .05.")
  expect_match(out[2], "^H0 rejected for \"How many times did you use the service")
  expect_match(out[3], "^H0 rejected for \"In the last 12 months, roughly how many minutes")
  expect_false(any(grepl("Intercept", out)))
})

test_that("a factorial ANOVA says the decision for each effect, kept ones included", {
  d <- sframe_demo("multi_group", preview = FALSE)
  res <- run_analysis_plan(d$responses, d$instrument, plots = FALSE)
  two <- Filter(function(r) identical(r$test, "anova_two"), res)[[1]]
  out <- decision(two)
  expect_length(out, 3)
  expect_true(any(grepl("^H0 not rejected for \"How did you attend\\?\": p = .959 is not below .05\\.$", out)))
})

test_that("a rule with no p threshold leaves the judgement to the reader", {
  r <- two_group_results()$results[[1]]
  r$decision_rule <- "Treat the difference as meaningful when the confidence interval excludes 0."
  expect_identical(decision(r),
    "The rule sets no p value threshold, so judge this result against the rule as written.")
  r$decision_rule <- ""
  expect_identical(decision(r), character(0))
  r$decision_rule <- "Reject H0 if p < .05."
  r$error <- "It failed."
  expect_identical(decision(r), character(0))
})

test_that("the rule's threshold is read in its usual spellings", {
  f <- surveyframe:::sframe_rule_threshold
  expect_identical(f("Reject H0 if p < .05, and report d.")$value, 0.05)
  expect_identical(f("Reject H0 if the exact p < 0.01.")$value, 0.01)
  expect_identical(f("Reject H0 if p ≤ .01")$op, "<=")
  expect_identical(f("Reject H0 if p-value < .10")$value, 0.10)
  expect_identical(f("Reject H0 if p < alpha", list(alpha = 0.001))$value, 0.001)
  expect_null(f("Keep an item whose loading is above .40"))
  s <- surveyframe:::sframe_decision_sentence
  expect_identical(s(0.05, list(value = 0.05, op = "<=")), "H0 rejected: p = .050 is at or below .05.")
  expect_identical(s(0.06, list(value = 0.05, op = "<=")), "H0 not rejected: p = .060 is above .05.")
})

test_that("the built-in HTML report prints the decision under the result", {
  x <- two_group_results()
  f <- tempfile(fileext = ".html")
  surveyframe:::.render_report_html(x$demo$instrument, x$demo$responses, output_path = f,
                                    show_code = FALSE, plan_results = x$results)
  doc <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_match(doc, "<p class=\"sf-decision\">H0 rejected: <em>p</em> = .001 is below .05.</p>",
               fixed = TRUE)
  expect_lt(regexpr("Result:", doc, fixed = TRUE), regexpr("sf-decision", doc, fixed = TRUE))
})

test_that("the Markdown results section prints the decision", {
  x <- two_group_results()
  report <- sframe_report_data(instrument = x$demo$instrument, data = x$demo$responses,
                               show_code = FALSE)
  out <- paste(utils::capture.output(sframe_report_section(report, "results")), collapse = "\n")
  expect_match(out, "H0 rejected: *p* = .001 is below .05.", fixed = TRUE)
})

test_that("a regression's decision prints as one line per term in HTML", {
  d <- sframe_demo("correlation_regression", preview = FALSE)
  res <- run_analysis_plan(d$responses, d$instrument, plots = FALSE)
  reg <- Filter(function(r) identical(r$test, "regression_linear"), res)[[1]]
  html <- surveyframe:::sframe_decision_html(reg)
  expect_match(html, "^<ul class=\"sf-decision\">")
  expect_identical(lengths(regmatches(html, gregexpr("<li>", html))), 3L)
  md <- surveyframe:::sframe_decision_md(reg)
  expect_identical(lengths(regmatches(md, gregexpr("(^|\n)- ", md))), 3L)
})
