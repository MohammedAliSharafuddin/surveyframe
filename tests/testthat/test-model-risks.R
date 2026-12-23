# tests/testthat/test-model-risks.R
#
# Warnings for risky model choices. Each says what was found, why it
# matters and what to check, names its cutoff as a rule of thumb, never
# changes the model or stops the fit, and shows in the R result, in the
# plan result every report reads and under the result in SurveyStudio.
# SYNTHETIC answers throughout.

skip_if_not_installed("lavaan")

risk_study <- function(n = 300, seed = 31, bad = FALSE, pls_n = NULL) {
  set.seed(seed)
  f <- matrix(stats::rnorm(n * 2), n) %*% chol(matrix(c(1, .4, .4, 1), 2))
  q <- sapply(c(.8, .75, .7), function(l) l * f[, 1] + sqrt(1 - l^2) * stats::rnorm(n))
  s <- sapply(c(.8, .75, .7), function(l) l * f[, 2] + sqrt(1 - l^2) * stats::rnorm(n))
  # A "reflective" construct whose third item runs against the other 2.
  if (bad) s[, 3] <- -s[, 3]
  x <- cbind(q, s)
  resp <- as.data.frame(apply(x, 2, function(v) as.integer(cut(v, c(-Inf, -1.2, -0.4, 0.4, 1.2, Inf)))))
  names(resp) <- c(paste0("q", 1:3), paste0("s", 1:3))
  cs <- sframe_choice_set("ag5", 1:5, c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree"))
  items <- lapply(names(resp), function(i) sframe_item(i, paste("Item", i), type = "likert", choice_set = "ag5"))
  cons <- list(sframe_construct("quality", "Service quality", items = paste0("q", 1:3)),
               sframe_construct("sat", "Satisfaction", items = paste0("s", 1:3)))
  paths <- list(sframe_path("quality", "sat"))
  models <- list(sframe_model_spec("m_cfa", type = "cfa", constructs = cons),
                 sframe_model_spec("m_sem", type = "cb_sem", constructs = cons, paths = paths))
  list(responses = resp, instrument = sframe_instrument("Risks", components = c(list(cs), items), models = models))
}

test_that("a reflective construct whose items do not move together is warned about, and fitted as declared", {
  st <- risk_study(bad = TRUE)
  r <- suppressWarnings(sframe_fit_cfa(st$responses, st$instrument, "m_cfa"))
  expect_identical(r$status, "ok")
  w <- r$diagnostics$risks
  expect_length(w, 1)
  expect_match(w, "Construct 'Satisfaction' is measured reflectively", fixed = TRUE)
  expect_match(w, "lowest r = -", fixed = TRUE)
  expect_match(w, "Check the wording and the reverse coding", fixed = TRUE)
  expect_match(w, "rule of thumb", fixed = TRUE)
  # The fit is the one lavaan gives for the same syntax: nothing was changed.
  direct <- lavaan::cfa("quality =~ q1 + q2 + q3\nsat =~ s1 + s2 + s3", data = st$responses, estimator = "MLR")
  expect_equal(r$measurement$fit$chisq, unname(lavaan::fitMeasures(direct, "chisq.scaled")), tolerance = 1e-8)
  expect_output(print(r), "Warning: Construct 'Satisfaction'", fixed = TRUE)
})

test_that("items that move together give no warning", {
  st <- risk_study(bad = FALSE)
  r <- suppressWarnings(sframe_fit_cfa(st$responses, st$instrument, "m_cfa"))
  expect_length(r$diagnostics$risks, 0)
})

test_that("a plan block carries the warning to every report and to Studio", {
  st <- risk_study(bad = TRUE)
  sframe_plan(st$instrument) <- list(list(id = "B1", research_question = "Fit?", family = "model",
                                          method = "cfa_fit", roles = list(model = "m_cfa")))
  res <- suppressWarnings(run_analysis_plan(st$responses, st$instrument, scored = FALSE))$B1
  expect_null(res$error)
  expect_match(res$advisory, "^Warning: Construct 'Satisfaction'")
  expect_length(res$risks, 1)
  out <- tempfile(fileext = ".html")
  suppressMessages(render_report(st$instrument, st$responses, output_file = out, sections = "full", open = FALSE))
  html <- paste(readLines(out, warn = FALSE), collapse = "\n")
  # Quarto sets straight quotes as curly ones, the built-in report as entities.
  expect_match(html, "Construct (&#39;|'|\u2018)Satisfaction(&#39;|'|\u2019) is measured reflectively")
  app <- paste(readLines(system.file("shiny", "app.R", package = "surveyframe"), warn = FALSE), collapse = "\n")
  expect_match(app, "if (length(result$risks))", fixed = TRUE)
})

test_that("PLS-SEM warns about 2-item constructs, a small sample and an overlapping formative item", {
  skip_if_not_installed("seminr")
  set.seed(41)
  n <- 25
  a <- stats::rnorm(n)
  f1 <- a + stats::rnorm(n, sd = .1)
  f2 <- a + stats::rnorm(n, sd = .1)
  f3 <- stats::rnorm(n)
  y <- .5 * a + stats::rnorm(n)
  cut5 <- function(v) as.integer(cut(v, c(-Inf, -1.2, -0.4, 0.4, 1.2, Inf)))
  resp <- data.frame(f1 = cut5(f1), f2 = cut5(f2), f3 = cut5(f3), y1 = cut5(y + stats::rnorm(n, sd = .4)),
                     y2 = cut5(y + stats::rnorm(n, sd = .4)))
  cs <- sframe_choice_set("ag5", 1:5, as.character(1:5))
  items <- lapply(names(resp), function(i) sframe_item(i, paste("Item", i), type = "likert", choice_set = "ag5"))
  cons <- list(sframe_construct("form", "Formed", items = c("f1", "f2", "f3"), mode = "formative"),
               sframe_construct("out", "Outcome", items = c("y1", "y2")))
  m <- sframe_model_spec("m_pls", type = "pls_sem", constructs = cons, paths = list(sframe_path("form", "out")))
  ins <- sframe_instrument("PLS risks", components = c(list(cs), items), models = list(m))
  r <- suppressWarnings(sframe_fit_pls(resp, ins, "m_pls", bootstrap = 0))
  expect_identical(r$status, "ok")
  w <- paste(r$diagnostics$risks, collapse = "\n")
  expect_match(w, "Construct 'Outcome' has 2 items", fixed = TRUE)
  expect_match(w, "10 times rule", fixed = TRUE)
  expect_match(w, "of formative construct 'Formed' has VIF", fixed = TRUE)
  # A large sample with 3 items each, and items that do not overlap, gives none.
  set.seed(42)
  n <- 300
  z <- stats::rnorm(n)
  big <- data.frame(f1 = cut5(stats::rnorm(n)), f2 = cut5(stats::rnorm(n)), f3 = cut5(stats::rnorm(n)))
  zz <- .4 * (big$f1 + big$f2) + stats::rnorm(n)
  big$y1 <- cut5(zz + stats::rnorm(n, sd = .4)); big$y2 <- cut5(zz + stats::rnorm(n, sd = .4)); big$y3 <- cut5(zz + stats::rnorm(n, sd = .4))
  items2 <- lapply(names(big), function(i) sframe_item(i, paste("Item", i), type = "likert", choice_set = "ag5"))
  cons2 <- list(sframe_construct("form", "Formed", items = c("f1", "f2", "f3"), mode = "formative"),
                sframe_construct("out", "Outcome", items = c("y1", "y2", "y3")))
  m2 <- sframe_model_spec("m_pls", type = "pls_sem", constructs = cons2, paths = list(sframe_path("form", "out")))
  ins2 <- sframe_instrument("PLS fine", components = c(list(cs), items2), models = list(m2))
  r2 <- suppressWarnings(sframe_fit_pls(big, ins2, "m_pls", bootstrap = 0))
  expect_length(r2$diagnostics$risks, 0)
})
