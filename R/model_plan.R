# R/model_plan.R

# The plan methods of the model families: pca, efa, cfa_fit, sem_fit,
# pls_sem_fit, invariance and cmv. Each runs the family's fitting function
# and turns its model result into a plan result: 1 main table, the family's
# other tables as supplements, the checks against the declared thresholds,
# and the sentence. Every renderer reads those fields, so the model decides
# what a report shows and no renderer of its own is needed.

.sframe_model_methods <- c("pca", "efa", "cfa_fit", "sem_fit", "pls_sem_fit", "invariance", "cmv")

# A table with its headings and number kinds declared for the APA layer.
sframe_model_table <- function(x, labels = NULL, bounded = NULL, unbounded = NULL, kinds = NULL,
                               groups = NULL) {
  if (!is.data.frame(x) || !nrow(x)) return(NULL)
  rownames(x) <- NULL
  attr(x, "sframe_format") <- list(labels = labels, bounded = bounded, unbounded = unbounded,
                                   kinds = kinds, groups = groups)
  x
}

sframe_model_rule_text <- function(rule, value) {
  sym <- c(">=" = "\u2265", ">" = ">", "<=" = "\u2264", "<" = "<")[[rule]]
  num <- formatC(value, digits = if (abs(value) < 1) 2 else 1, format = "f")
  if (abs(value) < 1) num <- sub("^0", "", sub("^-0", "-", num))
  paste(sym, num)
}

# The checks of a result as a table: what was checked, its value, the
# declared cutoff and whether the value met it.
sframe_model_checks_table <- function(checks) {
  if (!is.data.frame(checks) || !nrow(checks)) return(NULL)
  out <- data.frame(
    Check = checks$check,
    Target = checks$target,
    Value = checks$value,
    Cutoff = mapply(sframe_model_rule_text, checks$rule, checks$threshold),
    Result = checks$status,
    stringsAsFactors = FALSE)
  if (all(!nzchar(out$Target))) out$Target <- NULL
  sframe_model_table(out, kinds = c(Cutoff = "text"))
}

sframe_model_supplement <- function(table, caption, note = NULL) {
  if (is.null(table)) return(NULL)
  list(table = table, caption = caption, note = note)
}

# A correlation-like matrix as a lower-triangle table.
sframe_model_matrix_table <- function(m, first = "Construct", digits_bounded = TRUE) {
  if (is.null(m)) return(NULL)
  m <- as.matrix(m)
  m[upper.tri(m)] <- NA
  out <- data.frame(first = rownames(m), m, check.names = FALSE, stringsAsFactors = FALSE)
  names(out)[1] <- first
  sframe_model_table(out, bounded = if (digits_bounded) colnames(m), unbounded = if (!digits_bounded) colnames(m),
                     labels = stats::setNames(vapply(colnames(m), htmltools_escape, ""), colnames(m)))
}

# Global fit as 1 row, each index in a column of its own, so each column
# holds 1 kind of number. The cutoffs and whether each was met are in the
# checks table.
sframe_model_fit_rows <- function(g, checks = NULL) {
  sframe_model_table(data.frame(chi2 = g$chisq, df = as.integer(g$df), p = g$p, CFI = g$cfi,
                                TLI = g$tli, RMSEA = g$rmsea, `RMSEA LL` = g$rmsea_lower,
                                `RMSEA UL` = g$rmsea_upper, SRMR = g$srmr, check.names = FALSE),
                     labels = c(`RMSEA LL` = "<em>LL</em>", `RMSEA UL` = "<em>UL</em>"),
                     bounded = c("CFI", "RMSEA", "RMSEA LL", "RMSEA UL", "SRMR"), unbounded = "TLI",
                     groups = list(`RMSEA 90% CI` = c("RMSEA LL", "RMSEA UL")))
}

sframe_model_loading_table <- function(ld) {
  out <- data.frame(Construct = ld$construct, Item = ld$column, B = ld$estimate,
                    Loading = ld$loading, SE = ld$se, ci_low = ld$ci_lower, ci_high = ld$ci_upper,
                    p = ld$p, stringsAsFactors = FALSE)
  sframe_model_table(out, labels = c(Loading = "\u03b2"), bounded = "Loading")
}

