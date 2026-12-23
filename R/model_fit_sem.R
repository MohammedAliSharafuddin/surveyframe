# R/model_fit_sem.R

# Family 4 of the model reporting contract: a covariance-based structural
# model, fitted in 2 steps. The measurement model is fitted and checked
# first, through the CFA contract, and the structural results follow under a
# line that says whether those checks were met.

# Residual covariances between indicators, declared before the data as
# sframe_covariance() objects naming items or matrix rows. Each end must be an
# indicator of the model.
sframe_lavaan_residual_syntax <- function(residual_covariances, md) {
  if (!length(residual_covariances)) return(character(0))
  if (inherits(residual_covariances, "sf_covariance")) residual_covariances <- list(residual_covariances)
  vapply(residual_covariances, function(cv) {
    ends <- c(cv$from, cv$to)
    ind <- md$columns$indicator[match(ends, md$columns$column)]
    if (anyNA(ind)) {
      sframe_abort_validation(sprintf(
        "Residual covariance '%s ~~ %s' names %s, which %s not an indicator of the model.",
        cv$from, cv$to, paste0("'", ends[is.na(ind)], "'", collapse = " and "),
        if (sum(is.na(ind)) == 1) "is" else "are"))
    }
    if (identical(ind[1], ind[2])) {
      sframe_abort_validation(sprintf("Residual covariance '%s ~~ %s' is a self-covariance.",
                                      cv$from, cv$to))
    }
    sprintf("%s ~~ %s", ind[1], ind[2])
  }, character(1))
}

# The structural part of a lavaan model: paths, construct covariances and the
# declared indirect effects. Every path is labelled, so an indirect effect
# can multiply them.
sframe_lavaan_structural_syntax <- function(model, lv) {
  paths <- sframe_model_paths(model)
  covs <- sframe_model_covariances(model)
  indirect <- sframe_model_indirect(model)
  label <- function(from, to) paste0("p_", lv[[from]], "_", lv[[to]])
  lines <- character(0)
  if (length(paths)) {
    to_ids <- unique(vapply(paths, function(p) p$to, character(1)))
    for (to in to_ids) {
      inc <- Filter(function(p) identical(p$to, to), paths)
      rhs <- vapply(inc, function(p) paste0(label(p$from, p$to), "*", lv[[p$from]]), character(1))
      lines <- c(lines, sprintf("%s ~ %s", lv[[to]], paste(rhs, collapse = " + ")))
    }
  }
  for (cv in covs) lines <- c(lines, sprintf("%s ~~ %s", lv[[cv$from]], lv[[cv$to]]))
  ind_ids <- character(0)
  for (i in seq_along(indirect)) {
    ind <- indirect[[i]]
    nodes <- c(ind$from, ind$through, ind$to)
    edges <- paste(utils::head(nodes, -1), utils::tail(nodes, -1))
    known <- vapply(paths, function(p) paste(p$from, p$to), character(1))
    absent <- setdiff(edges, known)
    if (length(absent)) {
      sframe_abort_validation(sprintf(
        "Indirect effect from '%s' to '%s' walks %s, which the model does not declare as a path.",
        ind$from, ind$to, paste0("'", sub(" ", " -> ", absent), "'", collapse = ", ")))
    }
    id <- paste0("ind_", i)
    ind_ids <- c(ind_ids, id)
    prods <- vapply(seq_len(length(nodes) - 1), function(j) label(nodes[j], nodes[j + 1]), character(1))
    lines <- c(lines, sprintf("%s := %s", id, paste(prods, collapse = "*")))
  }
  attr(lines, "indirect_ids") <- ind_ids
  lines
}

sframe_lavaan_paths_table <- function(fit, model, lv, level) {
  back <- stats::setNames(names(lv), unname(lv))
  pe <- lavaan::parameterEstimates(fit, level = level)
  ss <- lavaan::standardizedSolution(fit, level = level)
  pe <- pe[pe$op == "~", , drop = FALSE]
  ss <- ss[ss$op == "~", , drop = FALSE]
  key_ss <- paste(ss$lhs, ss$rhs)
  m <- match(paste(pe$lhs, pe$rhs), key_ss)
  out <- data.frame(
    from = unname(back[pe$rhs]), to = unname(back[pe$lhs]),
    estimate = pe$est, se = pe$se, ci_lower = pe$ci.lower, ci_upper = pe$ci.upper, p = pe$pvalue,
    std_estimate = ss$est.std[m], std_ci_lower = ss$ci.lower[m], std_ci_upper = ss$ci.upper[m],
    stringsAsFactors = FALSE)
  rownames(out) <- NULL
  out
}

