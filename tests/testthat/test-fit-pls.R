# tests/testthat/test-fit-pls.R

# Family 5: PLS-SEM through sframe_fit_pls() reports what a hand-built
# seminr model reports on the same data, construct by construct by
# measurement mode, with no global fit and no reflective measures for a
# formative construct.

skip_if_not_installed("seminr")

cr_setup <- function() {
  d <- seminr::corp_rep_data
  ids <- c(paste0("comp_", 1:3), paste0("like_", 1:3), "cusa", paste0("cusl_", 1:3), paste0("qual_", 1:8))
  d <- d[, ids]
  d[d == -99] <- NA
  inst <- sframe_instrument("Corporate reputation",
                            components = lapply(ids, function(i) sframe_item(i, i, type = "numeric")))
  m <- sframe_model_spec("cr", type = "pls_sem", constructs = list(
    sframe_construct("QUAL", items = paste0("qual_", 1:8), mode = "formative"),
    sframe_construct("COMP", items = paste0("comp_", 1:3)),
    sframe_construct("LIKE", items = paste0("like_", 1:3)),
    sframe_construct("CUSA", items = "cusa", mode = "single_item"),
    sframe_construct("CUSL", items = paste0("cusl_", 1:3))),
    paths = list(sframe_path("QUAL", "COMP"), sframe_path("QUAL", "LIKE"),
                 sframe_path("COMP", "CUSA"), sframe_path("COMP", "CUSL"),
                 sframe_path("LIKE", "CUSA"), sframe_path("LIKE", "CUSL"),
                 sframe_path("CUSA", "CUSL")))
  list(data = d, instrument = inst, model = m)
}

# The same model built by hand in seminr, on seminr's own copy of the data.
cr_seminr <- function() {
  mm <- seminr::constructs(
    seminr::composite("QUAL", seminr::multi_items("qual_", 1:8), weights = seminr::mode_B),
    seminr::composite("COMP", seminr::multi_items("comp_", 1:3)),
    seminr::composite("LIKE", seminr::multi_items("like_", 1:3)),
    seminr::composite("CUSA", seminr::single_item("cusa")),
    seminr::composite("CUSL", seminr::multi_items("cusl_", 1:3)))
  sm <- seminr::relationships(
    seminr::paths(from = "QUAL", to = c("COMP", "LIKE")),
    seminr::paths(from = c("COMP", "LIKE"), to = c("CUSA", "CUSL")),
    seminr::paths(from = "CUSA", to = "CUSL"))
  invisible(utils::capture.output(p <- seminr::estimate_pls(
    seminr::corp_rep_data, mm, sm, missing = seminr::mean_replacement, missing_value = "-99")))
  p
}

test_that("loadings, weights, reliability and HTMT match hand-built seminr", {
  s <- cr_setup()
  r <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE)
  expect_identical(r$status, "ok")
  p <- cr_seminr()
  sm <- summary(p)
  ld <- r$measurement$loadings
  for (i in seq_len(nrow(ld))) {
    expect_equal(ld$loading[i], p$outer_loadings[ld$indicator[i], ld$construct[i]], info = ld$indicator[i])
    expect_equal(ld$weight[i], p$outer_weights[ld$indicator[i], ld$construct[i]], info = ld$indicator[i])
  }
  rel <- r$measurement$reliability
  for (id in c("COMP", "LIKE", "CUSL")) {
    expect_equal(unlist(rel[rel$construct == id, c("alpha", "rho_a", "rho_c", "ave")]),
                 unlist(unclass(sm$reliability)[id, c("alpha", "rhoA", "rhoC", "AVE")]), ignore_attr = TRUE)
  }
  h <- unclass(sm$validity$htmt)
  expect_equal(r$measurement$htmt["COMP", "LIKE"], h["LIKE", "COMP"])
  expect_equal(r$measurement$htmt["LIKE", "COMP"], h["LIKE", "COMP"])
  expect_equal(r$measurement$indicator_vif$vif, as.numeric(sm$validity$vif_items$QUAL))
})