sframe_model_reliability_table <- function(rel) {
  out <- data.frame(Construct = rel$construct, Indicators = as.integer(rel$n_indicators),
                    alpha = rel$alpha, `Composite reliability` = rel$composite_reliability,
                    AVE = rel$ave, check.names = FALSE, stringsAsFactors = FALSE)
  sframe_model_table(out, bounded = c("alpha", "Composite reliability", "AVE"),
                     labels = c(alpha = "\u03b1"))
}

# The plan result of a model result: the main table, the supplements, the
# checks and the sentence. A result that is not usable carries its reason as
# the error, and no table.
sframe_model_block_result <- function(res, test, instrument = NULL) {
  base <- list(test = test, model_id = res$model_id, family = res$family,
               status = res$status, n = res$data$n_used, n_total = res$data$n_total,
               estimation = sframe_plain(res$estimation[setdiff(names(res$estimation), "syntax")]),
               notes = res$diagnostics$notes, warnings = res$diagnostics$warnings,
               risks = res$diagnostics$risks)
  # A risky model choice is said beside the result in every renderer, which
  # shows a block's advisory, and Studio lists it under the result line.
  if (length(base$risks)) base$advisory <- paste(paste("Warning:", base$risks), collapse = " ")
  if (!identical(res$status, "ok")) {
    base$error <- res$diagnostics$error %||% "The model could not be estimated."
    return(sframe_set_runtime(base, "model", res))
  }
  m <- res$measurement
  s <- res$structural
  checks_tab <- sframe_model_checks_table(res$checks)
  tables <- list()
  main <- NULL
  add <- function(tab, caption, note = NULL) {
    sup <- sframe_model_supplement(tab, caption, note)
    if (!is.null(sup)) tables[[length(tables) + 1]] <<- sup
  }
  switch(res$family,
    pca = {
      ev <- m$eigenvalues
      main <- sframe_model_table(data.frame(
        Component = ev$component, Eigenvalue = ev$eigenvalue, `Variance %` = 100 * ev$proportion,
        `Cumulative %` = 100 * ev$cumulative, `Random data mean` = ev$random_mean,
        Retained = ifelse(ev$retained, "Yes", "No"), check.names = FALSE, stringsAsFactors = FALSE))
      L <- m$loadings
      pcs <- grep("^PC[0-9]+$", names(L), value = TRUE)
      add(sframe_model_table(L[, c("item", pcs)], labels = c(item = "Item"), bounded = pcs),
          "Component loadings")
      add(sframe_model_table(data.frame(KMO = m$suitability$kmo, chi2 = m$suitability$bartlett$chisq,
                                        df = m$suitability$bartlett$df, p = m$suitability$bartlett$p)),
          "Suitability: KMO and Bartlett's test of sphericity")
    },
    efa = {
      P <- m$pattern
      fs <- grep("^F[0-9]+$", names(P), value = TRUE)
      tab <- P[, c("item", fs)]
      tab$Communality <- m$communalities$communality
      tab$Uniqueness <- m$communalities$uniqueness
      main <- sframe_model_table(tab, labels = c(item = "Item"), bounded = c(fs, "Communality", "Uniqueness"))
      if (!is.null(m$structure)) {
        S <- m$structure
        add(sframe_model_table(S[, c("item", fs)], labels = c(item = "Item"), bounded = fs),
            "Structure matrix")
      }
      add(sframe_model_matrix_table(m$factor_correlations, "Factor"), "Factor correlations")
      ev <- m$factor_evidence
      add(sframe_model_table(data.frame(Factor = as.integer(ev$factor), Eigenvalue = ev$eigenvalue,
                                        `Common-factor eigenvalue` = ev$fa_eigenvalue,
                                        `Random data mean` = ev$random_mean, MAP = ev$map,
                                        check.names = FALSE), unbounded = "MAP"),
          "Evidence on the number of factors")
      add(sframe_model_table(data.frame(KMO = m$suitability$kmo, chi2 = m$suitability$bartlett$chisq,
                                        df = m$suitability$bartlett$df, p = m$suitability$bartlett$p)),
          "Suitability: KMO and Bartlett's test of sphericity")
    },
    cfa = {
      main <- sframe_model_fit_rows(m$fit, res$checks)
      add(sframe_model_loading_table(m$loadings), "Standardised loadings")
      add(sframe_model_reliability_table(m$reliability), "Reliability and convergent validity")
      add(sframe_model_matrix_table(m$htmt, digits_bounded = FALSE), "Discriminant validity: HTMT")
      add(sframe_model_matrix_table(m$fornell_larcker), "Fornell-Larcker: square root of AVE on the diagonal, latent correlations below")
      sframe_model_hoc_tables(m$higher_order, add)
    },
    cb_sem = {
      p <- s$paths
      main <- sframe_model_table(data.frame(From = p$from, To = p$to, B = p$estimate, SE = p$se,
                                            ci_low = p$ci_lower, ci_high = p$ci_upper, p = p$p,
                                            Beta = p$std_estimate, stringsAsFactors = FALSE),
                                 labels = c(Beta = "\u03b2"), unbounded = "Beta")
      add(sframe_model_table(data.frame(Construct = s$r_squared$construct, r_squared = s$r_squared$r_squared)),
          "Variance explained in each endogenous construct")
      if (is.data.frame(s$indirect)) {
        ind <- s$indirect
        lk <- sframe_label_lookup(instrument)
        nm <- function(id) if (length(lk) && !is.na(lk[id])) unname(lk[id]) else id
        default <- paste(ind$from, ind$through, ind$to, sep = " -> ")
        ind$effect <- ifelse(ind$effect == default, vapply(seq_len(nrow(ind)), function(i)
          paste(vapply(c(ind$from[i], strsplit(ind$through[i], ", ")[[1]], ind$to[i]), nm, ""),
                collapse = " \u2192 "), ""), ind$effect)
        add(sframe_model_table(data.frame(Effect = ind$effect, Estimate = ind$estimate,
                                          ci_low = ind$ci_lower, ci_high = ind$ci_upper,
                                          stringsAsFactors = FALSE)),
            "Indirect effects", note = if (!is.null(s$bootstrap)) sprintf(
              "Percentile bootstrap intervals from %s resamples, seed %d.",
              format(s$bootstrap$bootstrap, big.mark = ","), s$bootstrap$seed))
      }
      add(sframe_model_fit_rows(s$fit, res$checks[res$checks$step == "structural", ]), "Global fit of the full model")
      add(sframe_model_fit_rows(m$fit, res$checks[res$checks$step == "measurement", ]), "Global fit of the measurement model")
      add(sframe_model_loading_table(m$loadings), "Measurement model loadings")
      add(sframe_model_reliability_table(m$reliability), "Reliability and convergent validity")
      add(sframe_model_matrix_table(m$htmt, digits_bounded = FALSE), "Discriminant validity: HTMT")
      sframe_model_hoc_tables(m$higher_order, add)
    },
    pls_sem = {
      p <- s$paths
      main <- sframe_model_table(data.frame(From = p$from, To = p$to, Beta = p$estimate,
                                            ci_low = p$ci_lower %||% NA_real_, ci_high = p$ci_upper %||% NA_real_,
                                            p = p$p %||% NA_real_, f2 = p$f_squared, stringsAsFactors = FALSE),
                                 labels = c(Beta = "\u03b2", f2 = "<em>f</em>\u00b2"), unbounded = c("Beta", "f2"))
      ld <- m$loadings
      add(sframe_model_table(data.frame(Construct = ld$construct, Mode = ld$mode, Item = ld$column,
                                        Loading = ld$loading, Weight = ld$weight,
                                        `Weight p` = ld$weight_p %||% NA_real_,
                                        check.names = FALSE, stringsAsFactors = FALSE),
                             unbounded = "Weight", kinds = c(`Weight p` = "p")),
          "Outer loadings and weights")
      rel <- m$reliability[!is.na(m$reliability$ave), , drop = FALSE]
      add(sframe_model_table(data.frame(Construct = rel$construct, alpha = rel$alpha, rho_A = rel$rho_a,
                                        rho_C = rel$rho_c, AVE = rel$ave, stringsAsFactors = FALSE),
                             labels = c(alpha = "\u03b1", rho_A = "\u03c1<sub>A</sub>", rho_C = "\u03c1<sub>C</sub>"),
                             bounded = c("alpha", "rho_C", "AVE"), unbounded = "rho_A"),
          "Reliability and convergent validity, reflective and composite constructs")
      add(sframe_model_matrix_table(m$htmt, digits_bounded = FALSE), "Discriminant validity: HTMT")
      if (is.data.frame(m$indicator_vif)) {
        add(sframe_model_table(data.frame(Construct = m$indicator_vif$construct, Item = m$indicator_vif$column,
                                          VIF = m$indicator_vif$vif, stringsAsFactors = FALSE)),
            "Collinearity of formative indicators")
      }
      add(sframe_model_table(data.frame(Construct = s$r_squared$construct, r_squared = s$r_squared$r_squared,
                                        adj_r2 = s$r_squared$adj_r_squared)),
          "Variance explained in each endogenous construct")
      add(sframe_model_table(data.frame(From = s$inner_vif$from, To = s$inner_vif$to, VIF = s$inner_vif$vif,
                                        stringsAsFactors = FALSE)), "Collinearity among predictor constructs")
      if (is.data.frame(s$prediction)) {
        pr <- s$prediction
        add(sframe_model_table(data.frame(Item = pr$column, `PLS RMSE` = pr$pls_rmse, `LM RMSE` = pr$lm_rmse,
                                          `PLS MAE` = pr$pls_mae, `LM MAE` = pr$lm_mae,
                                          check.names = FALSE, stringsAsFactors = FALSE)),
            "Out-of-sample prediction (PLSpredict) against a linear model benchmark",
            note = "An indicator whose PLS error is below the linear model's is predicted better by the PLS model.")
      }
    },
    invariance = {
      lv <- m$levels
      main <- sframe_model_table(data.frame(Level = lv$level, chi2 = lv$chisq, df = lv$df, p = lv$p,
                                            CFI = lv$cfi, TLI = lv$tli, RMSEA = lv$rmsea, SRMR = lv$srmr,
                                            stringsAsFactors = FALSE),
                                 bounded = c("CFI", "RMSEA", "SRMR"), unbounded = "TLI")
      if (is.data.frame(m$comparisons)) {
        cp <- m$comparisons
        add(sframe_model_table(data.frame(Comparison = cp$comparison, `Chi-square difference` = cp$delta_chisq,
                                          df = cp$delta_df, p = cp$p, `Drop in CFI` = cp$delta_cfi,
                                          Holds = ifelse(cp$holds, "Yes", "No"),
                                          check.names = FALSE, stringsAsFactors = FALSE)),
            "Each level against the one before")
      }
      add(sframe_model_table(data.frame(Group = m$groups$group, n = m$groups$n, stringsAsFactors = FALSE)),
          "Usable rows per group")
    },
    cmv = {
      main <- checks_tab
      checks_tab <- NULL
    }
  )
  if (!is.null(checks_tab)) add(checks_tab, "Checks against the declared thresholds")
  # The method and the fit's notes go under the main table, where a reader
  # meets them first.
  method_note <- switch(res$family,
    pls_sem = paste("Reflective and composite constructs are estimated as mode A composites,",
                    "without the consistent PLS (PLSc) correction, and formative constructs",
                    "with mode B weights."),
    cfa = , cb_sem = , invariance = if (!is.null(res$estimation$estimator))
      paste0("Estimator: ", res$estimation$estimator, "."),
    NULL)
  general <- c(method_note, res$diagnostics$notes)
  general <- general[!is.na(general) & nzchar(general)]
  if (!is.null(main) && length(general)) {
    fmt <- attr(main, "sframe_format") %||% list()
    fmt$notes <- list(general = paste(general, collapse = " "))
    attr(main, "sframe_format") <- fmt
  }
  # Items and constructs by their labels, in every table and the sentence.
  lookup <- sframe_model_label_lookup(instrument)
  if (length(lookup)) {
    main <- sframe_model_humanize(main, lookup)
    tables <- lapply(tables, function(sup) {
      sup$table <- sframe_model_humanize(sup$table, lookup)
      # A check names its target as "construct: item" or "construct, construct",
      # so each id in it is read as its label too.
      if (is.data.frame(sup$table) && "Target" %in% names(sup$table)) {
        sup$table$Target <- sframe_model_label_ids(sup$table$Target, lookup)
      }
      sup
    })
  }
  apa <- paste(res$apa, collapse = " ")
  ids <- names(lookup)[names(lookup) %in% sframe_model_construct_ids(res)]
  for (id in ids[order(-nchar(ids))]) {
    apa <- gsub(paste0("(?<![A-Za-z0-9_])", id, "(?![A-Za-z0-9_])"), lookup[[id]], apa, perl = TRUE)
  }
  base$apa <- apa
  base$table <- main
  base$tables <- tables
  base$checks <- sframe_plain(res$checks)
  base$checks_met <- !any(res$checks$status == "missed")
  base$counts <- sframe_model_block_counts(res)
  sframe_set_runtime(base, "model", res)
}

