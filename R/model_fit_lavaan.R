# R/model_fit_lavaan.R

# Family 3 of the model reporting contract, and the lavaan machinery that
# family 4 (CB-SEM) shares with it: the measurement syntax built from the
# resolved indicators, the fit, the checks for a result that must not be
# read as normal, global fit, loadings, reliability and discriminant
# validity. Data always arrive through sframe_model_data(), so a fitted
# loading and a scale score agree on coding and direction.

sframe_require_lavaan <- function(reason) {
  rlang::check_installed("lavaan", reason = reason)
}

# lavaan names for the constructs: the construct ids made safe, kept unique.
sframe_lavaan_construct_names <- function(ids) {
  stats::setNames(make.unique(sframe_model_safe_column(ids), sep = "_"), ids)
}

# The lavaan names of every construct a model data object resolves, the
# first-order constructs and then any higher-order ones.
sframe_model_lv <- function(md) {
  sframe_lavaan_construct_names(c(names(md$indicators), names(md$higher_order)))
}

# The measurement part of a lavaan model from the resolved indicators. A
# single-item construct has its loading fixed at 1 and its residual at 0.
sframe_lavaan_measurement_syntax <- function(md, model) {
  cons <- sframe_model_constructs(model)
  lv <- sframe_model_lv(md)
  lines <- character(0)
  for (con in cons) {
    if (sframe_model_is_hoc(con)) next
    ind <- md$indicators[[con$id]]
    if (identical(con$mode, "single_item")) {
      lines <- c(lines, sprintf("%s =~ 1*%s", lv[[con$id]], ind[1]),
                 sprintf("%s ~~ 0*%s", ind[1], ind[1]))
    } else {
      lines <- c(lines, sprintf("%s =~ %s", lv[[con$id]], paste(ind, collapse = " + ")))
    }
  }
  c(lines, sframe_lavaan_hoc_syntax(model, lv))
}

# The estimator: the one asked for, or MLR for indicators treated as
# continuous and WLSMV for ordered ones. An ML-family estimator with ordered
# indicators is refused, since lavaan would quietly switch it.
sframe_lavaan_estimator <- function(estimator, ordered, missing) {
  ml_family <- c("ML", "MLR", "MLM", "MLMV", "MLMVS", "MLF")
  if (is.null(estimator)) {
    estimator <- if (isTRUE(ordered)) "WLSMV" else "MLR"
  }
  estimator <- toupper(as.character(estimator)[1])
  ok <- c(ml_family, "WLSMV", "WLSM", "DWLS", "ULSMV", "ULS", "GLS", "WLS")
  if (!estimator %in% ok) {
    sframe_abort_validation(sprintf(
      "Estimator '%s' is not one surveyframe fits. Use %s.", estimator,
      paste(ok, collapse = ", ")))
  }
  if (isTRUE(ordered) && estimator %in% ml_family) {
    sframe_abort_validation(sprintf(
      "Estimator %s treats indicators as continuous, and ordered = TRUE declares them ordinal. Use WLSMV, the estimator for ordered indicators, or set ordered = FALSE.",
      estimator))
  }
  if (missing == "fiml" && !estimator %in% ml_family) {
    sframe_abort_validation(sprintf(
      "missing = \"fiml\" needs a maximum likelihood estimator, and %s is not one. Use MLR or ML.",
      estimator))
  }
  estimator
}

sframe_lavaan_estimator_reason <- function(estimator, ordered, declared) {
  if (declared) return(sprintf("%s, as declared.", estimator))
  if (isTRUE(ordered)) {
    return("WLSMV, the default for indicators declared ordered.")
  }
  "MLR (maximum likelihood with robust standard errors and a scaled test), the default for Likert indicators treated as continuous."
}

