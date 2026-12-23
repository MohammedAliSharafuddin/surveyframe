# R/sample_size_method.R
# How many respondents a planned method needs, for the Plan dialog's "How many
# respondents?" panel. SurveyStudio sends the method and the expected effect,
# and this answers with sframe_sample_size_plan()'s numbers, or base R's
# power.t.test() for a paired design. A rank test takes the t test's or
# ANOVA's number, enlarged by its asymptotic relative efficiency: 0.955 when
# the data are normal, at least 0.864 whatever their shape (Lehmann, 1975).

sframe_sample_size_for_method <- function(method, effect = NULL, power = 0.80, alpha = 0.05,
                                          groups = 2L, predictors = 1L,
                                          alternative = "two.sided") {
  rank <- method %in% c("mann_whitney", "wilcoxon_pair", "kruskal_wallis")
  base <- switch(method,
    t_test_ind = , mann_whitney = "t_test",
    t_test_pair = , wilcoxon_pair = "paired",
    anova_one = , kruskal_wallis = "anova",
    correlation_pearson = , correlation_spearman = , correlation_kendall = "correlation",
    regression_linear = "regression",
    NULL)
  if (is.null(base)) {
    return(list(supported = FALSE, method = method, message = sframe_sample_size_unsupported(method)))
  }
  effect_name <- switch(base, t_test = "d", paired = "dz", anova = "f", correlation = "r", regression = "f2")
  conventional <- c(d = 0.5, dz = 0.5, f = 0.25, r = 0.30, f2 = 0.15)[[effect_name]]
  assumed <- is.null(effect) || !is.finite(effect)
  if (assumed) effect <- conventional
  # A plan that declares a direction (options$alternative) is sized for a
  # one-sided test. An F test has no direction, so ANOVA and regression keep
  # their size.
  one_sided <- base %in% c("t_test", "paired", "correlation") &&
    isTRUE(alternative %in% c("greater", "less"))
  n <- switch(base,
    paired = ceiling(stats::power.t.test(delta = effect, sd = 1, sig.level = alpha, power = power,
                                         type = "paired",
                                         alternative = if (one_sided) "one.sided" else "two.sided")$n),
    t_test = if (one_sided) {
      2 * ceiling(stats::power.t.test(delta = abs(effect), sd = 1, sig.level = alpha, power = power,
                                      alternative = "one.sided")$n)
    } else {
      sframe_sample_size_plan(type = "t_test", d = effect, alpha = alpha, power = power)$estimated_n
    },
    correlation = if (one_sided) {
      ceiling(((stats::qnorm(1 - alpha) + stats::qnorm(power)) / atanh(abs(effect)))^2 + 3)
    } else {
      sframe_sample_size_plan(type = "correlation", r = effect, alpha = alpha, power = power)$estimated_n
    },
    {
      args <- list(type = base, alpha = alpha, power = power)
      args[[switch(base, t_test = "d", anova = "f", correlation = "r", regression = "f2")]] <- effect
      if (base == "anova") args$groups <- groups
      if (base == "regression") args$predictors <- predictors
      suppressWarnings(do.call(sframe_sample_size_plan, args))$estimated_n
    })
  per_group <- if (base %in% c("t_test", "anova")) ceiling(n / if (base == "t_test") 2 else groups)
  out <- list(supported = TRUE, method = method, effect_name = effect_name, effect = effect,
              assumed = assumed, power = power, alpha = alpha,
              alternative = if (one_sided) alternative else "two.sided", n = as.integer(n),
              per_group = if (!is.null(per_group)) as.integer(per_group))
  unit <- if (base == "paired") "pairs" else "respondents"
  # Power and alpha read as the Plan dialog shows them (.80, .05), f2 as f
  # squared, r with no leading zero and the others with 2 decimals, as the
  # report example sets them.
  shown_name <- if (effect_name == "f2") "f\u00b2" else effect_name
  shown_effect <- if (effect_name == "r") sframe_no_lead_zero(effect) else formatC(effect, digits = 2, format = "f")
  basis <- sprintf("%s = %s, power = %s and %s\u03b1 = %s", shown_name, shown_effect,
                   sframe_no_lead_zero(power), if (one_sided) "one-sided " else "",
                   sframe_no_lead_zero(alpha))
  out$message <- if (rank) {
    normal <- ceiling(n / 0.955); worst <- ceiling(n / 0.864)
    out$n_rank_normal <- as.integer(normal); out$n_rank_any <- as.integer(worst)
    sprintf("%d %s if the data are normal, up to %d otherwise (the %s's %d, divided by the rank test's efficiency, 0.955 or 0.864), for %s.",
            normal, unit, worst, if (base == "paired") "paired t test" else if (base == "anova") "one-way ANOVA" else "t test",
            n, basis)
  } else if (method %in% c("correlation_spearman", "correlation_kendall")) {
    # A rank correlation reuses Pearson's number, and says so.
    sprintf("%d %s for Pearson's r (more for a rank correlation, which is slightly less efficient). %s.",
            n, unit, sub(" and ", ", ", basis, fixed = TRUE))
  } else {
    sprintf("%d %s%s, for %s.", n, unit,
            if (!is.null(per_group)) sprintf(" in total, %d per group", per_group) else "", basis)
  }
  if (assumed) out$message <- paste0(out$message, " The effect is the conventional medium one, a placeholder: enter the effect you expect from a pilot or prior studies.")
  out
}

# The message for a method with no sample-size calculation. A decision
# method's panel size comes from the study design, a descriptive, text or
# syntax method tests nothing, and a significance test without a built-in
# calculation is pointed to G*Power or pwr.
sframe_sample_size_unsupported <- function(method) {
  where <- "Survey settings, under Study."
  decision <- c("ahp", "anp", "dematel", "smart", "waspas", "topsis", "vikor", "moora",
                "promethee", "electre")
  no_test <- c("frequency", "descriptives", "scale_descriptives", "missing_data", "quality",
               "term_freq", "ngram_freq", "term_context", "co_occurrence", "co_occurrence_network",
               "tidy_sentiment", "topic_model_lda", "stm_topics", "quanteda_dfm",
               "cfa_lavaan_syntax", "sem_lavaan_syntax", "seminr_syntax", "pls_sem")
  if (method %in% decision) {
    return(sprintf("The %s needs a panel of expert judges, and the study design sets its size. Enter the planned number in %s",
                   sframe_method_label(method), where))
  }
  if (method %in% no_test) {
    return(paste("This method has no power calculation. Enter the planned size in", where))
  }
  label <- if (identical(method, "crosstab")) {
    "a cross-tabulation with its chi-squared test"
  } else {
    label <- sframe_method_label(method)
    # A possessive name (Fisher's exact test) takes no article.
    if (grepl("'s ", label, fixed = TRUE)) label else paste("the", label)
  }
  sprintf("surveyframe has no built-in sample-size calculation for %s. Use G*Power or the pwr package, and enter the planned size in %s",
          label, where)
}

# A probability with no leading zero and at least two decimals: .80, .05, .005.
sframe_no_lead_zero <- function(x) {
  vapply(x, function(v) sub("^(-?)0[.]", "\\1.", format(v, nsmall = 2)), character(1))
}