# The options a model block may declare, in the form each fitting function
# takes them.
sframe_model_block_options <- function(options, names) {
  out <- options[intersect(names(options %||% list()), names)]
  if (!is.null(out$residual_covariances)) {
    out$residual_covariances <- lapply(out$residual_covariances, function(cv) {
      if (inherits(cv, "sf_covariance")) cv else sframe_covariance(cv$from %||% cv[[1]], cv$to %||% cv[[2]])
    })
  }
  if (!is.null(out$thresholds)) out$thresholds <- as.list(out$thresholds)
  # SurveyBuilder and SurveyStudio store a choice as text.
  for (nm in intersect(names(out), c("ordered", "predict", "scores"))) {
    v <- out[[nm]]
    if (is.character(v)) out[[nm]] <- identical(tolower(v[1]), "true")
  }
  for (nm in intersect(names(out), c("bootstrap", "folds", "mi_minimum", "nfactors", "ncomponents"))) {
    v <- suppressWarnings(as.numeric(out[[nm]]))
    if (length(v) == 1 && !is.na(v)) out[[nm]] <- v else out[[nm]] <- NULL
  }
  for (nm in intersect(names(out), c("estimator", "missing", "retention", "rotation", "extraction", "inner_weights"))) {
    if (!nzchar(as.character(out[[nm]])[1] %||% "") || identical(out[[nm]], "auto")) out[[nm]] <- NULL
  }
  out
}