test_that("a formative or single-item construct gets no reflective measures", {
  s <- cr_setup()
  r <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE)
  rel <- r$measurement$reliability
  expect_true(all(is.na(unlist(rel[rel$construct %in% c("QUAL", "CUSA"), c("alpha", "rho_a", "rho_c", "ave")]))))
  expect_false(any(c("QUAL", "CUSA") %in% rownames(r$measurement$htmt)))
  ck <- r$checks
  expect_false(any(grepl("^(QUAL|CUSA)", ck$target[ck$check %in% c("AVE", "rho_C", "Outer loading")])))
  expect_true(all(grepl("^QUAL: ", ck$target[ck$check == "VIF" & !grepl("->", ck$target)])))
  ld <- r$measurement$loadings
  expect_true(all(is.na(ld$indicator_reliability[ld$construct == "QUAL"])))
  expect_equal(ld$indicator_reliability[ld$construct == "COMP"], ld$loading[ld$construct == "COMP"]^2)
  # No global fit index is reported for PLS-SEM.
  expect_false(any(c("CFI", "RMSEA", "SRMR", "Chi-square") %in% ck$check))
  expect_match(r$diagnostics$notes, "no global test of model fit", all = FALSE)
})

test_that("paths, R squared, f squared and inner VIF match hand-built seminr", {
  s <- cr_setup()
  r <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE)
  p <- cr_seminr()
  sm <- summary(p)
  pt <- r$structural$paths
  for (i in seq_len(nrow(pt))) {
    expect_equal(pt$estimate[i], p$path_coef[pt$from[i], pt$to[i]])
    expect_equal(pt$f_squared[i], unclass(sm$fSquare)[pt$from[i], pt$to[i]])
  }
  r2 <- r$structural$r_squared
  expect_equal(r2$r_squared, as.numeric(p$rSquared["Rsq", r2$construct]))
  expect_equal(r2$adj_r_squared, as.numeric(p$rSquared["AdjRsq", r2$construct]))
  iv <- r$structural$inner_vif
  expect_equal(iv$vif[iv$to == "CUSL"], as.numeric(sm$vif_antecedents$CUSL[iv$from[iv$to == "CUSL"]]))
})

test_that("bootstrap intervals match seminr and are the same on a rerun", {
  s <- cr_setup()
  a <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 100, predict = FALSE, seed = 5)
  b <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 100, predict = FALSE, seed = 5)
  expect_identical(a$structural$paths, b$structural$paths)
  expect_identical(a$measurement$loadings, b$measurement$loadings)
  invisible(utils::capture.output(bt <- seminr::bootstrap_model(cr_seminr(), nboot = 100, cores = 1, seed = 5)))
  sb <- summary(bt)
  tab <- sb$bootstrapped_paths
  pt <- a$structural$paths
  key <- paste0(pt$from, "  ->  ", pt$to)
  expect_equal(pt$ci_lower, unname(tab[key, "2.5% CI"]))
  expect_equal(pt$ci_upper, unname(tab[key, "97.5% CI"]))
  expect_equal(pt$p, unname(tab[key, "Bootstrap P Val"]))
  ld <- a$measurement$loadings
  w <- sb$bootstrapped_weights
  expect_equal(ld$weight_ci_lower[ld$indicator == "qual_1"], unname(w["qual_1  ->  QUAL", "2.5% CI"]))
  expect_identical(nrow(a$measurement$htmt_intervals), 3L)
  expect_identical(a$structural$bootstrap$bootstrap, 100L)
  c2 <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 100, predict = FALSE, seed = 5005)
  expect_false(identical(c2$structural$paths$ci_lower, pt$ci_lower))
})

test_that("PLSpredict compares each endogenous indicator with the linear benchmark", {
  s <- cr_setup()
  a <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, seed = 3)
  b <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, seed = 3)
  pr <- a$structural$prediction
  expect_identical(pr, b$structural$prediction)
  expect_setequal(pr$construct, c("COMP", "LIKE", "CUSA", "CUSL"))
  expect_false(any(grepl("^qual_", pr$indicator)))
  set.seed(3)
  invisible(utils::capture.output(ref <- summary(seminr::predict_pls(
    cr_seminr(), technique = seminr::predict_DA, noFolds = 10L, reps = 1))))
  expect_equal(pr$pls_rmse, as.numeric(ref$PLS_out_of_sample["RMSE", pr$indicator]))
  expect_equal(pr$lm_mae, as.numeric(ref$LM_out_of_sample["MAE", pr$indicator]))
  expect_identical(pr$pls_lower_rmse, pr$pls_rmse < pr$lm_rmse)
})

