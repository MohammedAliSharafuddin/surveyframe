# tests/testthat/test-fit-sem.R

# Family 4: a CB-SEM fitted in 2 steps through sframe_fit_sem(), measurement
# invariance across groups, and the common method variance diagnostics,
# each checked against lavaan or base R on the same data.

skip_if_not_installed("lavaan")

pd_setup <- function() {
  pd <- lavaan::PoliticalDemocracy
  ids <- names(pd)
  inst <- sframe_instrument("Political democracy",
                            components = lapply(ids, function(i) sframe_item(i, i, type = "numeric")))
  m <- sframe_model_spec("pd", type = "cb_sem", constructs = list(
    sframe_construct("ind60", items = c("x1", "x2", "x3")),
    sframe_construct("dem60", items = paste0("y", 1:4)),
    sframe_construct("dem65", items = paste0("y", 5:8))),
    paths = list(sframe_path("ind60", "dem60"), sframe_path("ind60", "dem65"),
                 sframe_path("dem60", "dem65")),
    indirect = list(sframe_indirect_effect("ind60", "dem60", "dem65")))
  rc <- list(sframe_covariance("y1", "y5"), sframe_covariance("y2", "y4"),
             sframe_covariance("y2", "y6"), sframe_covariance("y3", "y7"),
             sframe_covariance("y4", "y8"), sframe_covariance("y6", "y8"))
  list(data = pd, instrument = inst, model = m, rc = rc)
}
pd_syntax <- "
ind60 =~ x1 + x2 + x3
dem60 =~ y1 + y2 + y3 + y4
dem65 =~ y5 + y6 + y7 + y8
dem60 ~ a*ind60
dem65 ~ c*ind60 + b*dem60
y1 ~~ y5
y2 ~~ y4 + y6
y3 ~~ y7
y4 ~~ y8
y6 ~~ y8
ab := a*b"

test_that("the political democracy model gives the fit and paths cited for Rosseel (2012), not read from the article", {
  # Rosseel (2012, Journal of Statistical Software 48(2)), Bollen's model
  # with ML: chi-square 38.125 on 35 df, p = .329, and the regressions
  # dem60 on ind60 1.483, dem65 on ind60 0.572 and on dem60 0.837.
  # Source: Rosseel, Y. (2012). lavaan: An R package for structural equation
  # modeling. Journal of Statistical Software, 48(2), 1-36,
  # doi:10.18637/jss.v048.i02 (as lavaan's CITATION file gives it), the SEM example of its section on the
  # political democracy data (Bollen, 1989). Not checked against the
  # article: the build machine cannot reach jstatsoft.org or the lavaan
  # tutorial, so these values were not read from the source, and the
  # published comparison is not tested. They hold the fit at the values
  # cited for this example until someone reads them off the article. Tolerance: each
  # value identical once rounded to the 3 decimals printed in the source.
  s <- pd_setup()
  r <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                      residual_covariances = s$rc, bootstrap = 0)
  expect_identical(r$status, "ok")
  g <- r$structural$fit
  expect_identical(round(g$chisq, 3), 38.125)
  expect_identical(g$df, 35L)
  expect_identical(round(g$p, 3), .329)
  p <- r$structural$paths
  est <- stats::setNames(round(p$estimate, 3), paste(p$from, p$to))
  expect_identical(unname(est[c("ind60 dem60", "ind60 dem65", "dem60 dem65")]), c(1.483, 0.572, 0.837))
})

test_that("paths, R squared and fit match a direct lavaan call", {
  s <- pd_setup()
  r <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                      residual_covariances = s$rc, bootstrap = 0)
  ref <- lavaan::sem(pd_syntax, data = s$data)
  pe <- lavaan::parameterEstimates(ref)
  pe <- pe[pe$op == "~", ]
  ss <- lavaan::standardizedSolution(ref)
  ss <- ss[ss$op == "~", ]
  p <- r$structural$paths
  expect_identical(paste(p$to, p$from), paste(pe$lhs, pe$rhs))
  expect_equal(p$estimate, pe$est)
  expect_equal(p$se, pe$se)
  expect_equal(p$p, pe$pvalue)
  expect_equal(p$std_estimate, ss$est.std)
  r2 <- lavaan::lavInspect(ref, "r2")
  expect_equal(r$structural$r_squared$r_squared, unname(r2[c("dem60", "dem65")]))
  fm <- lavaan::fitMeasures(ref)
  expect_equal(c(r$structural$fit$cfi, r$structural$fit$rmsea, r$structural$fit$srmr),
               unname(fm[c("cfi", "rmsea", "srmr")]))
})