# Run 1 model block of an analysis plan.
sframe_run_model_block <- function(method, data, instrument, roles, options, block_id) {
  options <- options %||% list()
  model_id <- sframe_role_values(roles, "model", "")[1]
  needs_model <- method %in% c("cfa_fit", "sem_fit", "pls_sem_fit", "invariance", "cmv")
  if (needs_model && !nzchar(model_id %||% "")) {
    return(list(test = method, error = "This block needs a model role naming a model saved in the questionnaire."))
  }
  seed <- sframe_block_seed(options[["seed"]] %||% 1L, block_id)
  res <- tryCatch(switch(method,
    pca = do.call(sframe_pca, c(list(data = data, instrument = instrument,
      items = sframe_role_values(roles, c("items", "variables")),
      scales = sframe_role_values(roles, "scales", NULL), seed = seed),
      sframe_model_block_options(options, c("ncomponents", "retention", "rotation", "scores", "thresholds")))),
    efa = do.call(sframe_efa, c(list(data = data, instrument = instrument,
      items = sframe_role_values(roles, c("items", "variables")),
      scales = sframe_role_values(roles, "scales", NULL), seed = seed),
      sframe_model_block_options(options, c("nfactors", "retention", "extraction", "rotation", "thresholds")))),
    cfa_fit = do.call(sframe_fit_cfa, c(list(data = data, instrument = instrument, model = model_id),
      sframe_model_block_options(options, c("estimator", "missing", "ordered", "thresholds",
                                            "residual_covariances", "mi_minimum")))),
    sem_fit = do.call(sframe_fit_sem, c(list(data = data, instrument = instrument, model = model_id,
      seed = seed),
      sframe_model_block_options(options, c("estimator", "missing", "ordered", "thresholds",
                                            "residual_covariances", "bootstrap", "mi_minimum")))),
    pls_sem_fit = do.call(sframe_fit_pls, c(list(data = data, instrument = instrument, model = model_id,
      seed = seed),
      sframe_model_block_options(options, c("missing", "inner_weights", "bootstrap", "predict",
                                            "folds", "thresholds")))),
    invariance = {
      group <- sframe_role_values(roles, "group", "")[1]
      if (!nzchar(group %||% "")) stop("An invariance block needs a group role naming the column that defines the groups.")
      do.call(sframe_invariance, c(list(data = data, instrument = instrument, model = model_id,
        group = group),
        sframe_model_block_options(options, c("estimator", "missing", "ordered", "thresholds",
                                              "residual_covariances"))))
    },
    cmv = do.call(sframe_cmv_diagnostics, c(list(data = data, instrument = instrument, model = model_id),
      sframe_model_block_options(options, "thresholds")))
  ), error = function(e) e)
  if (inherits(res, "error")) {
    msg <- conditionMessage(res)
    # A missing optional package reads as rlang's install message.
    return(list(test = method, error = sub("\n.*$", "", msg)))
  }
  sframe_model_block_result(res, method, instrument)
}

