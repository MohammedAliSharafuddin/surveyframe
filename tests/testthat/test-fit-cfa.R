# tests/testthat/test-fit-cfa.R

# Family 3: a CFA fitted through sframe_fit_cfa() reports what lavaan
# reports on the same data, holds the fit cited for a published example (not
# read from the article, see below), and never
# prints a solution that cannot be read as normal.

skip_if_not_installed("lavaan")

hs_instrument <- function() {
  ids <- paste0("x", 1:9)
  sframe_instrument("Holzinger and Swineford",
                    components = lapply(ids, function(i) sframe_item(i, i, type = "numeric")))
}
hs_model <- function() {
  sframe_model_spec("hs", type = "cfa", constructs = list(
    sframe_construct("visual", items = c("x1", "x2", "x3")),
    sframe_construct("textual", items = c("x4", "x5", "x6")),
    sframe_construct("speed", items = c("x7", "x8", "x9"))))
}
hs_syntax <- "visual =~ x1 + x2 + x3\ntextual =~ x4 + x5 + x6\nspeed =~ x7 + x8 + x9"
hs_data <- function() lavaan::HolzingerSwineford1939[, paste0("x", 1:9)]

# SYNTHETIC Likert answers: 3 constructs of 4 items on a 5-point scale.
likert_study <- function(n = 400, seed = 11, r = 0.4, flip = NULL) {
  set.seed(seed)
  phi <- matrix(r, 3, 3)
  diag(phi) <- 1
  f <- matrix(stats::rnorm(n * 3), n) %*% chol(phi)
  ids <- c(paste0("a", 1:4), paste0("b", 1:4), paste0("c", 1:4))
  lam <- c(.8, .7, .75, .65)
  x <- do.call(cbind, lapply(1:3, function(k) sapply(lam, function(l)
    l * f[, k] + sqrt(1 - l^2) * stats::rnorm(n))))
  resp <- as.data.frame(apply(x, 2, function(v) as.integer(cut(v, c(-Inf, -1.2, -0.4, 0.4, 1.2, Inf)))))
  names(resp) <- ids
  for (id in flip) resp[[id]] <- 6L - resp[[id]]
  cs <- sframe_choice_set("ag5", 1:5, c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree"))
  items <- lapply(ids, function(i) sframe_item(i, i, type = "likert", choice_set = "ag5",
                                               reverse = i %in% flip))
  inst <- sframe_instrument("Synthetic Likert", components = c(list(cs), items))
  m <- sframe_model_spec("abc", type = "cfa", constructs = list(
    sframe_construct("A", items = paste0("a", 1:4)),
    sframe_construct("B", items = paste0("b", 1:4)),
    sframe_construct("C", items = paste0("c", 1:4))))
  list(responses = resp, instrument = inst, model = m)
}

test_that("the Holzinger and Swineford CFA gives the fit cited for Rosseel (2012), not read from the article", {
  # Rosseel (2012, Journal of Statistical Software 48(2)), the 3-factor
  # model with ML: chi-square 85.306 on 24 df, CFI .931, TLI .896,
  # RMSEA .092 [.071, .114], SRMR .065.
  # Source: Rosseel, Y. (2012). lavaan: An R package for structural equation
  # modeling. Journal of Statistical Software, 48(2), 1-36,
  # doi:10.18637/jss.v048.i02 (as lavaan's CITATION file gives it), the CFA example of its section on the
  # Holzinger and Swineford data. Not checked against the
  # article: the build machine cannot reach jstatsoft.org or the lavaan
  # tutorial, so these values were not read from the source, and the
  # published comparison is not tested. They hold the fit at the values
  # cited for this example until someone reads them off the article. Tolerance: each value
  # identical once rounded to the 3 decimals printed in the source.
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")
  expect_identical(r$status, "ok")
  g <- r$measurement$fit
  expect_identical(round(g$chisq, 3), 85.306)
  expect_identical(g$df, 24L)
  expect_equal(round(c(g$cfi, g$tli, g$rmsea, g$rmsea_lower, g$rmsea_upper, g$srmr), 3),
               c(.931, .896, .092, .071, .114, .065))
  expect_identical(r$data$n_used, 301L)
})

test_that("fit, loadings and latent correlations match a direct lavaan call", {
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")
  ref <- lavaan::cfa(hs_syntax, data = hs_data())
  fm <- lavaan::fitMeasures(ref)
  g <- r$measurement$fit
  expect_equal(c(g$chisq, g$p, g$cfi, g$tli, g$rmsea, g$srmr, g$aic, g$bic),
               unname(fm[c("chisq", "pvalue", "cfi", "tli", "rmsea", "srmr", "aic", "bic")]))
  ss <- lavaan::standardizedSolution(ref)
  ss <- ss[ss$op == "=~", ]
  ld <- r$measurement$loadings
  expect_identical(ld$indicator, ss$rhs)
  expect_equal(ld$loading, ss$est.std)
  expect_equal(ld$se, ss$se)
  expect_equal(ld$ci_lower, ss$ci.lower)
  expect_equal(ld$p, ss$pvalue)
  pe <- lavaan::parameterEstimates(ref)
  expect_equal(ld$estimate, pe$est[pe$op == "=~"])
  expect_equal(r$measurement$latent_correlations, lavaan::lavInspect(ref, "cor.lv"),
               ignore_attr = TRUE)
})

test_that("reliability, AVE, Fornell-Larcker and HTMT follow their formulas", {
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")
  ld <- r$measurement$loadings
  x <- hs_data()
  for (con in c("visual", "textual", "speed")) {
    l <- ld$loading[ld$construct == con]
    rel <- r$measurement$reliability[r$measurement$reliability$construct == con, ]
    expect_equal(rel$composite_reliability, sum(l)^2 / (sum(l)^2 + sum(1 - l^2)))
    expect_equal(rel$ave, mean(l^2))
    cols <- ld$indicator[ld$construct == con]
    v <- stats::cov(x[, cols])
    expect_equal(rel$alpha, 3 / 2 * (1 - sum(diag(v)) / sum(v)))
  }
  fl <- r$measurement$fornell_larcker
  expect_equal(unname(diag(fl)), sqrt(r$measurement$reliability$ave))
  # HTMT by hand for visual and textual: mean heterotrait correlation over
  # the geometric mean of the 2 mean monotrait correlations.
  cr <- abs(stats::cor(x))
  mono <- function(ix) mean(cr[ix, ix][lower.tri(cr[ix, ix])])
  h <- mean(cr[1:3, 4:6]) / sqrt(mono(1:3) * mono(4:6))
  expect_equal(r$measurement$htmt["visual", "textual"], h)
})

test_that("each check reads against the declared threshold", {
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")
  ck <- r$checks
  expect_identical(ck$status[ck$check == "CFI"], "missed")
  expect_identical(ck$status[ck$check == "SRMR"], "met")
  expect_identical(ck$status[ck$check == "Standardised loading" & ck$target == "visual: x2"], "missed")
  expect_identical(sum(ck$check == "HTMT"), 3L)
  r2 <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML",
                       thresholds = list(cfi = 0.90, loading = 0.40))
  ck2 <- r2$checks
  expect_identical(ck2$status[ck2$check == "CFI"], "met")
  expect_identical(ck2$threshold[ck2$check == "CFI"], 0.90)
  expect_true(all(ck2$status[ck2$check == "Standardised loading"] == "met"))
})