test_that("the measurement step comes first and the structural statement follows it", {
  s <- pd_setup()
  r <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                      residual_covariances = s$rc, bootstrap = 0)
  meas <- lavaan::cfa("ind60 =~ x1 + x2 + x3\ndem60 =~ y1 + y2 + y3 + y4\ndem65 =~ y5 + y6 + y7 + y8\ny1 ~~ y5\ny2 ~~ y4 + y6\ny3 ~~ y7\ny4 ~~ y8\ny6 ~~ y8",
                      data = s$data)
  expect_equal(r$measurement$fit$chisq, unname(lavaan::fitMeasures(meas, "chisq")))
  expect_identical(unique(r$checks$step), c("measurement", "structural"))
  # HTMT between dem60 and dem65 is .98, so the measurement checks are not all met.
  expect_false(r$structural$measurement_checks_met)
  expect_match(r$structural$statement, "1 of \\d+ measurement checks was missed \\(HTMT\\)")
  expect_identical(r$apa[2], r$structural$statement)
  expect_match(r$apa[1], "^Measurement model: ")
  r2 <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                       residual_covariances = s$rc, bootstrap = 0,
                       thresholds = list(htmt = 1))
  expect_true(r2$structural$measurement_checks_met)
  expect_match(r2$structural$statement, "^Every measurement check was met")
})

test_that("indirect effects get percentile bootstrap intervals, the same on a rerun", {
  s <- pd_setup()
  a <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                      residual_covariances = s$rc, bootstrap = 200, seed = 7)
  b <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                      residual_covariances = s$rc, bootstrap = 200, seed = 7)
  expect_identical(a$structural$indirect, b$structural$indirect)
  set.seed(7)
  ref <- suppressWarnings(lavaan::sem(pd_syntax, data = s$data, se = "bootstrap", bootstrap = 200))
  pe <- lavaan::parameterEstimates(ref, boot.ci.type = "perc")
  pe <- pe[pe$op == ":=", ]
  ind <- a$structural$indirect
  expect_equal(ind$estimate, pe$est)
  expect_equal(c(ind$ci_lower, ind$ci_upper), c(pe$ci.lower, pe$ci.upper))
  expect_identical(a$structural$bootstrap$bootstrap, 200L)
  expect_identical(a$structural$bootstrap$seed, 7L)
  bt <- lavaan::lavInspect(ref, "boot")
  expect_identical(a$structural$bootstrap$nonadmissible, length(attr(bt, "nonadmissible")))
  c2 <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                       residual_covariances = s$rc, bootstrap = 200, seed = 8)
  expect_false(identical(c2$structural$indirect$ci_lower, ind$ci_lower))
})

test_that("an indirect effect along an undeclared path, and bad models, are refused", {
  s <- pd_setup()
  m <- s$model
  m$structural$indirect <- list(sframe_indirect_effect("dem60", "ind60", "dem65"))
  expect_error(sframe_fit_sem(s$data, s$instrument, m, bootstrap = 0),
               "does not declare as a path", class = "sframe_validation_error")
  cfa <- m
  cfa$type <- "cfa"
  expect_error(sframe_fit_sem(s$data, s$instrument, cfa), "sframe_fit_cfa", class = "sframe_validation_error")
  nopath <- s$model
  nopath$structural$paths <- list()
  nopath$structural$indirect <- list()
  expect_error(sframe_fit_sem(s$data, s$instrument, nopath), "no structural path",
               class = "sframe_validation_error")
  expect_error(sframe_fit_sem(s$data, s$instrument, s$model, residual_covariances =
                                list(sframe_covariance("y1", "q9"))),
               "'q9', which is not an indicator", class = "sframe_validation_error")
  expect_error(sframe_fit_sem(s$data, s$instrument, s$model, bootstrap = -1),
               "bootstrap must be 0", class = "sframe_validation_error")
})

test_that("a structural model that cannot be read stops with the reason", {
  s <- pd_setup()
  calls <- 0
  real <- lavaan::lavInspect
  local_mocked_bindings(
    lavInspect = function(object, what, ...) {
      if (identical(what, "converged")) {
        calls <<- calls + 1
        return(calls < 2)
      }
      real(object, what, ...)
    },
    .package = "lavaan")
  r <- sframe_fit_sem(s$data, s$instrument, s$model, estimator = "ML",
                      residual_covariances = s$rc, bootstrap = 0)
  expect_identical(r$status, "not_converged")
  expect_match(r$diagnostics$error, "^Structural model: lavaan did not converge")
  expect_true(nrow(r$measurement$loadings) > 0)
  expect_false(any(grepl("dem60 to dem65", capture.output(print(r)))))
})