#' The tables a plan result carries beside its main table
#'
#' Every report engine and SurveyStudio draw a result's main table, then each
#' supplementary table it carries, under its own caption: a method's second
#' table (a cross-tab's percentages, a moderation's simple slopes), and for a
#' model block the family's
#' other tables (loadings, reliability, discriminant validity, fit and the
#' checks against the declared thresholds).
#'
#' @param result 1 element of [run_analysis_plan()]'s results.
#' @return A list of supplements, each a list with `table`, `caption` and
#'   `note`, empty for a result with a single table.
#' @export
#' @examples
#' d <- sframe_demo("two_group")
#' res <- run_analysis_plan(d$responses, d$instrument)
#' # How many tables each result carries beside its main table
#' lengths(lapply(res, sframe_result_supplements))
#' @family Report functions
sframe_result_supplements <- function(result) {
  if (!is.list(result)) return(list())
  out <- list()
  one <- tryCatch(sframe_result_supplement(result), error = function(e) NULL)
  if (!is.null(one)) out[[1]] <- one
  for (sup in result$tables %||% list()) {
    if (is.list(sup) && is.data.frame(sup$table) && nrow(sup$table) > 0) out[[length(out) + 1]] <- sup
  }
  out
}

# Charts for the model blocks. They are drawn from the plan result's model,
# so the chart and the table show the same numbers.