test_that("MLR is the default and reports robust indices", {
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model())
  expect_identical(r$estimation$estimator, "MLR")
  expect_match(r$estimation$estimator_reason, "MLR")
  expect_identical(r$estimation$fit_version, "robust")
  ref <- lavaan::cfa(hs_syntax, data = hs_data(), estimator = "MLR")
  fm <- lavaan::fitMeasures(ref)
  g <- r$measurement$fit
  expect_equal(c(g$chisq, g$cfi, g$tli, g$rmsea, g$rmsea_lower),
               unname(fm[c("chisq.scaled", "cfi.robust", "tli.robust", "rmsea.robust",
                           "rmsea.ci.lower.robust")]))
  expect_match(r$apa, "^Scaled \u03c7\u00b2\\(24\\)")
})

test_that("ordered indicators use WLSMV, and conflicting options are refused", {
  s <- likert_study()
  r <- sframe_fit_cfa(s$responses, s$instrument, s$model, ordered = TRUE)
  expect_identical(r$status, "ok")
  expect_identical(r$estimation$estimator, "WLSMV")
  ref <- lavaan::cfa(paste(c("A =~ a1 + a2 + a3 + a4", "B =~ b1 + b2 + b3 + b4",
                             "C =~ c1 + c2 + c3 + c4"), collapse = "\n"),
                     data = s$responses, ordered = names(s$responses), estimator = "WLSMV")
  expect_equal(r$measurement$fit$chisq, unname(lavaan::fitMeasures(ref, "chisq.scaled")))
  ss <- lavaan::standardizedSolution(ref)
  expect_equal(r$measurement$loadings$loading, ss$est.std[ss$op == "=~"])
  expect_error(sframe_fit_cfa(s$responses, s$instrument, s$model, ordered = TRUE, estimator = "ML"),
               "treats indicators as continuous", class = "sframe_validation_error")
  expect_error(sframe_fit_cfa(s$responses, s$instrument, s$model, missing = "fiml",
                              estimator = "WLSMV"),
               "needs a maximum likelihood estimator", class = "sframe_validation_error")
  expect_error(sframe_fit_cfa(s$responses, s$instrument, s$model, estimator = "Bayes"),
               "not one surveyframe fits", class = "sframe_validation_error")
})

