# R/model_fit_pls.R

# Family 5 of the model reporting contract: PLS-SEM, composite based, with
# seminr. Its own tables, set by each construct's measurement mode, and no
# global goodness of fit. Data come through sframe_model_data().

sframe_require_seminr <- function(reason) {
  rlang::check_installed("seminr", reason = reason)
}

# seminr's measurement model from the resolved indicators. Every construct is
# a composite, as in standard PLS-SEM and in sframe_syntax_pls(): reflective
# and composite constructs take correlation weights (mode A), formative ones
# regression weights (mode B), and a single item stands for itself.
sframe_seminr_measurement <- function(md, model) {
  cons <- sframe_model_constructs(model)
  lv <- sframe_model_lv(md)
  specs <- lapply(cons, function(con) {
    if (sframe_model_is_hoc(con)) {
      # The 2-stage approach: the lower-order scores of the first stage are
      # the indicators of the higher-order construct in the second.
      return(seminr::higher_composite(lv[[con$id]], dimensions = unname(lv[con$constructs]),
        method = seminr::two_stage,
        weights = if (identical(con$mode, "formative")) seminr::mode_B else seminr::mode_A))
    }
    ind <- md$indicators[[con$id]]
    mode <- con$mode %||% "reflective"
    if (identical(mode, "single_item")) {
      seminr::composite(lv[[con$id]], seminr::single_item(ind[1]))
    } else if (identical(mode, "formative")) {
      seminr::composite(lv[[con$id]], ind, weights = seminr::mode_B)
    } else {
      seminr::composite(lv[[con$id]], ind, weights = seminr::mode_A)
    }
  })
  do.call(seminr::constructs, specs)
}

sframe_seminr_structural <- function(model, lv) {
  paths <- sframe_model_paths(model)
  specs <- lapply(paths, function(p) seminr::paths(from = lv[[p$from]], to = lv[[p$to]]))
  do.call(seminr::relationships, specs)
}

# A seminr bootstrap table as a data frame keyed by from and to.
sframe_seminr_boot_table <- function(tab, back = NULL, sep = "  ->  ") {
  if (is.null(tab) || !nrow(tab)) return(NULL)
  parts <- strsplit(rownames(tab), sep, fixed = TRUE)
  from <- vapply(parts, `[`, "", 1)
  to <- vapply(parts, `[`, "", 2)
  if (!is.null(back)) {
    from <- ifelse(from %in% names(back), back[from], from)
    to <- ifelse(to %in% names(back), back[to], to)
  }
  out <- data.frame(from = unname(from), to = unname(to),
                    estimate = tab[, "Original Est."], boot_mean = tab[, "Bootstrap Mean"],
                    boot_sd = tab[, "Bootstrap SD"], t = tab[, "T Stat."],
                    ci_lower = tab[, grep("CI$", colnames(tab))[1]],
                    ci_upper = tab[, grep("CI$", colnames(tab))[2]],
                    p = if ("Bootstrap P Val" %in% colnames(tab)) tab[, "Bootstrap P Val"] else NA_real_,
                    stringsAsFactors = FALSE)
  rownames(out) <- NULL
  out
}

