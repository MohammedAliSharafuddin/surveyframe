# R/invariance.R

# Measurement invariance across groups and common method variance
# diagnostics: the 2 checks that sit beside a covariance-based model.

#' Test measurement invariance across groups
#'
#' Fits the measurement model of a CFA or CB-SEM model in each group with
#' lavaan, at 3 levels: configural (the same structure), metric (equal
#' loadings) and scalar (equal loadings and intercepts, or thresholds for
#' ordered indicators). Each level is compared with the one before by a
#' chi-square difference test and by the drop in CFI. A level holds when CFI
#' drops by at most the declared amount, .01 by default (Cheung &
#' Rensvold, 2002), and the test stops at the first level that fails.
#'
#' Data come through [sframe_model_data()], as for [sframe_fit_cfa()].
#' Rows missing a group are left out. A group with fewer than 100 usable rows
#' is noted, since invariance tests are weak there, and a fit that fails to
#' converge or is inadmissible ends the test with the reason.
#'
#' @inheritParams sframe_fit_cfa
#' @param group The response column that defines the groups.
#' @param thresholds Optional named list with `delta_cfi`.
#'
#' @return An `sframe_invariance_result`, the shared model result.
#'   `measurement` holds `levels` (1 row per level fitted, with its fit
#'   indices), `comparisons` (each level against the one before), `groups`
#'   (the usable rows per group) and `highest` (the highest level that held).
#' @references Cheung, G. W., & Rensvold, R. B. (2002). Evaluating
#'   goodness-of-fit indexes for testing measurement invariance.
#'   *Structural Equation Modeling, 9*(2), 233-255.
#'   \doi{10.1207/S15328007SEM0902_5}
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
#' demo$responses$half <- rep(c("first", "second"), length.out = nrow(demo$responses))
#' inv <- sframe_invariance(demo$responses, demo$instrument, m, group = "half")
#' inv$measurement$comparisons
sframe_invariance <- function(data, instrument, model, group,
                              estimator = NULL,
                              missing = c("listwise", "fiml"),
                              ordered = FALSE,
                              thresholds = NULL,
                              residual_covariances = NULL) {
  sframe_check_instrument(instrument)
  missing <- rlang::arg_match(missing)
  sframe_require_lavaan("to test measurement invariance")
  model <- sframe_fit_model_list(instrument, model)
  if (!(model$type %||% "") %in% c("cfa", "cb_sem")) {
    sframe_abort_validation(sprintf(
      "Measurement invariance is tested on a CFA or CB-SEM model, and model '%s' is of type '%s'.",
      model$id %||% "", model$type %||% ""))
  }
  if (!is.character(group) || length(group) != 1 || !group %in% names(data)) {
    sframe_abort_validation(sprintf("The responses have no column '%s' to define the groups.",
                                    paste(group, collapse = ", ")))
  }
  g_raw <- data[[group]]
  has_group <- !is.na(g_raw) & nzchar(trimws(as.character(g_raw)))
  data <- data[has_group, , drop = FALSE]
  meas <- model
  meas$type <- "cfa"
  meas$structural <- list()
  declared <- !is.null(estimator)
  est <- sframe_lavaan_estimator(estimator, ordered, missing)
  th <- sframe_model_thresholds("invariance", thresholds)
  md <- sframe_model_data(instrument, data, meas, missing = missing, ordered = ordered)
  grp <- as.character(data[[group]][md$rows])
  counts <- table(grp)
  counts <- counts[counts > 0]
  if (length(counts) < 2) {
    sframe_abort_validation(sprintf(
      "Column '%s' has %d group with usable rows. Invariance needs at least 2.", group, length(counts)))
  }
  notes <- md$notes
  risks <- sframe_model_risks(md, meas, "cfa", instrument)
  small <- names(counts)[counts < 100]
  if (length(small)) {
    notes <- c(notes, sprintf(
      "%s %s fewer than 100 usable rows (%s), so the tests have little power to detect a difference.",
      paste0("Group '", small, "'", collapse = ", "), if (length(small) == 1) "has" else "have",
      paste(as.integer(counts[small]), collapse = ", ")))
  }
  syntax <- c(sframe_lavaan_measurement_syntax(md, meas),
              sframe_lavaan_residual_syntax(residual_covariances, md))
  md_g <- md
  md_g$data$.sframe_group <- grp
  scalar_eq <- if (isTRUE(ordered)) c("loadings", "thresholds") else c("loadings", "intercepts")
  specs <- list(configural = character(0), metric = "loadings", scalar = scalar_eq)
  fits <- list()
  rows <- list()
  comps <- list()
  error <- NULL
  status <- "ok"
  warnings <- character(0)
  for (lvl in names(specs)) {
    run <- sframe_lavaan_run(lavaan::cfa, syntax, md_g, est, group = ".sframe_group",
                             group.equal = specs[[lvl]])
    warnings <- c(warnings, run$warnings)
    if (run$status != "ok") {
      if (lvl == "configural") {
        status <- run$status
        error <- paste("Configural model:", run$error)
      } else {
        notes <- c(notes, sprintf("The %s model could not be read (%s), so the test stops at the %s level.",
                                  lvl, run$error, names(specs)[match(lvl, names(specs)) - 1]))
      }
      break
    }
    fits[[lvl]] <- run$fit
    g <- sframe_lavaan_global_fit(run$fit, est)
    rows[[lvl]] <- data.frame(level = lvl, chisq = g$chisq, df = g$df, p = g$p, cfi = g$cfi,
                              tli = g$tli, rmsea = g$rmsea, srmr = g$srmr, stringsAsFactors = FALSE)
    if (lvl != "configural") {
      prev <- names(fits)[length(fits) - 1]
      lrt <- tryCatch(suppressWarnings(lavaan::lavTestLRT(fits[[prev]], run$fit)), error = function(e) NULL)
      d_chi <- if (!is.null(lrt)) lrt[2, "Chisq diff"] else NA_real_
      d_df <- if (!is.null(lrt)) as.integer(lrt[2, "Df diff"]) else NA_integer_
      d_p <- if (!is.null(lrt)) lrt[2, "Pr(>Chisq)"] else NA_real_
      d_cfi <- rows[[prev]]$cfi - g$cfi
      comps[[lvl]] <- data.frame(comparison = paste(lvl, "against", prev), delta_chisq = d_chi,
                                 delta_df = d_df, p = d_p, delta_cfi = d_cfi,
                                 holds = !is.na(d_cfi) && d_cfi <= th$delta_cfi$value,
                                 stringsAsFactors = FALSE)
      if (!comps[[lvl]]$holds) break
    }
  }
  data_summary <- sframe_model_data_summary(md)
  estimation <- list(estimator = est,
                     estimator_reason = sframe_lavaan_estimator_reason(est, ordered, declared),
                     engine = paste0("lavaan ", utils::packageVersion("lavaan")),
                     syntax = paste(syntax, collapse = "\n"), group = group)
  if (status != "ok") {
    return(sframe_new_model_result(
      "invariance", model_id = model$id, status = status, estimation = estimation,
      data = data_summary, diagnostics = list(error = error, warnings = unique(warnings), notes = notes)))
  }
  levels_tab <- do.call(rbind, rows)
  rownames(levels_tab) <- NULL
  comp_tab <- if (length(comps)) do.call(rbind, comps) else NULL
  if (!is.null(comp_tab)) rownames(comp_tab) <- NULL
  # The highest level reached without a failure on the way.
  highest <- "configural"
  for (lvl in c("metric", "scalar")) {
    if (!is.null(comp_tab) && any(comp_tab$comparison == paste(lvl, "against", if (lvl == "metric") "configural" else "metric") & comp_tab$holds)) {
      highest <- lvl
    } else break
  }
  checks <- if (!is.null(comp_tab)) do.call(rbind, lapply(seq_len(nrow(comp_tab)), function(i)
    sframe_model_check_row("delta_cfi", comp_tab$comparison[i], comp_tab$delta_cfi[i], th$delta_cfi)))
  word <- c(configural = "configural invariance (the same structure in every group)",
            metric = "metric invariance (equal loadings)",
            scalar = "scalar invariance (equal loadings and intercepts)")
  apa <- sprintf("Across %d groups of %s, the measurement model reached %s. %s",
                 length(counts), group, word[[highest]],
                 if (!is.null(comp_tab)) paste(vapply(seq_len(nrow(comp_tab)), function(i)
                   sprintf("The %s comparison gave a drop in CFI of %s against a limit of %s.",
                           comp_tab$comparison[i], formatC(comp_tab$delta_cfi[i], digits = 3, format = "f"),
                           format(th$delta_cfi$value)), character(1)), collapse = " ") else "")
  sframe_new_model_result(
    "invariance", model_id = model$id, status = "ok", estimation = estimation,
    data = data_summary, checks = checks,
    measurement = list(levels = levels_tab, comparisons = comp_tab,
                       groups = data.frame(group = names(counts), n = as.integer(counts),
                                           stringsAsFactors = FALSE),
                       highest = highest),
    diagnostics = list(warnings = unique(warnings), notes = notes, risks = risks),
    apa = trimws(apa),
    fit = fits)
}