# Eigenvalues beside the mean eigenvalues of random data, for PCA and EFA.
sframe_plot_model_scree <- function(result, palette = "web") {
  rlang::check_installed("ggplot2", reason = "to draw a scree plot.")
  res <- sframe_runtime(result, "model")
  if (is.null(res) || !identical(res$status, "ok")) return(NULL)
  brand <- sframe_brand(palette)
  if (identical(res$family, "pca")) {
    ev <- res$measurement$eigenvalues
    obs <- ev$eigenvalue
    sim <- ev$random_mean
    unit <- "Component"
  } else {
    ev <- res$measurement$factor_evidence
    obs <- ev$fa_eigenvalue
    sim <- ev$random_mean
    unit <- "Factor"
  }
  k <- res$measurement$retention$retained
  n <- length(obs)
  df <- data.frame(x = rep(seq_len(n), 2), value = c(obs, sim),
                   series = rep(c("These data", "Random data, mean"), each = n))
  df <- df[!is.na(df$value), , drop = FALSE]
  ggplot2::ggplot(df, ggplot2::aes(x = .data$x, y = .data$value, colour = .data$series)) +
    ggplot2::geom_vline(xintercept = k + 0.5, colour = brand$muted, linetype = "dotted") +
    ggplot2::geom_line(linewidth = 0.7) +
    ggplot2::geom_point(size = 2) +
    ggplot2::scale_colour_manual(values = c("These data" = brand$teal, "Random data, mean" = brand$muted)) +
    ggplot2::scale_x_continuous(breaks = seq_len(n)) +
    ggplot2::labs(title = "Scree plot", subtitle = sprintf("%d retained", k),
                  x = unit, y = "Eigenvalue", colour = NULL) +
    theme_surveyframe(palette = palette)
}