test_that("a reverse-coded item is reversed before the fit and loads positively", {
  plain <- likert_study()
  flipped <- likert_study(flip = "b2")
  a <- sframe_fit_cfa(plain$responses, plain$instrument, plain$model)
  b <- sframe_fit_cfa(flipped$responses, flipped$instrument, flipped$model)
  la <- a$measurement$loadings
  lb <- b$measurement$loadings
  expect_true(lb$reversed[lb$indicator == "b2"])
  expect_gt(lb$loading[lb$indicator == "b2"], 0)
  expect_equal(lb$loading, la$loading)
  expect_match(b$diagnostics$notes, "Reversed before the fit, so they load positively: b2",
               all = FALSE)
})

test_that("FIML keeps partly answered rows and matches lavaan with missing = ml", {
  s <- likert_study()
  set.seed(3)
  s$responses$a1[sample(400, 40)] <- NA
  s$responses$c3[sample(400, 40)] <- NA
  lw <- sframe_fit_cfa(s$responses, s$instrument, s$model, estimator = "ML")
  fi <- sframe_fit_cfa(s$responses, s$instrument, s$model, estimator = "ML", missing = "fiml")
  expect_lt(lw$data$n_used, 400L)
  expect_identical(fi$data$n_used, 400L)
  ref <- lavaan::cfa(paste(c("A =~ a1 + a2 + a3 + a4", "B =~ b1 + b2 + b3 + b4",
                             "C =~ c1 + c2 + c3 + c4"), collapse = "\n"),
                     data = s$responses, missing = "ml", estimator = "ML")
  expect_equal(fi$measurement$fit$chisq, unname(lavaan::fitMeasures(ref, "chisq")))
})

test_that("a negative variance makes the result inadmissible, with no estimates printed", {
  # 3 indicators whose correlations need a loading above 1 (.85 x .85 / .60).
  R <- diag(6)
  R[1, 2] <- R[2, 1] <- R[1, 3] <- R[3, 1] <- .85
  R[2, 3] <- R[3, 2] <- .60
  R[4, 5] <- R[5, 4] <- R[4, 6] <- R[6, 4] <- R[5, 6] <- R[6, 5] <- .50
  set.seed(1)
  x <- as.data.frame(matrix(stats::rnorm(300 * 6), 300) %*% chol(R))
  ids <- paste0("v", 1:6)
  names(x) <- ids
  inst <- sframe_instrument("Heywood", components = lapply(ids, function(i) sframe_item(i, i, type = "numeric")))
  m <- sframe_model_spec("h", type = "cfa", constructs = list(
    sframe_construct("F1", items = ids[1:3]), sframe_construct("F2", items = ids[4:6])))
  ref <- suppressWarnings(lavaan::cfa("F1 =~ v1 + v2 + v3\nF2 =~ v4 + v5 + v6", data = x, estimator = "ML"))
  pe <- lavaan::parameterEstimates(ref)
  expect_lt(pe$est[pe$lhs == "v1" & pe$op == "~~" & pe$rhs == "v1"], 0)
  r <- sframe_fit_cfa(x, inst, m, estimator = "ML")
  expect_identical(r$status, "inadmissible")
  expect_match(r$diagnostics$error, "'v1' has a negative variance")
  expect_length(r$measurement, 0)
  out <- capture.output(print(r))
  expect_true(any(grepl("Not a usable result \\(inadmissible\\)", out)))
  expect_false(any(grepl("CFI", out)))
})