test_that("listwise deletion drops incomplete rows and is recorded", {
  s <- cr_setup()
  r <- sframe_fit_pls(s$data, s$instrument, s$model, missing = "listwise", bootstrap = 0, predict = FALSE)
  expect_identical(r$data$n_used, sum(stats::complete.cases(s$data)))
  expect_identical(r$estimation$missing, "listwise")
  m <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE)
  expect_identical(m$data$n_used, nrow(s$data))
  expect_match(m$diagnostics$notes, "fills each missing answer", all = FALSE)
})

test_that("declared thresholds decide the checks", {
  s <- cr_setup()
  r <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE,
                      thresholds = list(htmt = 0.5, loading = 0.9))
  ck <- r$checks
  expect_identical(ck$status[ck$check == "HTMT" & ck$target == "COMP, LIKE"], "missed")
  expect_true(any(ck$status[ck$check == "Outer loading"] == "missed"))
})

test_that("a run that does not converge, and other model types, are refused plainly", {
  s <- cr_setup()
  local_mocked_bindings(
    estimate_pls = function(...) structure(list(iterations = 300L), class = "seminr_model"),
    .package = "seminr")
  r <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE)
  expect_identical(r$status, "not_converged")
  expect_match(r$diagnostics$error, "did not converge")
  expect_false(any(grepl("beta", capture.output(print(r)))))
})

test_that("CB-SEM models and bad arguments are refused", {
  s <- cr_setup()
  cb <- s$model
  cb$type <- "cb_sem"
  expect_error(sframe_fit_pls(s$data, s$instrument, cb), "sframe_fit_sem", class = "sframe_validation_error")
  expect_error(sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = -2),
               "bootstrap must be 0", class = "sframe_validation_error")
  expect_error(sframe_fit_pls(s$data, s$instrument, s$model, seed = NA),
               "seed must be", class = "sframe_validation_error")
})

test_that("the fit and the generated seminr syntax name the same composites", {
  s <- cr_setup()
  refl <- s$model
  refl$measurement$constructs <- Filter(function(con) con$id != "QUAL", refl$measurement$constructs)
  refl$structural$paths <- Filter(function(p) p$from != "QUAL", refl$structural$paths)
  syn <- sframe_syntax_pls(refl)
  md <- sframe_model_data(s$instrument, s$data, refl)
  mm <- sframe_seminr_measurement(md, refl)
  for (con in refl$measurement$constructs) {
    expect_match(syn, sprintf('composite("%s"', con$id), fixed = TRUE)
  }
  expect_identical(unname(vapply(mm, function(x) x[1], "")), vapply(refl$measurement$constructs, function(con) con$id, ""))
  expect_true(all(vapply(mm, function(x) inherits(x, "composite"), logical(1))))
})

test_that("the result is plain data, with the seminr fit kept aside", {
  s <- cr_setup()
  r <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE)
  expect_s3_class(sframe_runtime(r, "fit"), "seminr_model")
  json <- jsonlite::toJSON(unclass(r), auto_unbox = TRUE, null = "null", digits = NA)
  expect_true(grepl("\"loadings\"", json))
  expect_false(grepl("construct_scores", json))
})

test_that("a composite construct is reported like a reflective one, as the syntax groups them", {
  s <- cr_setup()
  m <- s$model
  m$measurement$constructs[[2]]$mode <- "composite"
  r <- sframe_fit_pls(s$data, s$instrument, m, bootstrap = 0, predict = FALSE)
  a <- sframe_fit_pls(s$data, s$instrument, s$model, bootstrap = 0, predict = FALSE)
  rel <- r$measurement$reliability
  expect_identical(rel$mode[rel$construct == "COMP"], "composite")
  expect_equal(rel$ave[rel$construct == "COMP"], a$measurement$reliability$ave[rel$construct == "COMP"])
  expect_true("COMP" %in% rownames(r$measurement$htmt))
})