# Fit a lavaan model, keeping its warnings, and say whether the result can be
# read: converged, and with no negative variance or correlation above 1.
sframe_lavaan_run <- function(fun, syntax, md, estimator, ...) {
  warnings <- character(0)
  args <- list(model = paste(syntax, collapse = "\n"), data = md$data,
               estimator = estimator, ...)
  if (isTRUE(md$ordered)) args$ordered <- setdiff(names(md$data), ".sframe_group")
  if (identical(md$missing, "fiml")) args$missing <- "ml"
  fit <- tryCatch(
    withCallingHandlers(
      do.call(fun, args),
      warning = function(w) {
        warnings <<- c(warnings, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) e
  )
  if (inherits(fit, "error")) {
    return(list(fit = NULL, status = "error", warnings = unique(warnings),
                error = paste0("lavaan could not fit the model: ", conditionMessage(fit))))
  }
  if (!isTRUE(lavaan::lavInspect(fit, "converged"))) {
    return(list(fit = fit, status = "not_converged", warnings = unique(warnings),
                error = "lavaan did not converge, so no estimate can be read. Check the model for a construct with too few or weak indicators, or collect more responses."))
  }
  bad <- sframe_lavaan_inadmissible(fit)
  if (length(bad)) {
    return(list(fit = fit, status = "inadmissible", warnings = unique(warnings),
                error = paste0("The solution is inadmissible: ", paste(bad, collapse = " "),
                               " Estimates from such a solution are not reported.")))
  }
  list(fit = fit, status = "ok", warnings = unique(warnings), error = NULL)
}

# Negative residual or latent variances, and standardised loadings or latent
# correlations beyond 1, each named.
sframe_lavaan_inadmissible <- function(fit) {
  pe <- lavaan::parameterEstimates(fit, standardized = FALSE)
  out <- character(0)
  neg <- pe[pe$op == "~~" & pe$lhs == pe$rhs & !is.na(pe$est) & pe$est < 0, , drop = FALSE]
  if (nrow(neg)) {
    out <- c(out, sprintf("%s %s a negative variance (%s).",
                          paste0("'", neg$lhs, "'", collapse = ", "),
                          if (nrow(neg) == 1) "has" else "have",
                          paste(formatC(neg$est, digits = 3, format = "f"), collapse = ", ")))
  }
  ss <- lavaan::standardizedSolution(fit, se = FALSE, zstat = FALSE, pvalue = FALSE, ci = FALSE)
  over <- ss[ss$op %in% c("=~", "~~") & ss$lhs != ss$rhs & !is.na(ss$est.std) &
               abs(ss$est.std) > 1 + 1e-8, , drop = FALSE]
  if (nrow(over)) {
    out <- c(out, sprintf("%s %s beyond 1 in absolute value.",
                          paste0("'", over$lhs, " ", over$op, " ", over$rhs, "'", collapse = ", "),
                          if (nrow(over) == 1) "is" else "are"))
  }
  out
}

# Global fit with the version of each index the estimator calls for: the
# standard indices for ML, robust ones for MLR, and scaled ones for the
# least squares estimators of ordered data.
sframe_lavaan_global_fit <- function(fit, estimator) {
  fm <- lavaan::fitMeasures(fit)
  get <- function(nm) if (nm %in% names(fm)) unname(fm[[nm]]) else NA_real_
  version <- if (estimator == "ML") "standard" else if (estimator %in% c("WLSMV", "WLSM", "ULSMV")) "scaled" else "robust"
  if (estimator %in% c("ML", "GLS", "WLS", "DWLS", "ULS")) version <- "standard"
  pick <- function(base) {
    v <- switch(version,
      standard = get(base),
      scaled = get(paste0(base, ".scaled")),
      robust = get(paste0(base, ".robust")))
    if (is.na(v) && version != "standard") v <- get(base)
    v
  }
  chisq_nm <- if (version == "standard") "chisq" else "chisq.scaled"
  out <- list(
    version = version,
    chisq = get(chisq_nm),
    df = get(if (version == "standard") "df" else "df.scaled"),
    p = get(if (version == "standard") "pvalue" else "pvalue.scaled"),
    cfi = pick("cfi"),
    tli = pick("tli"),
    rmsea = pick("rmsea"),
    rmsea_lower = switch(version, standard = get("rmsea.ci.lower"),
                         scaled = get("rmsea.ci.lower.scaled"),
                         robust = get("rmsea.ci.lower.robust")),
    rmsea_upper = switch(version, standard = get("rmsea.ci.upper"),
                         scaled = get("rmsea.ci.upper.scaled"),
                         robust = get("rmsea.ci.upper.robust")),
    srmr = get("srmr"),
    aic = get("aic"),
    bic = get("bic")
  )
  out$df <- as.integer(round(out$df))
  out
}

sframe_lavaan_fit_table <- function(g) {
  data.frame(
    index = c("Chi-square", "df", "p", "CFI", "TLI", "RMSEA", "RMSEA 90% CI lower",
              "RMSEA 90% CI upper", "SRMR"),
    value = c(g$chisq, g$df, g$p, g$cfi, g$tli, g$rmsea, g$rmsea_lower, g$rmsea_upper, g$srmr),
    stringsAsFactors = FALSE
  )
}

sframe_lavaan_fit_apa <- function(g, estimator) {
  num <- function(v) sframe_apa_number(v, bounded = TRUE)
  chi <- if (g$version == "standard") "chi-square" else "scaled chi-square"
  sprintf("%s(%d) = %s, p %s, CFI = %s, TLI = %s, RMSEA = %s, 90%% CI [%s, %s], SRMR = %s (%s)",
          sub("^(.)", "\\U\\1", chi, perl = TRUE), g$df, formatC(g$chisq, digits = 2, format = "f"),
          if (is.na(g$p)) "not available" else if (g$p < .001) "< .001" else paste("=", sframe_p_cell(g$p)),
          num(g$cfi), num(g$tli), num(g$rmsea), num(g$rmsea_lower), num(g$rmsea_upper),
          num(g$srmr), estimator)
}

# Standardised loadings with their standard errors, intervals and p values,
# and the unstandardised estimate beside each, keyed to the construct and
# the response column.
sframe_lavaan_loadings <- function(fit, md, model, level = 0.95) {
  lv <- sframe_model_lv(md)
  back <- stats::setNames(names(lv), lv)
  ss <- lavaan::standardizedSolution(fit, level = level)
  ss <- ss[ss$op == "=~" & ss$lhs %in% lv[names(md$indicators)], , drop = FALSE]
  pe <- lavaan::parameterEstimates(fit)
  pe <- pe[pe$op == "=~", , drop = FALSE]
  key <- paste(pe$lhs, pe$rhs)
  out <- data.frame(
    construct = unname(back[ss$lhs]),
    indicator = ss$rhs,
    column = md$columns$column[match(ss$rhs, md$columns$indicator)],
    estimate = pe$est[match(paste(ss$lhs, ss$rhs), key)],
    loading = ss$est.std,
    se = ss$se,
    ci_lower = ss$ci.lower,
    ci_upper = ss$ci.upper,
    p = ss$pvalue,
    reversed = md$columns$reversed[match(ss$rhs, md$columns$indicator)],
    stringsAsFactors = FALSE
  )
  # A fixed single-item loading has no standard error to report.
  fixed <- is.na(out$se) | out$se == 0
  out$se[fixed] <- NA_real_
  out$ci_lower[fixed] <- NA_real_
  out$ci_upper[fixed] <- NA_real_
  out$p[fixed] <- NA_real_
  rownames(out) <- NULL
  out
}

# The indicator data as numbers, also when the fit saw them as ordered.
sframe_model_numeric_data <- function(md) {
  as.data.frame(lapply(md$data, function(v) {
    if (is.factor(v)) as.numeric(as.character(v)) else as.numeric(v)
  }), check.names = FALSE)
}

sframe_cronbach_alpha <- function(x) {
  x <- x[stats::complete.cases(x), , drop = FALSE]
  k <- ncol(x)
  if (k < 2 || nrow(x) < 2) return(NA_real_)
  v <- stats::cov(x)
  k / (k - 1) * (1 - sum(diag(v)) / sum(v))
}

# Reliability and discriminant validity per construct. Composite reliability
# and AVE come from the standardised loadings through
# sframe_validity_results(), Fornell-Larcker sets the square root of each
# AVE beside the latent correlations, and HTMT is Henseler's ratio from the
# indicator correlations. A single-item construct has none of them.
sframe_lavaan_validity <- function(fit, md, model, loadings) {
  cons <- sframe_model_constructs(model)
  cons <- Filter(function(con) !sframe_model_is_hoc(con), cons)
  single <- vapply(cons, function(con) identical(con$mode, "single_item"), logical(1))
  ids <- vapply(cons, function(con) con$id, character(1))
  multi <- ids[!single]
  num <- sframe_model_numeric_data(md)
  ld <- loadings[loadings$construct %in% multi, c("construct", "indicator", "loading")]
  names(ld)[2] <- "item"
  vr <- if (nrow(ld)) sframe_validity_results(ld) else NULL
  rel <- data.frame(construct = ids, n_indicators = lengths(md$indicators[ids]),
                    composite_reliability = NA_real_, ave = NA_real_, alpha = NA_real_,
                    stringsAsFactors = FALSE)
  if (!is.null(vr)) {
    m <- match(vr$reliability$construct, rel$construct)
    rel$composite_reliability[m] <- vr$reliability$composite_reliability
    rel$ave[m] <- vr$reliability$AVE
  }
  for (id in multi) rel$alpha[rel$construct == id] <- sframe_cronbach_alpha(num[, md$indicators[[id]], drop = FALSE])
  rownames(rel) <- NULL

  lv <- sframe_lavaan_construct_names(ids)
  phi <- NULL
  fornell <- NULL
  htmt <- NULL
  if (length(ids) > 1) {
    phi <- lavaan::lavInspect(fit, "cor.lv")
    phi <- as.matrix(phi)[lv, lv, drop = FALSE]
    dimnames(phi) <- list(ids, ids)
    fornell <- phi
    for (id in ids) fornell[id, id] <- if (id %in% multi) sqrt(rel$ave[rel$construct == id]) else NA_real_
    htmt <- sframe_henseler_htmt(lapply(stats::setNames(ids, ids), function(id)
      num[, md$indicators[[id]], drop = FALSE]))
  }
  list(reliability = rel, latent_correlations = phi, fornell_larcker = fornell, htmt = htmt)
}

# Modification indices at or above the floor, and residual correlations
# beyond .10, as diagnostics. Neither changes the model: a respecified model
# is a new model, declared as an amendment.
sframe_lavaan_diagnostics <- function(fit, mi_minimum = 10) {
  mi <- tryCatch(lavaan::modindices(fit, sort. = TRUE, minimum.value = mi_minimum),
                 error = function(e) NULL)
  mi_tab <- if (!is.null(mi) && nrow(mi)) {
    data.frame(parameter = paste(mi$lhs, mi$op, mi$rhs), mi = mi$mi, epc = mi$epc,
               stringsAsFactors = FALSE)
  } else NULL
  rc <- tryCatch(lavaan::lavResiduals(fit, type = "cor")$cov, error = function(e) NULL)
  big <- NULL
  if (!is.null(rc)) {
    rc <- as.matrix(rc)
    idx <- which(abs(rc) > 0.10 & upper.tri(rc), arr.ind = TRUE)
    if (nrow(idx)) {
      big <- data.frame(pair = paste(rownames(rc)[idx[, 1]], colnames(rc)[idx[, 2]], sep = ", "),
                        residual = rc[idx], stringsAsFactors = FALSE)
      big <- big[order(-abs(big$residual)), , drop = FALSE]
      rownames(big) <- NULL
    }
  }
  list(modification_indices = mi_tab, residual_correlations = big, mi_minimum = mi_minimum)
}

# The checks of a measurement model against the declared thresholds.
sframe_lavaan_measurement_checks <- function(g, loadings, validity, th, model) {
  cons <- sframe_model_constructs(model)
  single_ids <- vapply(Filter(function(con) identical(con$mode, "single_item"), cons),
                       function(con) con$id, character(1))
  rows <- list(
    sframe_model_check_row("cfi", "", g$cfi, th$cfi),
    sframe_model_check_row("tli", "", g$tli, th$tli),
    sframe_model_check_row("rmsea", "", g$rmsea, th$rmsea),
    sframe_model_check_row("srmr", "", g$srmr, th$srmr)
  )
  multi_ld <- loadings[!loadings$construct %in% single_ids, , drop = FALSE]
  for (i in seq_len(nrow(multi_ld))) {
    rows[[length(rows) + 1]] <- sframe_model_check_row(
      "loading", paste0(multi_ld$construct[i], ": ", multi_ld$column[i]),
      multi_ld$loading[i], th$loading)
  }
  rel <- validity$reliability
  for (i in seq_len(nrow(rel))) {
    rows[[length(rows) + 1]] <- sframe_model_check_row(
      "composite_reliability", rel$construct[i], rel$composite_reliability[i],
      th$composite_reliability)
    rows[[length(rows) + 1]] <- sframe_model_check_row("ave", rel$construct[i], rel$ave[i], th$ave)
  }
  h <- validity$htmt
  if (!is.null(h)) {
    for (i in seq_len(nrow(h) - 1)) for (j in seq(i + 1, nrow(h))) {
      rows[[length(rows) + 1]] <- sframe_model_check_row(
        "htmt", paste(rownames(h)[i], rownames(h)[j], sep = ", "), h[i, j], th$htmt)
    }
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

# A model given by id or as a spec, as a list.
sframe_fit_model_list <- function(instrument, model) {
  if (is.character(model) && length(model) == 1) {
    found <- sframe_model_by_id(instrument, model)
    if (is.null(found)) {
      ids <- vapply(instrument$models %||% list(), function(m) m$id %||% "", character(1))
      sframe_abort_validation(paste0(
        "The instrument has no model '", model, "'.",
        if (length(ids)) paste0(" Its models are ", paste0("'", ids, "'", collapse = ", "), ".")
        else " It has no models. Add one with sframe_add_model()."))
    }
    model <- found
  }
  sframe_model_as_list(model)
}

#' Fit a confirmatory factor analysis
#'
#' Fits the measurement model a CFA model declares, with lavaan, and reports
#' the family's own quantities: the estimator and why it was used, global
#' fit (chi-square with its degrees of freedom and p value, CFI, TLI, RMSEA
#' with its 90% interval and SRMR), standardised loadings with standard
#' errors, intervals and p values, composite reliability, AVE and alpha per
#' construct, the latent correlations with the Fornell-Larcker comparison,
#' and HTMT. Each is checked against its declared threshold and reported as
#' met, missed or not applicable. The default cutoffs are the conventional
#' ones of Hu and Bentler (1999) for fit, .50 for a loading and for AVE,
#' .70 for composite reliability and .85 for HTMT.
#'
#' Data come through [sframe_model_data()], so items are coded as
#' [score_scales()] codes them, matrix items stand for their rows, and a
#' reverse-coded item is reversed before the fit and loads positively. Syntax
#' from [sframe_syntax_cfa()] fitted to the raw answers would show that item
#' with a negative loading instead.
#'
#' A model that fails to converge, or whose solution has a negative variance
#' or a standardised value beyond 1, returns a result whose status says so,
#' with the reason, in place of its estimates.
#' Modification indices at or above `mi_minimum` and residual correlations
#' beyond .10 are listed as diagnostics. The model stays as declared: a
#' respecified model is a new model, declared as an amendment.
#'
#' @param data A response data frame.
#' @param instrument An `sframe` object.
#' @param model An [sframe_model_spec()] of type `"cfa"` or `"cb_sem"` (whose
#'   measurement part is fitted), or the id of such a model in `instrument`.
#' @param estimator `NULL` (MLR for indicators treated as continuous, WLSMV
#'   for ordered ones) or a lavaan estimator such as `"ML"`.
#' @param missing `"listwise"` or `"fiml"`.
#' @param ordered Logical. Whether the indicators are fitted as ordinal.
#' @param thresholds Optional named list of declared thresholds: `cfi`,
#'   `tli`, `rmsea`, `srmr`, `loading`, `composite_reliability`, `ave` and
#'   `htmt`.
#' @param residual_covariances Optional list of [sframe_covariance()]
#'   objects between indicators (items or matrix rows), declared before the
#'   data.
#' @param mi_minimum Modification indices at or above this value are listed.
#' @param level Confidence level for the loading intervals.
#'
#' @return An `sframe_cfa_result`, the shared model result. `measurement`
#'   holds `fit` (the global fit indices), `fit_table`, `loadings`,
#'   `reliability`, `latent_correlations`, `fornell_larcker` and `htmt`.
#'   `diagnostics` holds the modification indices and residual correlations,
#'   lavaan's warnings and, for an unusable result, the reason.
#' @references Hu, L., & Bentler, P. M. (1999). Cutoff criteria for fit
#'   indexes in covariance structure analysis: Conventional criteria versus
#'   new alternatives. *Structural Equation Modeling, 6*(1), 1-55.
#'   \doi{10.1080/10705519909540118}
#' @export
#' @family Models and syntax functions
#' @examplesIf requireNamespace("lavaan", quietly = TRUE)
#' demo <- sframe_demo("sem_pls")
#' m <- sframe_model_spec(
#'   "cfa1", type = "cfa",
#'   constructs = list(
#'     sframe_construct("cq", items = c("cq_1", "cq_2", "cq_3")),
#'     sframe_construct("sa", items = c("sa_1", "sa_2", "sa_3"))
#'   )
#' )
#' cfa <- sframe_fit_cfa(demo$responses, demo$instrument, m)
#' cfa
#' cfa$measurement$reliability
sframe_fit_cfa <- function(data, instrument, model,
                           estimator = NULL,
                           missing = c("listwise", "fiml"),
                           ordered = FALSE,
                           thresholds = NULL,
                           residual_covariances = NULL,
                           mi_minimum = 10,
                           level = 0.95) {
  sframe_check_instrument(instrument)
  missing <- rlang::arg_match(missing)
  sframe_require_lavaan("to fit a confirmatory factor analysis")
  model <- sframe_fit_model_list(instrument, model)
  if (!(model$type %||% "") %in% c("cfa", "cb_sem")) {
    sframe_abort_validation(sprintf(
      "sframe_fit_cfa() fits a CFA model, or the measurement part of a CB-SEM model, and model '%s' is of type '%s'.",
      model$id %||% "", model$type %||% ""))
  }
  # The measurement part alone, with every construct correlated freely.
  meas <- model
  meas$type <- "cfa"
  meas$structural <- list()
  declared <- !is.null(estimator)
  est <- sframe_lavaan_estimator(estimator, ordered, missing)
  md <- sframe_model_data(instrument, data, meas, missing = missing, ordered = ordered)
  th <- sframe_model_thresholds("cfa", thresholds)
  syntax <- c(sframe_lavaan_measurement_syntax(md, meas),
              sframe_lavaan_residual_syntax(residual_covariances, md))
  run <- sframe_lavaan_run(lavaan::cfa, syntax, md, est)
  estimation <- list(estimator = est,
                     estimator_reason = sframe_lavaan_estimator_reason(est, ordered, declared),
                     engine = paste0("lavaan ", utils::packageVersion("lavaan")),
                     syntax = paste(syntax, collapse = "\n"), level = level)
  data_summary <- sframe_model_data_summary(md)
  risks <- sframe_model_risks(md, meas, "cfa", instrument)
  notes <- c(md$notes, if (length(md$reversed)) paste0(
    "Reversed before the fit, so they load positively: ", paste(md$reversed, collapse = ", "), "."))
  if (run$status != "ok") {
    return(sframe_new_model_result(
      "cfa", model_id = model$id, status = run$status, estimation = estimation,
      data = data_summary,
      diagnostics = list(error = run$error, warnings = run$warnings, notes = notes, risks = risks),
      fit = run$fit))
  }
  fit <- run$fit
  g <- sframe_lavaan_global_fit(fit, est)
  loadings <- sframe_lavaan_loadings(fit, md, meas, level)
  validity <- sframe_lavaan_validity(fit, md, meas, loadings)
  checks <- sframe_lavaan_measurement_checks(g, loadings, validity, th, meas)
  diag <- sframe_lavaan_diagnostics(fit, mi_minimum)
  hoc <- sframe_lavaan_hoc_results(fit, md, meas, syntax, est, level)
  estimation$fit_version <- g$version
  sframe_new_model_result(
    "cfa", model_id = model$id, status = "ok",
    estimation = estimation,
    data = data_summary,
    checks = checks,
    measurement = c(list(
      fit = g,
      fit_table = sframe_lavaan_fit_table(g),
      loadings = loadings,
      reliability = validity$reliability,
      latent_correlations = validity$latent_correlations,
      fornell_larcker = validity$fornell_larcker,
      htmt = validity$htmt
    ), if (!is.null(hoc)) list(higher_order = hoc)),
    diagnostics = list(
      risks = risks,
      warnings = run$warnings, notes = notes,
      modification_indices = diag$modification_indices,
      residual_correlations = diag$residual_correlations,
      mi_minimum = diag$mi_minimum
    ),
    apa = sframe_lavaan_fit_apa(g, est),
    fit = fit
  )
}