# Each indicator's loading, grouped by construct, with the declared floor.
sframe_plot_model_loadings <- function(result, palette = "web") {
  rlang::check_installed("ggplot2", reason = "to draw a loadings chart.")
  res <- sframe_runtime(result, "model")
  if (is.null(res) || !identical(res$status, "ok")) return(NULL)
  brand <- sframe_brand(palette)
  th <- res$checks[res$checks$check %in% c("Standardised loading", "Outer loading", "Primary loading"), ,
                   drop = FALSE]
  floor <- if (nrow(th)) th$threshold[1] else NA_real_
  if (identical(res$family, "efa")) {
    P <- res$measurement$pattern
    df <- data.frame(item = P$item, construct = P$primary, loading = P$primary_loading,
                     stringsAsFactors = FALSE)
  } else {
    ld <- res$measurement$loadings
    if (identical(res$family, "pls_sem")) ld <- ld[ld$mode %in% c("reflective", "composite"), , drop = FALSE]
    df <- data.frame(item = ld$column, construct = ld$construct, loading = ld$loading,
                     stringsAsFactors = FALSE)
  }
  if (!nrow(df)) return(NULL)
  df$item <- factor(df$item, levels = rev(unique(df$item)))
  df$met <- if (is.na(floor)) "Loading" else ifelse(df$loading >= floor, "At or above the floor", "Below the floor")
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$loading, y = .data$item, colour = .data$met)) +
    ggplot2::geom_segment(ggplot2::aes(x = 0, xend = .data$loading, yend = .data$item), linewidth = 0.6) +
    ggplot2::geom_point(size = 2.4) +
    ggplot2::facet_grid(construct ~ ., scales = "free_y", space = "free_y") +
    ggplot2::scale_colour_manual(values = c("At or above the floor" = brand$teal,
                                            "Below the floor" = brand$accent, Loading = brand$teal)) +
    ggplot2::labs(title = "Loadings by construct", x = "Loading", y = NULL, colour = NULL) +
    theme_surveyframe(palette = palette)
  if (!is.na(floor)) p <- p + ggplot2::geom_vline(xintercept = floor, colour = brand$muted, linetype = "dashed")
  p
}

# Each structural path with its interval.
sframe_plot_model_paths <- function(result, palette = "web") {
  rlang::check_installed("ggplot2", reason = "to draw a path chart.")
  res <- sframe_runtime(result, "model")
  if (is.null(res) || !identical(res$status, "ok")) return(NULL)
  brand <- sframe_brand(palette)
  p <- res$structural$paths
  std <- identical(res$family, "cb_sem")
  df <- data.frame(path = paste(p$from, "\u2192", p$to),
                   est = if (std) p$std_estimate else p$estimate,
                   lo = if (std) p$std_ci_lower else p$ci_lower %||% NA_real_,
                   hi = if (std) p$std_ci_upper else p$ci_upper %||% NA_real_,
                   stringsAsFactors = FALSE)
  df$path <- factor(df$path, levels = rev(df$path))
  g <- ggplot2::ggplot(df, ggplot2::aes(x = .data$est, y = .data$path)) +
    ggplot2::geom_vline(xintercept = 0, colour = brand$muted) +
    ggplot2::geom_point(size = 2.6, colour = brand$teal)
  if (!all(is.na(df$lo))) {
    g <- g + ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$lo, xmax = .data$hi), width = 0.2,
                                    orientation = "y", colour = brand$teal)
  }
  g + ggplot2::labs(title = "Structural paths", subtitle = if (!all(is.na(df$lo))) "With 95% intervals",
                    x = "Standardised coefficient", y = NULL) +
    theme_surveyframe(palette = palette)
}