#' Diagnose common method variance
#'
#' Two screening checks for variance that comes from the method of
#' measurement in place of the constructs. The first is the share of
#' variance in all the model's indicators that the first unrotated principal
#' component explains, often called Harman's single factor test: a share of
#' .50 or more points to a single source dominating the answers. The second
#' is the full collinearity test of Kock (2015): each construct's mean score
#' is regressed on all the others, and a variance inflation factor of 3.3 or
#' more points to common method bias. Both thresholds can be declared.
#'
#' Both are screens, and a clean result leaves method variance possible. A
#' procedural remedy in the questionnaire design does more than either.
#'
#' Data come through [sframe_model_data()], with rows that answer every
#' indicator. Base R only.
#'
#' @param data A response data frame.
#' @param instrument An `sframe` object.
#' @param model An [sframe_model_spec()] of any type with constructs, or its
#'   id in `instrument`.
#' @param thresholds Optional named list: `first_factor` (.50) and `vif`
#'   (3.3).
#'
#' @return An `sframe_cmv_result`, the shared model result. `measurement`
#'   holds `first_factor` (the share explained) and `vif` (1 row per
#'   construct).
#' @references Kock, N. (2015). Common method bias in PLS-SEM: A full
#'   collinearity assessment approach. *International Journal of
#'   e-Collaboration, 11*(4), 1-10. \doi{10.4018/ijec.2015100101}
#' @export
#' @family Models and syntax functions
#' @examples
#' demo <- sframe_demo("sem_pls")
#' m <- sframe_model_spec(
#'   "cfa1", type = "cfa",
#'   constructs = list(
#'     sframe_construct("cq", items = c("cq_1", "cq_2", "cq_3")),
#'     sframe_construct("sa", items = c("sa_1", "sa_2", "sa_3"))
#'   )
#' )
#' sframe_cmv_diagnostics(demo$responses, demo$instrument, m)
sframe_cmv_diagnostics <- function(data, instrument, model, thresholds = NULL) {
  sframe_check_instrument(instrument)
  model <- sframe_fit_model_list(instrument, model)
  th <- sframe_model_thresholds("cmv", thresholds)
  md <- sframe_model_data(instrument, data, model, missing = "listwise")
  x <- sframe_model_numeric_data(md)
  share <- {
    ev <- eigen(stats::cor(x), symmetric = TRUE, only.values = TRUE)$values
    ev[1] / sum(ev)
  }
  scores <- as.data.frame(lapply(md$indicators, function(cols) rowMeans(x[, cols, drop = FALSE])),
                          check.names = FALSE)
  vif <- if (ncol(scores) >= 2) {
    vapply(names(scores), function(id) {
      others <- setdiff(names(scores), id)
      r2 <- summary(stats::lm(scores[[id]] ~ ., data = scores[, others, drop = FALSE]))$r.squared
      1 / (1 - r2)
    }, numeric(1))
  } else stats::setNames(NA_real_, names(scores))
  vif_tab <- data.frame(construct = names(vif), vif = unname(vif), stringsAsFactors = FALSE)
  checks <- rbind(
    sframe_model_check_row("first_factor", "", share, th$first_factor),
    do.call(rbind, lapply(seq_len(nrow(vif_tab)), function(i)
      sframe_model_check_row("vif", vif_tab$construct[i], vif_tab$vif[i], th$vif))))
  notes <- md$notes
  if (ncol(scores) < 2) notes <- c(notes, "The full collinearity test needs at least 2 constructs.")
  apa <- sprintf("The first unrotated component explained %s%% of the variance in %d indicators. Full collinearity VIFs ranged from %s to %s (Kock, 2015).",
                 formatC(100 * share, digits = 1, format = "f"), ncol(x),
                 formatC(min(vif, na.rm = TRUE), digits = 2, format = "f"),
                 formatC(max(vif, na.rm = TRUE), digits = 2, format = "f"))
  if (ncol(scores) < 2) {
    apa <- sprintf("The first unrotated component explained %s%% of the variance in %d indicators.",
                   formatC(100 * share, digits = 1, format = "f"), ncol(x))
  }
  sframe_new_model_result(
    "cmv", model_id = model$id, status = "ok",
    estimation = list(method = "first unrotated principal component and full collinearity VIF"),
    data = sframe_model_data_summary(md), checks = checks,
    measurement = list(first_factor = share, vif = vif_tab),
    diagnostics = list(notes = notes),
    apa = apa)
}