# Bootstrap intervals for the declared indirect effects: the model refitted
# with bootstrap standard errors under the given seed, percentile intervals.
# lavaan bootstraps a maximum likelihood fit, so MLR is refitted as ML, which
# gives the same estimates. Draws that failed are left out and counted, and
# draws with an inadmissible solution are counted.
sframe_lavaan_indirect <- function(fun, syntax, md, estimator, ind_ids, model, bootstrap, seed, level) {
  indirect <- sframe_model_indirect(model)
  boot_est <- if (estimator %in% c("MLR", "MLM", "MLMV", "MLMVS", "MLF")) "ML" else estimator
  args <- list(model = paste(syntax, collapse = "\n"), data = md$data, estimator = boot_est,
               se = "bootstrap", bootstrap = as.integer(bootstrap))
  if (isTRUE(md$ordered)) args$ordered <- setdiff(names(md$data), ".sframe_group")
  if (identical(md$missing, "fiml")) args$missing <- "ml"
  warnings <- character(0)
  fit <- tryCatch(
    sframe_with_seed(seed, withCallingHandlers(do.call(fun, args), warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    })),
    error = function(e) e)
  if (inherits(fit, "error")) {
    return(list(table = NULL, error = paste0("The bootstrap could not be run: ", conditionMessage(fit))))
  }
  pe <- lavaan::parameterEstimates(fit, boot.ci.type = "perc", level = level)
  ss <- lavaan::standardizedSolution(fit, level = level)
  b <- lavaan::lavInspect(fit, "boot")
  failed <- length(attr(b, "error.idx"))
  nonadm <- length(attr(b, "nonadmissible"))
  tab <- do.call(rbind, lapply(seq_along(ind_ids), function(i) {
    ind <- indirect[[i]]
    row <- pe[pe$op == ":=" & pe$lhs == ind_ids[i], , drop = FALSE]
    srow <- ss[ss$op == ":=" & ss$lhs == ind_ids[i], , drop = FALSE]
    data.frame(effect = ind$label %||% paste(c(ind$from, ind$through, ind$to), collapse = " -> "),
               from = ind$from, through = paste(ind$through, collapse = ", "), to = ind$to,
               estimate = row$est, ci_lower = row$ci.lower, ci_upper = row$ci.upper,
               std_estimate = if (nrow(srow)) srow$est.std else NA_real_,
               stringsAsFactors = FALSE)
  }))
  list(table = tab, bootstrap = as.integer(bootstrap), valid = as.integer(bootstrap) - failed,
       failed = failed, nonadmissible = nonadm, seed = seed, estimator = boot_est,
       error = NULL)
}