# A model table with ids replaced by labels, keeping its declared format,
# which names columns, in step with the renamed columns.
sframe_model_humanize <- function(tab, lookup) {
  if (!is.data.frame(tab)) return(tab)
  fmt <- attr(tab, "sframe_format")
  old <- names(tab)
  out <- sframe_humanize_table(tab, lookup)
  new <- names(out)
  if (!is.null(fmt)) {
    rename <- function(v) if (is.null(v)) v else ifelse(v %in% old, new[match(v, old)], v)
    fmt$bounded <- rename(fmt$bounded)
    fmt$unbounded <- rename(fmt$unbounded)
    if (length(fmt$labels)) names(fmt$labels) <- rename(names(fmt$labels))
    if (length(fmt$kinds)) names(fmt$kinds) <- rename(names(fmt$kinds))
    if (length(fmt$groups)) fmt$groups <- lapply(fmt$groups, rename)
    # A renamed matrix column now shows its label, so its old label goes.
    if (length(fmt$labels)) fmt$labels <- fmt$labels[!names(fmt$labels) %in% new[new != old]]
    attr(out, "sframe_format") <- fmt
  }
  out
}

sframe_model_construct_ids <- function(res) {
  ids <- c(res$data$columns$construct, names(res$data$indicators))
  unique(as.character(ids))
}

# The labels of the items, scales and the constructs of every saved model,
# so a table names a construct as the questionnaire does. An item keeps its
# own label where a construct shares its id.
sframe_model_label_lookup <- function(instrument) {
  lookup <- sframe_label_lookup(instrument)
  if (is.null(instrument) || !inherits(instrument, "sframe")) return(lookup)
  for (md in instrument$models %||% list()) {
    for (cn in sframe_model_constructs(md)) {
      id <- as.character(cn$id %||% "")[1]
      lab <- as.character(cn$label %||% "")[1]
      if (nzchar(id) && nzchar(lab) && !id %in% names(lookup)) lookup[[id]] <- lab
    }
  }
  lookup
}

# Each id in a piece of text, as a whole word, read as its label, in 1 pass
# so a label that holds another id is not changed again.
sframe_model_label_ids <- function(text, lookup) {
  text <- as.character(text)
  ids <- names(lookup)[nzchar(names(lookup))]
  if (!length(ids) || !length(text)) return(text)
  esc <- gsub("([][{}()+*^$|\\\\?.])", "\\\\\\1", ids[order(-nchar(ids))])
  pat <- paste0("(?<![A-Za-z0-9_.])(?:", paste(esc, collapse = "|"), ")(?![A-Za-z0-9_])")
  hits <- gregexpr(pat, text, perl = TRUE)
  na <- is.na(text)
  regmatches(text, hits) <- lapply(regmatches(text, hits), function(m) unname(lookup[m]))
  text[na] <- NA_character_
  text
}

# The counts a model block's sentence prints: the indicators analysed, the
# components or factors each retention rule gave, and how many checks of
# each step ran and were missed. Held on the result so every number in the
# sentence is a value the result keeps.
sframe_model_block_counts <- function(res) {
  ind <- unlist(res$data$indicators %||% list(), use.names = FALSE)
  out <- list(indicators = length(unique(ind)))
  ret <- res$measurement$retention
  if (is.list(ret)) out$retention <- ret[setdiff(names(ret), "rule")]
  ck <- res$checks
  if (is.data.frame(ck) && nrow(ck)) {
    step <- if ("step" %in% names(ck)) ck$step else rep("measurement", nrow(ck))
    for (s in unique(step)) {
      out[[paste0(s, "_checks")]] <- sum(step == s)
      out[[paste0(s, "_missed")]] <- sum(step == s & ck$status == "missed")
    }
  }
  out
}