hs_group_setup <- function() {
  hs <- lavaan::HolzingerSwineford1939
  ids <- paste0("x", 1:9)
  inst <- sframe_instrument("Holzinger and Swineford", components = c(
    lapply(ids, function(i) sframe_item(i, i, type = "numeric")),
    list(sframe_item("school", "School", type = "text"))))
  m <- sframe_model_spec("hs", type = "cfa", constructs = list(
    sframe_construct("visual", items = c("x1", "x2", "x3")),
    sframe_construct("textual", items = c("x4", "x5", "x6")),
    sframe_construct("speed", items = c("x7", "x8", "x9"))))
  d <- hs[, c(ids, "school")]
  d$school <- as.character(d$school)
  list(data = d, instrument = inst, model = m)
}
hs_syntax <- "visual =~ x1 + x2 + x3\ntextual =~ x4 + x5 + x6\nspeed =~ x7 + x8 + x9"

test_that("invariance levels and comparisons match lavaan's grouped fits", {
  s <- hs_group_setup()
  r <- sframe_invariance(s$data, s$instrument, s$model, group = "school", estimator = "ML")
  expect_identical(r$status, "ok")
  f1 <- lavaan::cfa(hs_syntax, data = s$data, group = "school")
  f2 <- lavaan::cfa(hs_syntax, data = s$data, group = "school", group.equal = "loadings")
  f3 <- lavaan::cfa(hs_syntax, data = s$data, group = "school", group.equal = c("loadings", "intercepts"))
  lv <- r$measurement$levels
  expect_identical(lv$level, c("configural", "metric", "scalar"))
  expect_equal(lv$chisq, unname(sapply(list(f1, f2, f3), lavaan::fitMeasures, "chisq")))
  expect_identical(lv$df, as.integer(sapply(list(f1, f2, f3), lavaan::fitMeasures, "df")))
  lrt <- lavaan::lavTestLRT(f1, f2)
  cp <- r$measurement$comparisons
  expect_equal(cp$delta_chisq[1], lrt[2, "Chisq diff"])
  expect_equal(cp$p[1], lrt[2, "Pr(>Chisq)"])
  expect_equal(cp$delta_cfi, lv$cfi[1:2] - lv$cfi[2:3])
  # Metric holds (CFI drops less than .01) and scalar does not.
  expect_identical(cp$holds, c(TRUE, FALSE))
  expect_identical(r$measurement$highest, "metric")
  expect_identical(r$checks$status, c("met", "missed"))
  expect_match(r$apa, "reached metric invariance")
  expect_identical(r$measurement$groups$n, as.integer(table(s$data$school)))
})

test_that("invariance stops at the first level that does not hold and notes small groups", {
  s <- hs_group_setup()
  r <- sframe_invariance(s$data, s$instrument, s$model, group = "school", estimator = "ML",
                         thresholds = list(delta_cfi = 0.001))
  expect_identical(nrow(r$measurement$levels), 2L)
  expect_identical(r$measurement$highest, "configural")
  small <- s$data[c(1:60, 200:301), ]
  r2 <- sframe_invariance(small, s$instrument, s$model, group = "school", estimator = "ML")
  expect_match(r2$diagnostics$notes, "fewer than 100 usable rows", all = FALSE)
  one <- s$data[s$data$school == "Pasteur", ]
  expect_error(sframe_invariance(one, s$instrument, s$model, group = "school"),
               "at least 2", class = "sframe_validation_error")
  expect_error(sframe_invariance(s$data, s$instrument, s$model, group = "nope"),
               "no column 'nope'", class = "sframe_validation_error")
})

test_that("common method variance diagnostics follow their definitions", {
  s <- hs_group_setup()
  r <- sframe_cmv_diagnostics(s$data, s$instrument, s$model)
  x <- s$data[, paste0("x", 1:9)]
  pc <- stats::prcomp(x, scale. = TRUE)
  expect_equal(r$measurement$first_factor, pc$sdev[1]^2 / sum(pc$sdev^2))
  sc <- data.frame(visual = rowMeans(x[, 1:3]), textual = rowMeans(x[, 4:6]),
                   speed = rowMeans(x[, 7:9]))
  vif_v <- 1 / (1 - summary(stats::lm(visual ~ textual + speed, data = sc))$r.squared)
  expect_equal(r$measurement$vif$vif[r$measurement$vif$construct == "visual"], vif_v)
  expect_identical(r$checks$status[r$checks$check == "First factor share"], "met")
  r2 <- sframe_cmv_diagnostics(s$data, s$instrument, s$model,
                               thresholds = list(first_factor = 0.2, vif = 1.1))
  expect_identical(r2$checks$status[r2$checks$check == "First factor share"], "missed")
  expect_true(all(r2$checks$status[r2$checks$check == "Full collinearity VIF"] == "missed"))
})