#' Fit a covariance-based structural equation model
#'
#' Fits a CB-SEM model with lavaan in 2 steps. The measurement model is
#' fitted first, with every construct correlated freely, and reported under
#' the CFA contract of [sframe_fit_cfa()]. The structural results follow,
#' under a line that says whether every measurement check was met: path
#' estimates, unstandardised and standardised, with standard errors,
#' intervals and p values, R squared for each endogenous construct, global
#' fit for the full model, and the declared indirect effects with percentile
#' bootstrap intervals, the number of resamples and the seed.
#'
#' Data come through [sframe_model_data()], as for [sframe_fit_cfa()]. A
#' model that fails to converge, or whose solution has a negative variance
#' or a standardised value beyond 1, returns a result that says so in place
#' of estimates, at either step.
#'
#' @inheritParams sframe_fit_cfa
#' @param model An [sframe_model_spec()] of type `"cb_sem"`, or its id in
#'   `instrument`.
#' @param residual_covariances As for [sframe_fit_cfa()]. They enter both
#'   steps.
#' @param bootstrap Number of bootstrap resamples for the indirect effects.
#'   `0` skips the bootstrap, and the indirect effects then have point estimates only.
#' @param seed Seed for the bootstrap, so a rerun gives the same intervals.
#'
#' @return An `sframe_cb_sem_result`, the shared model result. `measurement`
#'   holds the CFA contract for the measurement model. `structural` holds
#'   `measurement_checks_met`, `statement`, `fit`, `fit_table`, `paths`,
#'   `r_squared` and, when the model declares them, `indirect` with its
#'   `bootstrap` details.
#' @export
#' @family Models and syntax functions
#' @examplesIf requireNamespace("lavaan", quietly = TRUE)
#' demo <- sframe_demo("sem_pls")
#' m <- sframe_model_spec(
#'   "sem1", type = "cb_sem",
#'   constructs = list(
#'     sframe_construct("cq", items = c("cq_1", "cq_2", "cq_3")),
#'     sframe_construct("sa", items = c("sa_1", "sa_2", "sa_3"))
#'   ),
#'   paths = list(sframe_path("cq", "sa"))
#' )
#' sem <- sframe_fit_sem(demo$responses, demo$instrument, m)
#' sem$structural$paths
sframe_fit_sem <- function(data, instrument, model,
                           estimator = NULL,
                           missing = c("listwise", "fiml"),
                           ordered = FALSE,
                           thresholds = NULL,
                           residual_covariances = NULL,
                           bootstrap = 5000L,
                           seed = 1L,
                           mi_minimum = 10,
                           level = 0.95) {
  sframe_check_instrument(instrument)
  missing <- rlang::arg_match(missing)
  sframe_require_lavaan("to fit a structural equation model")
  model <- sframe_fit_model_list(instrument, model)
  if (!identical(model$type, "cb_sem")) {
    sframe_abort_validation(sprintf(
      "sframe_fit_sem() fits a CB-SEM model, and model '%s' is of type '%s'.%s",
      model$id %||% "", model$type %||% "",
      if (identical(model$type, "cfa")) " Fit a CFA model with sframe_fit_cfa()." else
        if (identical(model$type, "pls_sem")) " A PLS-SEM model is for sframe_fit_pls()." else ""))
  }
  if (!length(sframe_model_paths(model))) {
    sframe_abort_validation(sprintf(
      "Model '%s' declares no structural path. A measurement model alone is a CFA.", model$id))
  }
  if (!is.numeric(bootstrap) || length(bootstrap) != 1 || is.na(bootstrap) || bootstrap < 0) {
    sframe_abort_validation("bootstrap must be 0 or a positive whole number of resamples.")
  }
  if (!is.numeric(seed) || length(seed) != 1 || is.na(seed)) {
    sframe_abort_validation("seed must be 1 whole number.")
  }
  seed <- as.integer(seed)
  bootstrap <- as.integer(bootstrap)
  declared <- !is.null(estimator)
  est <- sframe_lavaan_estimator(estimator, ordered, missing)
  th <- sframe_model_thresholds("cb_sem", thresholds)

  # Step 1: the measurement model, under the CFA contract.
  meas <- model
  meas$type <- "cfa"
  meas$structural <- list()
  md_meas <- sframe_model_data(instrument, data, meas, missing = missing, ordered = ordered)
  md <- sframe_model_data(instrument, data, model, missing = missing, ordered = ordered)
  lv <- sframe_model_lv(md)
  resid <- sframe_lavaan_residual_syntax(residual_covariances, md)
  m_syntax <- c(sframe_lavaan_measurement_syntax(md_meas, meas), resid)
  m_run <- sframe_lavaan_run(lavaan::cfa, m_syntax, md_meas, est)
  estimation <- list(estimator = est,
                     estimator_reason = sframe_lavaan_estimator_reason(est, ordered, declared),
                     engine = paste0("lavaan ", utils::packageVersion("lavaan")),
                     measurement_syntax = paste(m_syntax, collapse = "\n"),
                     level = level, bootstrap = as.integer(bootstrap), seed = seed)
  data_summary <- sframe_model_data_summary(md)
  risks <- sframe_model_risks(md, model, "cb_sem", instrument)
  notes <- c(md$notes, if (length(md$reversed)) paste0(
    "Reversed before the fit, so they load positively: ", paste(md$reversed, collapse = ", "), "."))
  if (m_run$status != "ok") {
    return(sframe_new_model_result(
      "cb_sem", model_id = model$id, status = m_run$status, estimation = estimation,
      data = data_summary,
      diagnostics = list(error = paste("Measurement model:", m_run$error),
                         warnings = m_run$warnings, notes = notes),
      fit = m_run$fit))
  }
  g_m <- sframe_lavaan_global_fit(m_run$fit, est)
  loadings <- sframe_lavaan_loadings(m_run$fit, md_meas, meas, level)
  validity <- sframe_lavaan_validity(m_run$fit, md_meas, meas, loadings)
  checks <- sframe_lavaan_measurement_checks(g_m, loadings, validity, th, meas)
  checks$step <- "measurement"
  met <- !any(checks$status == "missed")
  hoc <- sframe_lavaan_hoc_results(m_run$fit, md_meas, meas, m_syntax, est, level)

  # Step 2: the full model.
  s_lines <- sframe_lavaan_structural_syntax(model, lv)
  ind_ids <- attr(s_lines, "indirect_ids")
  syntax <- c(sframe_lavaan_measurement_syntax(md, model), resid, as.character(s_lines))
  estimation$syntax <- paste(syntax, collapse = "\n")
  run <- sframe_lavaan_run(lavaan::sem, syntax, md, est)
  measurement <- list(
    fit = g_m, fit_table = sframe_lavaan_fit_table(g_m), loadings = loadings,
    reliability = validity$reliability, latent_correlations = validity$latent_correlations,
    fornell_larcker = validity$fornell_larcker, htmt = validity$htmt)
  if (!is.null(hoc)) measurement$higher_order <- hoc
  if (run$status != "ok") {
    return(sframe_new_model_result(
      "cb_sem", model_id = model$id, status = run$status, estimation = estimation,
      data = data_summary, checks = checks, measurement = measurement,
      diagnostics = list(error = paste("Structural model:", run$error),
                         warnings = c(m_run$warnings, run$warnings), notes = notes),
      fit = run$fit))
  }
  fit <- run$fit
  g <- sframe_lavaan_global_fit(fit, est)
  estimation$fit_version <- g$version
  paths <- sframe_lavaan_paths_table(fit, model, lv, level)
  r2 <- lavaan::lavInspect(fit, "r2")
  endo <- unique(paths$to)
  r2_tab <- data.frame(construct = endo, r_squared = as.numeric(r2[unname(lv[endo])]),
                       stringsAsFactors = FALSE)
  full_checks <- rbind(
    sframe_model_check_row("cfi", "", g$cfi, th$cfi),
    sframe_model_check_row("tli", "", g$tli, th$tli),
    sframe_model_check_row("rmsea", "", g$rmsea, th$rmsea),
    sframe_model_check_row("srmr", "", g$srmr, th$srmr))
  full_checks$step <- "structural"
  statement <- if (met) {
    "Every measurement check was met, so the structural results below rest on an accepted measurement model."
  } else {
    sprintf("%d of %d measurement checks %s missed (%s), so read the structural results below with that in mind.",
            sum(checks$status == "missed"), nrow(checks),
            if (sum(checks$status == "missed") == 1) "was" else "were",
            paste(unique(checks$check[checks$status == "missed"]), collapse = ", "))
  }
  structural <- list(
    measurement_checks_met = met, statement = statement,
    fit = g, fit_table = sframe_lavaan_fit_table(g),
    paths = paths, r_squared = r2_tab)
  diag_notes <- notes
  if (length(ind_ids)) {
    if (bootstrap > 0) {
      ind <- sframe_lavaan_indirect(lavaan::sem, syntax, md, est, ind_ids, model,
                                    bootstrap, seed, level)
      if (!is.null(ind$error)) {
        diag_notes <- c(diag_notes, ind$error)
      } else {
        structural$indirect <- ind$table
        structural$bootstrap <- ind[c("bootstrap", "valid", "failed", "nonadmissible", "seed", "estimator")]
        if (ind$failed > 0) diag_notes <- c(diag_notes, sprintf(
          "%d of %d bootstrap resamples failed to converge and are left out of the intervals.",
          ind$failed, ind$bootstrap))
        if (ind$nonadmissible > 0) diag_notes <- c(diag_notes, sprintf(
          "%d of %d bootstrap resamples gave an inadmissible solution, as small samples often do. They are kept in the intervals, as lavaan keeps them.",
          ind$nonadmissible, ind$bootstrap))
      }
    } else {
      pe <- lavaan::parameterEstimates(fit, level = level)
      structural$indirect <- data.frame(
        effect = vapply(sframe_model_indirect(model), function(i) i$label %||%
                          paste(c(i$from, i$through, i$to), collapse = " -> "), character(1)),
        estimate = pe$est[match(ind_ids, pe$lhs)], ci_lower = NA_real_, ci_upper = NA_real_,
        stringsAsFactors = FALSE)
      diag_notes <- c(diag_notes, "bootstrap = 0, so the indirect effects have no interval.")
    }
  }
  diag <- sframe_lavaan_diagnostics(fit, mi_minimum)
  path_apa <- vapply(seq_len(nrow(paths)), function(i) {
    sprintf("%s to %s: \u03b2 = %s, b = %s, 95%% CI [%s, %s], p %s",
            paths$from[i], paths$to[i], formatC(paths$std_estimate[i], digits = 2, format = "f"),
            formatC(paths$estimate[i], digits = 2, format = "f"),
            formatC(paths$ci_lower[i], digits = 2, format = "f"),
            formatC(paths$ci_upper[i], digits = 2, format = "f"),
            if (is.na(paths$p[i])) "not available" else if (paths$p[i] < .001) "< .001" else
              paste("=", sframe_p_cell(paths$p[i])))
  }, character(1))
  sframe_new_model_result(
    "cb_sem", model_id = model$id, status = "ok",
    estimation = estimation, data = data_summary,
    checks = rbind(checks, full_checks),
    measurement = measurement, structural = structural,
    diagnostics = list(warnings = unique(c(m_run$warnings, run$warnings)), notes = diag_notes, risks = risks,
                       modification_indices = diag$modification_indices,
                       residual_correlations = diag$residual_correlations,
                       mi_minimum = diag$mi_minimum),
    apa = c(paste0("Measurement model: ", sframe_lavaan_fit_apa(g_m, est), "."),
            statement,
            paste0("Full model: ", sframe_lavaan_fit_apa(g, est), "."),
            paste0(path_apa, ".")),
    fit = fit)
}
