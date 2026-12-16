# tests/testthat/test-regression-predictor-apa.R
# A linear regression's decision rule asks for the effect size with its 95%
# CI, but the result gave no interval for beta, its APA line gave only R
# squared, F and p, and the only assumption check was residual normality,
# though the method registry lists VIF and Cook's distance. The result now
# carries beta's 95% CI, an APA sentence for each predictor, and VIF and
# Cook's distance checks. Demo data only.

reg_demo <- function() {
  d <- sframe_demo("correlation_regression")
  r <- suppressMessages(run_analysis_plan(d$responses, d$instrument))
  list(demo = d, result = r$RQ5)
}

# The model the runner fits, rebuilt in base R from the demo's responses.
reg_base_fit <- function(responses, outcome, predictors, scaled = FALSE) {
  md <- stats::na.omit(responses[c(predictors, outcome)])
  if (scaled) for (v in c(predictors, outcome)) md[[v]] <- as.numeric(scale(md[[v]]))
  stats::lm(stats::reformulate(predictors, outcome), data = md)
}

preds <- c("sessions_attended", "networking_minutes")

test_that("beta carries its 95% CI from the model on standardised variables", {
  x <- reg_demo()
  co <- x$result$coefficients
  fz <- reg_base_fit(x$demo$responses, "overall_value", preds, scaled = TRUE)
  ciz <- stats::confint(fz)
  expect_equal(co[preds, "beta_ci_low"], unname(ciz[preds, 1]), tolerance = 1e-8)
  expect_equal(co[preds, "beta_ci_high"], unname(ciz[preds, 2]), tolerance = 1e-8)
  # The same interval as B's, times SD(x) / SD(y).
  md <- stats::na.omit(x$demo$responses[c(preds, "overall_value")])
  k <- vapply(preds, function(p) stats::sd(md[[p]]), numeric(1)) / stats::sd(md$overall_value)
  expect_equal(co[preds, "beta_ci_low"], co[preds, "ci_low"] * unname(k), tolerance = 1e-8)
  expect_true(is.na(co["(Intercept)", "beta_ci_low"]))
})

test_that("the APA line gives each predictor's beta, its CI, t and p", {
  x <- reg_demo()
  fit <- reg_base_fit(x$demo$responses, "overall_value", preds)
  fz <- reg_base_fit(x$demo$responses, "overall_value", preds, scaled = TRUE)
  s <- summary(fit)$coefficients
  ciz <- stats::confint(fz)
  b <- stats::coef(fz)
  apa <- x$result$apa
  expect_match(apa, "^R\u00b2 = \\.467, F\\(2, 57\\) = 24\\.93, p < \\.001\\. ")
  for (p in preds) {
    piece <- sprintf("\u03b2 = %.2f, 95%% CI [%.2f, %.2f], t(%d) = %.2f, p %s",
                     b[[p]], ciz[p, 1], ciz[p, 2], fit$df.residual, s[p, "t value"],
                     surveyframe:::sframe_p_string(s[p, "Pr(>|t|)"]))
    expect_true(grepl(piece, apa, fixed = TRUE), label = piece)
  }
  # Each predictor is named by its question wording.
  expect_match(apa, "For \"How many times did you use the service", fixed = TRUE)
  expect_match(apa, "For \"In the last 12 months", fixed = TRUE)
  # No semicolon joins the predictors.
  expect_false(grepl(";", apa, fixed = TRUE))
})