test_that("a model that does not converge is reported as such", {
  local_mocked_bindings(
    lavInspect = function(object, what, ...) if (identical(what, "converged")) FALSE else NULL,
    .package = "lavaan")
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")
  expect_identical(r$status, "not_converged")
  expect_match(r$diagnostics$error, "did not converge")
  expect_false(any(grepl("Chi-square", capture.output(print(r)))))
})

test_that("a single-item construct has a fixed loading and no reliability check", {
  s <- likert_study()
  m <- sframe_model_spec("abs", type = "cfa", constructs = list(
    sframe_construct("A", items = paste0("a", 1:4)),
    sframe_construct("B", items = paste0("b", 1:4)),
    sframe_construct("S", items = "c1", mode = "single_item")))
  r <- sframe_fit_cfa(s$responses, s$instrument, m)
  expect_identical(r$status, "ok")
  expect_match(r$estimation$syntax, "S =~ 1\\*c1")
  expect_match(r$estimation$syntax, "c1 ~~ 0\\*c1")
  rel <- r$measurement$reliability
  expect_true(is.na(rel$composite_reliability[rel$construct == "S"]))
  ck <- r$checks
  expect_identical(ck$status[ck$check == "AVE" & ck$target == "S"], "not applicable")
  expect_false(any(ck$target == "S: c1"))
})

test_that("a CB-SEM model has its measurement part fitted, and other models are refused", {
  s <- likert_study()
  sem <- sframe_model_spec("abc_sem", type = "cb_sem",
    constructs = sframe_model_constructs(s$model),
    paths = list(sframe_path("A", "C"), sframe_path("B", "C")))
  r <- sframe_fit_cfa(s$responses, s$instrument, sem)
  expect_identical(r$status, "ok")
  expect_true(all(grepl(" =~ ", strsplit(r$estimation$syntax, "\n")[[1]])))
  a <- sframe_fit_cfa(s$responses, s$instrument, s$model)
  expect_equal(r$measurement$fit$chisq, a$measurement$fit$chisq)
  pls <- sframe_model_spec("p", type = "pls_sem", constructs = sframe_model_constructs(s$model),
                           paths = list(sframe_path("A", "C")))
  expect_error(sframe_fit_cfa(s$responses, s$instrument, pls), "type 'pls_sem'",
               class = "sframe_validation_error")
  expect_error(sframe_fit_cfa(s$responses, s$instrument, "nope"), "no model 'nope'",
               class = "sframe_validation_error")
})

test_that("diagnostics list modification indices and large residual correlations", {
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")
  mi <- r$diagnostics$modification_indices
  expect_true(all(mi$mi >= 10))
  ref <- lavaan::modindices(lavaan::cfa(hs_syntax, data = hs_data()), sort. = TRUE)
  expect_identical(mi$parameter[1], paste(ref$lhs[1], ref$op[1], ref$rhs[1]))
  expect_equal(mi$mi[1], ref$mi[1])
  expect_true(all(abs(r$diagnostics$residual_correlations$residual) > .10))
})

test_that("the result is plain data, with the lavaan fit kept aside", {
  r <- sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")
  expect_s4_class(sframe_runtime(r, "fit"), "lavaan")
  json <- jsonlite::toJSON(unclass(r), auto_unbox = TRUE, null = "null", digits = NA)
  expect_true(grepl("\"loadings\"", json))
  expect_false(grepl("ParTable", json))
  expect_identical(sframe_fit_cfa(hs_data(), hs_instrument(), hs_model(), estimator = "ML")$measurement,
                   r$measurement)
})