#' Fit a PLS structural equation model
#'
#' Fits a PLS-SEM model with seminr and reports the PLS-SEM contract, which
#' differs from a covariance-based one, set construct by construct by the
#' measurement mode.
#'
#' * **Reflective and composite constructs:** outer loadings with bootstrap intervals,
#'   indicator reliability (the squared loading), internal consistency as
#'   alpha, rho_A and rho_C, AVE, and HTMT with bootstrap intervals.
#' * **Formative constructs:** indicator VIF and outer weights with bootstrap
#'   intervals and p values, with the outer loading beside each weight for an
#'   indicator whose weight falls short. AVE, rho and HTMT are reflective
#'   measures, so a formative construct gets none.
#' * **Structural model:** inner VIF, path coefficients with bootstrap
#'   intervals and p values, R squared and adjusted R squared, f squared, and
#'   out-of-sample prediction through PLSpredict (RMSE and MAE per indicator
#'   of each endogenous construct, beside a linear model benchmark).
#'
#' PLS-SEM lacks a global test of model fit, so the result reports the
#' measurement and structural checks alone.
#'
#' Every construct is estimated as a composite, as in standard PLS-SEM and in
#' [sframe_syntax_pls()]: a reflective or composite construct with
#' correlation weights (mode A), a formative construct with regression
#' weights (mode B). The bootstrap and the prediction folds use `seed`, so a
#' rerun gives the same intervals and errors. seminr draws bootstrap resample
#' `i` with seed `seed + i`, so 2 seeds closer together than `bootstrap`
#' share most of their resamples. Missing answers are replaced
#' by the indicator mean, seminr's own default, unless `missing = "listwise"`.
#'
#' @param data A response data frame.
#' @param instrument An `sframe` object.
#' @param model An [sframe_model_spec()] of type `"pls_sem"`, or its id in
#'   `instrument`.
#' @param missing `"mean_replacement"` or `"listwise"`.
#' @param inner_weights `"path_weighting"` or `"path_factorial"`.
#' @param bootstrap Number of bootstrap resamples. `0` skips the bootstrap,
#'   and the paths then have point estimates only.
#' @param predict Logical. Whether to run PLSpredict.
#' @param folds Number of folds for PLSpredict.
#' @param seed Seed for the bootstrap and the prediction folds.
#' @param thresholds Optional named list of declared thresholds: `loading`
#'   (.708), `rho_c` (.70), `ave` (.50), `htmt` (.85) and `vif` (5).
#' @param level Confidence level for the bootstrap intervals.
#'
#' @return An `sframe_pls_sem_result`, the shared model result.
#'   `measurement` holds `modes`, `loadings`, `reliability`, `htmt`,
#'   `htmt_intervals`, `weights` and `indicator_vif`. `structural` holds
#'   `paths`, `r_squared`, `f_squared`, `inner_vif` and, when asked,
#'   `prediction`.
#' @export
#' @family Models and syntax functions
#' @examplesIf requireNamespace("seminr", quietly = TRUE)
#' \donttest{
#' demo <- sframe_demo("sem_pls")
#' m <- sframe_model_spec(
#'   "pls1", type = "pls_sem",
#'   constructs = list(
#'     sframe_construct("cq", items = c("cq_1", "cq_2", "cq_3")),
#'     sframe_construct("sa", items = c("sa_1", "sa_2", "sa_3"))
#'   ),
#'   paths = list(sframe_path("cq", "sa"))
#' )
#' pls <- sframe_fit_pls(demo$responses, demo$instrument, m, bootstrap = 200)
#' pls$structural$paths
#' }
sframe_fit_pls <- function(data, instrument, model,
                           missing = c("mean_replacement", "listwise"),
                           inner_weights = c("path_weighting", "path_factorial"),
                           bootstrap = 5000L,
                           predict = TRUE,
                           folds = 10L,
                           seed = 1L,
                           thresholds = NULL,
                           level = 0.95) {
  sframe_check_instrument(instrument)
  missing <- rlang::arg_match(missing)
  inner_weights <- rlang::arg_match(inner_weights)
  sframe_require_seminr("to fit a PLS-SEM model")
  model <- sframe_fit_model_list(instrument, model)
  if (!identical(model$type, "pls_sem")) {
    sframe_abort_validation(sprintf(
      "sframe_fit_pls() fits a PLS-SEM model, and model '%s' is of type '%s'.%s",
      model$id %||% "", model$type %||% "",
      if ((model$type %||% "") %in% c("cfa", "cb_sem")) " Fit it with sframe_fit_cfa() or sframe_fit_sem()." else ""))
  }
  if (!length(sframe_model_paths(model))) {
    sframe_abort_validation(sprintf("Model '%s' declares no structural path.", model$id))
  }
  if (!is.numeric(bootstrap) || length(bootstrap) != 1 || is.na(bootstrap) || bootstrap < 0) {
    sframe_abort_validation("bootstrap must be 0 or a positive whole number of resamples.")
  }
  if (!is.numeric(seed) || length(seed) != 1 || is.na(seed)) {
    sframe_abort_validation("seed must be 1 whole number.")
  }
  seed <- as.integer(seed)
  bootstrap <- as.integer(bootstrap)
  th <- sframe_model_thresholds("pls_sem", thresholds)
  md <- sframe_model_data(instrument, data, model, missing = missing)
  cons <- sframe_model_constructs(model)
  ids <- vapply(cons, function(con) con$id, character(1))
  modes <- stats::setNames(vapply(cons, function(con) con$mode %||% "reflective", character(1)), ids)
  lv <- sframe_model_lv(md)
  back <- stats::setNames(names(lv), unname(lv))
  frame <- md$data
  # seminr fills gaps itself and reads them only as a declared code.
  if (missing == "mean_replacement") {
    frame <- as.data.frame(lapply(frame, function(v) ifelse(is.na(v), -99999, v)), check.names = FALSE)
  }
  mm <- sframe_seminr_measurement(md, model)
  sm <- sframe_seminr_structural(model, lv)
  warnings <- character(0)
  quiet <- function(expr) {
    out <- NULL
    invisible(utils::capture.output(out <- suppressMessages(withCallingHandlers(expr, warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }))))
    out
  }
  pls <- tryCatch(quiet(seminr::estimate_pls(
    data = frame, measurement_model = mm, structural_model = sm,
    inner_weights = if (inner_weights == "path_weighting") seminr::path_weighting else seminr::path_factorial,
    missing = seminr::mean_replacement, missing_value = "-99999")),
    error = function(e) e)
  estimation <- list(engine = paste0("seminr ", utils::packageVersion("seminr")),
                     weighting = "composites: mode A for reflective and composite constructs, mode B for formative ones",
                     inner_weights = inner_weights, bootstrap = bootstrap, seed = seed, level = level,
                     missing = missing)
  data_summary <- sframe_model_data_summary(md)
  risks <- sframe_model_risks(md, model, "pls_sem", instrument)
  notes <- c(md$notes, if (length(md$reversed)) paste0(
    "Reversed before the fit: ", paste(md$reversed, collapse = ", "), "."),
    "PLS-SEM has no global test of model fit.")
  for (h in names(md$higher_order)) notes <- c(notes, sprintf(
    "Higher-order construct '%s' was estimated in 2 stages: the scores of %s from the first stage are its indicators in the second.",
    h, paste0("'", md$higher_order[[h]], "'", collapse = ", ")))
  if (inherits(pls, "error")) {
    return(sframe_new_model_result("pls_sem", model_id = model$id, status = "error",
      estimation = estimation, data = data_summary,
      diagnostics = list(error = paste0("seminr could not fit the model: ", conditionMessage(pls)),
                         warnings = unique(warnings), notes = notes)))
  }
  max_iter <- 300L
  if (!is.null(pls$iterations) && pls$iterations >= max_iter) {
    return(sframe_new_model_result("pls_sem", model_id = model$id, status = "not_converged",
      estimation = estimation, data = data_summary,
      diagnostics = list(error = sprintf("The PLS algorithm did not converge within %d iterations, so no estimate can be read.", max_iter),
                         warnings = unique(warnings), notes = notes),
      fit = pls))
  }
  s <- quiet(summary(pls))
  estimation$iterations <- as.integer(pls$iterations)
  reflective <- ids[modes %in% c("reflective", "composite")]
  formative <- ids[modes == "formative"]
  single <- ids[modes == "single_item"]

  # Measurement.
  L <- pls$outer_loadings
  W <- pls$outer_weights
  ind_rows <- md$columns
  ind_rows$lv <- unname(lv[ind_rows$construct])
  loadings <- data.frame(
    construct = ind_rows$construct, mode = unname(modes[ind_rows$construct]),
    indicator = ind_rows$indicator, column = ind_rows$column,
    loading = mapply(function(i, c) L[i, c], ind_rows$indicator, ind_rows$lv),
    weight = mapply(function(i, c) W[i, c], ind_rows$indicator, ind_rows$lv),
    stringsAsFactors = FALSE)
  hoc <- md$higher_order
  for (h in names(hoc)) {
    locs <- hoc[[h]]
    loadings <- rbind(loadings, data.frame(
      construct = h, mode = unname(modes[h]), indicator = locs, column = locs,
      loading = L[unname(lv[locs]), lv[[h]]], weight = W[unname(lv[locs]), lv[[h]]],
      stringsAsFactors = FALSE))
  }
  loadings$indicator_reliability <- ifelse(loadings$mode %in% c("reflective", "composite"), loadings$loading^2, NA_real_)
  rownames(loadings) <- NULL
  rel_s <- s$reliability
  reliability <- data.frame(construct = ids, mode = unname(modes),
                            alpha = NA_real_, rho_a = NA_real_, rho_c = NA_real_, ave = NA_real_,
                            stringsAsFactors = FALSE)
  for (id in reflective) {
    r <- rel_s[lv[[id]], ]
    reliability[reliability$construct == id, c("alpha", "rho_a", "rho_c", "ave")] <-
      as.numeric(r[c("alpha", "rhoA", "rhoC", "AVE")])
  }
  htmt <- NULL
  if (length(reflective) > 1) {
    h <- unclass(s$validity$htmt)
    # seminr fills 1 triangle in its own construct order, so fill the other first.
    h[is.na(h)] <- t(h)[is.na(h)]
    h <- h[unname(lv[reflective]), unname(lv[reflective]), drop = FALSE]
    diag(h) <- 1
    dimnames(h) <- list(reflective, reflective)
    # A higher-order construct against its own lower-order ones is no test
    # of discriminant validity, since it is made of them.
    for (top in names(hoc)) if (top %in% reflective) for (l in intersect(hoc[[top]], reflective)) h[top, l] <- h[l, top] <- NA_real_
    htmt <- h
  }
  vif_items <- NULL
  if (length(formative)) {
    vif_items <- do.call(rbind, lapply(formative, function(id) {
      v <- s$validity$vif_items[[lv[[id]]]]
      data.frame(construct = id, indicator = names(v), vif = as.numeric(v), stringsAsFactors = FALSE)
    }))
    vif_items$column <- md$columns$column[match(vif_items$indicator, md$columns$indicator)]
    vif_items$column <- ifelse(is.na(vif_items$column) & vif_items$indicator %in% names(back), unname(back[vif_items$indicator]), vif_items$column)
  }

  # Structural.
  pc <- pls$path_coef
  paths_tab <- do.call(rbind, lapply(sframe_model_paths(model), function(p) {
    data.frame(from = p$from, to = p$to, estimate = pc[lv[[p$from]], lv[[p$to]]],
               stringsAsFactors = FALSE)
  }))
  endo <- unique(paths_tab$to)
  r2_tab <- data.frame(construct = endo,
                       r_squared = as.numeric(pls$rSquared["Rsq", unname(lv[endo])]),
                       adj_r_squared = as.numeric(pls$rSquared["AdjRsq", unname(lv[endo])]),
                       stringsAsFactors = FALSE)
  f2 <- unclass(s$fSquare)
  paths_tab$f_squared <- mapply(function(a, b) f2[lv[[a]], lv[[b]]], paths_tab$from, paths_tab$to)
  inner_vif <- do.call(rbind, lapply(endo, function(to) {
    v <- s$vif_antecedents[[lv[[to]]]]
    data.frame(to = to, from = unname(back[names(v)]), vif = as.numeric(v), stringsAsFactors = FALSE)
  }))

  boot_info <- NULL
  htmt_ci <- NULL
  if (bootstrap > 0) {
    boot <- tryCatch(quiet(seminr::bootstrap_model(pls, nboot = bootstrap, cores = 1, seed = seed)),
                     error = function(e) e)
    if (inherits(boot, "error")) {
      notes <- c(notes, paste0("The bootstrap could not be run: ", conditionMessage(boot)))
      # Said beside the result as well, since the paths then carry no
      # interval and no p value. In the browser seminr cannot start its
      # bootstrap, so this is where a reader of browser Studio learns why.
      risks <- c(risks, paste("The bootstrap could not be run here, so no interval or p value is",
                              "reported for the paths, loadings or weights. Run the plan in R on a",
                              "computer for them."))
    } else {
      sb <- quiet(summary(boot, alpha = 1 - level))
      bp <- sframe_seminr_boot_table(sb$bootstrapped_paths, back)
      m <- match(paste(paths_tab$from, paths_tab$to), paste(bp$from, bp$to))
      paths_tab$t <- bp$t[m]
      paths_tab$ci_lower <- bp$ci_lower[m]
      paths_tab$ci_upper <- bp$ci_upper[m]
      paths_tab$p <- bp$p[m]
      bl <- sframe_seminr_boot_table(sb$bootstrapped_loadings, back)
      bw <- sframe_seminr_boot_table(sb$bootstrapped_weights, back)
      ml <- match(paste(loadings$indicator, loadings$construct), paste(bl$from, bl$to))
      mw <- match(paste(loadings$indicator, loadings$construct), paste(bw$from, bw$to))
      loadings$loading_ci_lower <- bl$ci_lower[ml]
      loadings$loading_ci_upper <- bl$ci_upper[ml]
      loadings$weight_ci_lower <- bw$ci_lower[mw]
      loadings$weight_ci_upper <- bw$ci_upper[mw]
      loadings$weight_p <- bw$p[mw]
      if (length(reflective) > 1) {
        bh <- sframe_seminr_boot_table(sb$bootstrapped_HTMT, back)
        bh <- bh[bh$from %in% reflective & bh$to %in% reflective, , drop = FALSE]
        htmt_ci <- bh[, c("from", "to", "estimate", "ci_lower", "ci_upper")]
        rownames(htmt_ci) <- NULL
      }
      boot_info <- list(bootstrap = bootstrap, seed = seed, level = level)
    }
  } else {
    notes <- c(notes, "bootstrap = 0, so no interval or p value is reported.")
  }

  prediction <- NULL
  if (isTRUE(predict)) {
    pr <- tryCatch(sframe_with_seed(seed, quiet(seminr::predict_pls(
      pls, technique = seminr::predict_DA, noFolds = as.integer(folds), reps = 1))),
      error = function(e) e)
    spr <- if (inherits(pr, "error")) NULL else tryCatch(quiet(summary(pr)), error = function(e) NULL)
    if (inherits(pr, "error")) {
      notes <- c(notes, paste0("PLSpredict could not be run: ", conditionMessage(pr)))
    } else if (!is.list(spr) || is.null(spr$PLS_out_of_sample)) {
      notes <- c(notes, "PLSpredict gave no out-of-sample table for this model, so no prediction is reported.")
    } else {
      endo_ind <- unlist(md$indicators[endo], use.names = FALSE)
      endo_ind <- intersect(endo_ind, colnames(spr$PLS_out_of_sample))
      prediction <- data.frame(
        indicator = endo_ind,
        column = md$columns$column[match(endo_ind, md$columns$indicator)],
        construct = md$columns$construct[match(endo_ind, md$columns$indicator)],
        pls_rmse = as.numeric(spr$PLS_out_of_sample["RMSE", endo_ind]),
        lm_rmse = as.numeric(spr$LM_out_of_sample["RMSE", endo_ind]),
        pls_mae = as.numeric(spr$PLS_out_of_sample["MAE", endo_ind]),
        lm_mae = as.numeric(spr$LM_out_of_sample["MAE", endo_ind]),
        stringsAsFactors = FALSE)
      prediction$pls_lower_rmse <- prediction$pls_rmse < prediction$lm_rmse
      estimation$folds <- as.integer(folds)
    }
  }

  # Checks.
  rows <- list()
  refl_ld <- loadings[loadings$mode %in% c("reflective", "composite"), , drop = FALSE]
  for (i in seq_len(nrow(refl_ld))) rows[[length(rows) + 1]] <- sframe_model_check_row(
    "loading", paste0(refl_ld$construct[i], ": ", refl_ld$column[i]), refl_ld$loading[i], th$loading)
  for (id in reflective) {
    r <- reliability[reliability$construct == id, ]
    rows[[length(rows) + 1]] <- sframe_model_check_row("rho_c", id, r$rho_c, th$rho_c)
    rows[[length(rows) + 1]] <- sframe_model_check_row("ave", id, r$ave, th$ave)
  }
  if (!is.null(htmt)) {
    for (i in seq_len(nrow(htmt) - 1)) for (j in seq(i + 1, nrow(htmt))) {
      if (!is.na(htmt[i, j])) rows[[length(rows) + 1]] <- sframe_model_check_row(
        "htmt", paste(rownames(htmt)[i], rownames(htmt)[j], sep = ", "), htmt[i, j], th$htmt)
    }
  }
  if (!is.null(vif_items)) for (i in seq_len(nrow(vif_items))) {
    rows[[length(rows) + 1]] <- sframe_model_check_row(
      "vif", paste0(vif_items$construct[i], ": ", vif_items$column[i]), vif_items$vif[i], th$vif)
  }
  for (i in seq_len(nrow(inner_vif))) rows[[length(rows) + 1]] <- sframe_model_check_row(
    "vif", paste0(inner_vif$from[i], " -> ", inner_vif$to[i]), inner_vif$vif[i], th$vif)
  checks <- do.call(rbind, rows)
  rownames(checks) <- NULL

  path_apa <- vapply(seq_len(nrow(paths_tab)), function(i) {
    base <- sprintf("%s to %s: \u03b2 = %s", paths_tab$from[i], paths_tab$to[i],
                    formatC(paths_tab$estimate[i], digits = 2, format = "f"))
    if (!is.null(paths_tab$ci_lower)) {
      base <- sprintf("%s, %s%% bootstrap CI [%s, %s], p %s", base, format(100 * level),
                      formatC(paths_tab$ci_lower[i], digits = 2, format = "f"),
                      formatC(paths_tab$ci_upper[i], digits = 2, format = "f"),
                      if (is.na(paths_tab$p[i])) "not available" else if (paths_tab$p[i] < .001) "< .001" else
                        paste("=", sframe_p_cell(paths_tab$p[i])))
    }
    paste0(base, ", f-squared = ", formatC(paths_tab$f_squared[i], digits = 2, format = "f"), ".")
  }, character(1))
  r2_apa <- paste0("R-squared: ", paste(sprintf("%s = %s", r2_tab$construct,
                                                 sframe_apa_number(r2_tab$r_squared, bounded = TRUE)),
                                         collapse = ", "), ".")
  sframe_new_model_result(
    "pls_sem", model_id = model$id, status = "ok", estimation = estimation,
    data = data_summary, checks = checks,
    measurement = list(modes = data.frame(construct = ids, mode = unname(modes), stringsAsFactors = FALSE),
                       loadings = loadings, reliability = reliability, htmt = htmt,
                       htmt_intervals = htmt_ci, indicator_vif = vif_items),
    structural = list(paths = paths_tab, r_squared = r2_tab, inner_vif = inner_vif,
                      prediction = prediction, bootstrap = boot_info),
    diagnostics = list(warnings = unique(warnings), notes = notes,
                       risks = c(risks, sframe_model_vif_risks(vif_items, th$vif$value %||% 5, instrument))),
    apa = c(path_apa, r2_apa),
    fit = pls)
}