test_that("VIF and Cook's distance are assumption checks", {
  x <- reg_demo()
  chk <- x$result$assumptions$checks
  expect_true(all(c("normality", "vif", "cooks") %in% chk$check))
  md <- stats::na.omit(x$demo$responses[c(preds, "overall_value")])
  r2 <- summary(stats::lm(sessions_attended ~ networking_minutes, data = md))$r.squared
  vif <- 1 / (1 - r2)
  vrow <- chk[chk$check == "vif", , drop = FALSE]
  expect_identical(nrow(vrow), 2L)
  expect_identical(vrow$statistic, rep(sprintf("VIF = %.2f", vif), 2))
  expect_true(all(vrow$met))
  fit <- reg_base_fit(x$demo$responses, "overall_value", preds)
  cd <- stats::cooks.distance(fit)
  crow <- chk[chk$check == "cooks", , drop = FALSE]
  expect_identical(nrow(crow), 1L)
  expect_identical(crow$statistic,
                   sprintf("largest D = %.2f, %d of %d above 4/n = %.3f",
                           max(cd), sum(cd > 4 / length(cd)), length(cd), 4 / length(cd)))
  expect_identical(crow$met, max(cd) <= 1)
  # The sentence the report prints names both checks and their values.
  s <- x$result$assumptions$sentence
  expect_match(s, "VIF under 10", fixed = TRUE)
  expect_match(s, "Cook's distance under 1", fixed = TRUE)
  expect_match(s, sprintf("VIF is %.2f", vif), fixed = TRUE)
  expect_match(s, sprintf("The largest Cook's distance is %.2f", max(cd)), fixed = TRUE)
  expect_match(x$result$advisory, "Cook's distance", fixed = TRUE)
})

test_that("a categorical predictor's terms give B with its CI in the APA line", {
  d <- sframe_demo("multi_group")
  ins <- d$instrument
  ins$analysis_plan <- list(list(
    id = "RQ1", research_question = "What goes with sessions attended?",
    family = "regression", method = "regression_linear",
    roles = list(dependent = "sessions_attended", predictors = c("age", "attendee_role"))))
  r <- suppressMessages(run_analysis_plan(d$responses, ins))$RQ1
  expect_null(r$error)
  co <- r$coefficients
  role_terms <- grep("^attendee_role", rownames(co), value = TRUE)
  expect_true(length(role_terms) >= 1)
  for (tm in role_terms) {
    piece <- sprintf("B = %.2f, 95%% CI [%.2f, %.2f]", co[tm, 1], co[tm, "ci_low"], co[tm, "ci_high"])
    expect_true(grepl(piece, r$apa, fixed = TRUE), label = piece)
  }
  expect_match(r$apa, sprintf("\u03b2 = %.2f, 95%% CI [%.2f, %.2f]", co["age", "beta"],
                              co["age", "beta_ci_low"], co["age", "beta_ci_high"]), fixed = TRUE)
  # VIF for the numeric predictor, regressed on the categorical one.
  chk <- r$assumptions$checks
  expect_identical(sum(chk$check == "vif"), 1L)
})

test_that("Studio shows the assumption check under a result", {
  app <- system.file("shiny", "app.R", package = "surveyframe")
  skip_if(!nzchar(app) || !file.exists(app), "studio app not available")
  skip_if_not_installed("shiny")
  txt <- readLines(app, warn = FALSE)
  from <- grep("^studio_assumption_note <- function", txt)[1]
  expect_false(is.na(from))
  to <- from - 1 + which(txt[from:length(txt)] == "}")[1]
  env <- new.env(parent = asNamespace("surveyframe"))
  env$tags <- shiny::tags
  env$HTML <- shiny::HTML
  eval(parse(text = paste(txt[from:to], collapse = "\n")), envir = env)
  x <- reg_demo()
  html <- as.character(env$studio_assumption_note(x$result))
  expect_match(html, "Cook's distance", fixed = TRUE)
  expect_match(html, "VIF", fixed = TRUE)
  expect_null(env$studio_assumption_note(list(test = "frequency")))
  # The result card calls it.
  expect_true(any(grepl("studio_assumption_note(result)", txt, fixed = TRUE)))
})

test_that("the report prints each predictor's beta with its CI and the new checks", {
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("correlation_regression")
  out <- tempfile(fileext = ".html")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(render_report(d$instrument, d$responses, output_file = out, open = FALSE))
  html <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(html, "\u03b2 = 0.52, 95% CI [0.33, 0.71], <em>t</em>(57) = 5.39", fixed = TRUE)
  expect_true(grepl("VIF under 10 and Cook's distance under 1 are met", html, fixed = TRUE))
  expect_true(grepl("The largest Cook's distance is 0.14", html, fixed = TRUE))
})
