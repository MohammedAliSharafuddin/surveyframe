# R/assumption_checks.R
# The assumption check every inferential plan result carries, and the
# pre-declared alternative it can switch to. A planned test was reported with
# no check of the assumption it rests on, so a Pearson r on skewed data, or a
# t test on 2 groups of 12, read as if nothing were wrong.
#
# The checks are the conditions on the method chooser's charts: a parametric
# test needs roughly normal data and at least 30 per group (n >= 30 on the
# arrows); a chi-squared test needs expected counts of 5 or more; a logistic
# regression needs about 10 events per predictor. A failed check is always
# reported. Only a plan that declares options$if_assumptions_fail before the
# data has its alternative reported in place of the planned test, with the
# planned result kept beside it.

# The alternative each checked method may declare: the "No" arrow of the
# chooser's charts, with role names that carry over unchanged.
sframe_assumption_alternatives <- c(
  t_test_ind = "mann_whitney", t_test_pair = "wilcoxon_pair",
  anova_one = "kruskal_wallis", repeated_anova = "friedman",
  correlation_pearson = "correlation_spearman",
  chi_square = "fisher_exact", crosstab = "fisher_exact",
  regression_logistic_binary = "firth_logistic"
)

# The methods whose results carry an assumption check.
sframe_assumption_checked <- c(names(sframe_assumption_alternatives),
                               "anova_two", "ancova", "regression_linear")

# Normality of 1 sample, by the rule the assumption advisory uses: clearly
# non-normal when Shapiro-Wilk's p is under .001, or under .05 with an
# absolute skewness of 1 or more.
sframe_normality_check <- function(x) {
  x <- x[is.finite(x)]
  n <- length(x)
  if (n < 3 || stats::sd(x) == 0) return(list(n = n, W = NA_real_, p = NA_real_, skew = NA_real_, met = NA))
  sw <- tryCatch(stats::shapiro.test(if (n > 5000) x[seq_len(5000)] else x), error = function(e) NULL)
  skew <- mean((x - mean(x))^3) / stats::sd(x)^3
  p <- if (is.null(sw)) NA_real_ else sw$p.value
  list(n = n, W = if (is.null(sw)) NA_real_ else unname(sw$statistic), p = p, skew = skew,
       met = !(isTRUE(p < 0.001) || (isTRUE(p < 0.05) && abs(skew) >= 1)))
}

# A check row: what was checked, where, its statistic and whether it is met.
sframe_check_row <- function(check, where, statistic, p, met) {
  row <- data.frame(check = check, where = where, statistic = statistic,
                    p = if (is.na(p)) NA_character_ else sframe_p_string(p),
                    met = met, stringsAsFactors = FALSE)
  attr(row, "p_value") <- p
  row
}

# The checks for 1 block: list(checks, violated, reason, sentence), or NULL
# for a method without checks.
sframe_block_assumptions <- function(test, data, vars) {
  if (!test %in% sframe_assumption_checked || !length(vars) || !all(vars %in% names(data))) return(NULL)
  d <- data[stats::complete.cases(data[, vars, drop = FALSE]), vars, drop = FALSE]
  rows <- list()
  detail <- NULL
  add <- function(...) rows[[length(rows) + 1]] <<- sframe_check_row(...)
  label <- function(v) sframe_text_var(v)
  normal_in <- function(x, where) {
    nc <- sframe_normality_check(x)
    add("normality", where,
        if (is.na(nc$W)) NA_character_ else sprintf("W = %.2f, skewness = %.2f", nc$W, nc$skew),
        nc$p, nc$met)
    add("n30", where, sprintf("n = %d", nc$n), NA_real_, nc$n >= 30)
  }
  num <- function(v) sframe_num(d[[v]])
  switch(test,
    t_test_ind = , anova_one = {
      g <- as.character(d[[vars[1]]]); y <- num(vars[2])
      for (lv in sort(unique(g))) normal_in(y[g == lv], sframe_text_value(vars[1], lv))
    },
    t_test_pair = normal_in(num(vars[1]) - num(vars[2]), "the differences"),
    repeated_anova = for (v in vars) normal_in(num(v), label(v)),
    correlation_pearson = {
      for (v in vars[1:2]) {
        normal_in(num(v), label(v))
        z <- (num(v) - mean(num(v))) / stats::sd(num(v))
        out <- sum(abs(z) > 3, na.rm = TRUE)
        add("outliers", label(v), sprintf("%d with |z| > 3", out), NA_real_, out == 0)
      }
    },
    anova_two = , ancova = , regression_linear = {
      outcome <- vars[length(vars)]
      fit <- tryCatch(stats::lm(stats::reformulate(sprintf("`%s`", vars[-length(vars)]), sprintf("`%s`", outcome)),
                                data = d), error = function(e) NULL)
      if (!is.null(fit)) {
        nc <- sframe_normality_check(stats::residuals(fit))
        add("normality", "the residuals",
            if (is.na(nc$W)) NA_character_ else sprintf("W = %.2f, skewness = %.2f", nc$W, nc$skew), nc$p, nc$met)
      }
      if (identical(test, "regression_linear")) detail <- sframe_regression_influence(data, vars, add)
    },
    chi_square = , crosstab = {
      tab <- table(d[[vars[1]]], d[[vars[2]]])
      ex <- tryCatch(suppressWarnings(stats::chisq.test(tab, correct = FALSE)$expected), error = function(e) NULL)
      if (!is.null(ex)) {
        low <- mean(ex < 5)
        add("expected", "the table",
            sprintf("%d of %d cells under 5, smallest %.1f", sum(ex < 5), length(ex), min(ex)), NA_real_,
            low <= 0.2 && min(ex) >= 1)
      }
    },
    regression_logistic_binary = {
      y <- d[[vars[length(vars)]]]
      counts <- table(y)
      k <- length(vars) - 1
      epv <- if (length(counts) == 2) min(counts) / max(k, 1) else NA_real_
      add("epv", "the outcome",
          sprintf("%s per predictor", if (is.na(epv)) "NA" else format(round(epv, 1))), NA_real_,
          isTRUE(epv >= 10))
    })
  if (!length(rows)) return(NULL)
  checks <- do.call(rbind, rows)
  failed <- checks[!is.na(checks$met) & !checks$met, , drop = FALSE]
  # Each check in words, met and failed.
  met_words <- c(normality = "normality", n30 = "n \u2265 30", outliers = "no outliers",
                 expected = "expected counts of 5 or more", epv = "10 events per predictor",
                 vif = "VIF under 10", cooks = "Cook's distance under 1")
  fail_words <- function(r) switch(r$check,
    normality = sprintf("%s is not normal (%s, p %s)", r$where, r$statistic, r$p),
    n30 = sprintf("%s has fewer than 30 (%s)", r$where, r$statistic),
    outliers = sprintf("%s has outliers (%s)", r$where, r$statistic),
    expected = sprintf("%s has small expected counts (%s)", r$where, r$statistic),
    epv = sprintf("the outcome has too few events (%s)", r$statistic),
    vif = sprintf("%s has a VIF over 10 (%s)", r$where, r$statistic),
    cooks = sprintf("a case has a Cook's distance over 1 (%s)", r$statistic))
  and_list <- sframe_and_list
  reason <- if (nrow(failed)) and_list(vapply(seq_len(nrow(failed)), function(i) fail_words(failed[i, ]), ""))
  # Normality kept by the rule above though Shapiro-Wilk's p is under .05:
  # the words say it is not met there, and why the planned test stands, so
  # "normality is met" never sits beside p = .040.
  p_num <- vapply(rows, function(r) attr(r, "p_value") %||% NA_real_, numeric(1))
  mild <- checks$check == "normality" & !is.na(checks$met) & checks$met &
    !is.na(p_num) & p_num < 0.05
  mild_words <- if (any(mild)) {
    m <- checks[mild, , drop = FALSE]
    paste0("Normality is not met in ", and_list(sprintf("%s (%s, p %s)", m$where, m$statistic, m$p)),
           if (nrow(failed)) ", with a skewness under 1."
           else ", but with a skewness under 1 the departure is mild, so the planned test stands.")
  }
  met_checks <- unique(checks$check[!is.na(checks$met) & checks$met])
  met_checks <- setdiff(met_checks, if (any(mild)) "normality")
  met_words_now <- if (length(met_checks)) {
    paste0(and_list(unname(met_words[met_checks])), " ", if (length(met_checks) > 1) "are" else "is", " met.")
  }
  sentence <- if (nrow(failed)) {
    paste(c(paste0("Assumption check: ", reason, "."), mild_words), collapse = " ")
  } else if (length(met_words_now)) {
    paste(c(paste0("Assumption check: ", met_words_now), mild_words), collapse = " ")
  } else {
    paste("Assumption check:", mild_words)
  }
  if (length(detail)) sentence <- paste(sentence, detail)
  list(checks = checks, violated = nrow(failed) > 0, reason = reason, sentence = sentence,
       mild = checks$where[mild])
}

# A linear regression's collinearity and influence checks, on the model the
# runner fits: the same predictor coding and complete cases. VIF for each
# numeric predictor is 1 / (1 - R2) of that predictor regressed on the
# others, met under 10. Cook's distance is met when no case is over 1, and
# the count above 4/n is reported beside it. Adds the rows through add() and
# returns the sentence that gives the values.
sframe_regression_influence <- function(data, vars, add) {
  outcome <- vars[length(vars)]
  predictors <- vars[-length(vars)]
  data <- sframe_analysis_frame(data)
  md <- sframe_predictor_frame(data, predictors)
  md[[outcome]] <- sframe_num(data[[outcome]])
  md <- droplevels(md[stats::complete.cases(md), , drop = FALSE])
  fit <- tryCatch(stats::lm(stats::reformulate(sprintf("`%s`", predictors), sprintf("`%s`", outcome)),
                            data = md), error = function(e) NULL)
  if (is.null(fit)) return(NULL)
  words <- character(0)
  numeric_preds <- predictors[vapply(predictors, function(p) is.numeric(md[[p]]), logical(1))]
  if (length(predictors) > 1 && length(numeric_preds)) {
    vif <- vapply(numeric_preds, function(p) {
      vfit <- tryCatch(stats::lm(stats::reformulate(sprintf("`%s`", setdiff(predictors, p)), sprintf("`%s`", p)),
                                 data = md), error = function(e) NULL)
      if (is.null(vfit)) return(NA_real_)
      r2 <- summary(vfit)$r.squared
      if (r2 < 1) 1 / (1 - r2) else Inf
    }, numeric(1))
    for (p in numeric_preds) {
      add("vif", sframe_text_var(p), sprintf("VIF = %.2f", vif[[p]]), NA_real_,
          if (is.na(vif[[p]])) NA else vif[[p]] < 10)
    }
    v <- vif[is.finite(vif)]
    if (length(v)) {
      words <- c(words, if (length(v) == 1 || isTRUE(all.equal(min(v), max(v))))
        sprintf("VIF is %.2f.", max(v))
      else sprintf("VIF runs from %.2f to %.2f.", min(v), max(v)))
    }
  }
  cd <- stats::cooks.distance(fit)
  cd <- cd[is.finite(cd)]
  if (length(cd)) {
    n <- length(cd)
    cut <- 4 / n
    over <- sum(cd > cut)
    add("cooks", "the cases",
        sprintf("largest D = %.2f, %d of %d above 4/n = %.3f", max(cd), over, n, cut),
        NA_real_, max(cd) <= 1)
    words <- c(words, sprintf("The largest Cook's distance is %.2f, with %s of %d above 4/n = %s.",
                              max(cd), sframe_count_noun(over, "case"), n,
                              sframe_apa_bounded_number(cut, 3)))
  }
  if (length(words)) paste(words, collapse = " ")
}

# Runs a block, then its pre-declared alternative when an assumption check
# fails: the alternative is reported, with the reason and the planned result
# kept beside it. A plan without options$if_assumptions_fail is never changed.
sframe_run_one_block <- function(block, data, instrument, plots = FALSE,
                                 plot_palette = "web") {
  res <- sframe_run_one_block_core(block, data, instrument, plots = plots, plot_palette = plot_palette)
  alt <- if (is.list(block$options)) block$options[["if_assumptions_fail"]]
  test <- sframe_analysis_method(block)
  if (is.null(alt) || !is.null(res$error)) return(res)
  if (!isTRUE(res$assumptions$violated)) {
    res$advisory <- paste(c(res$advisory, sprintf("The pre-declared alternative, %s, was not needed: the assumption checks are met.",
                                                  sframe_method_label(alt))), collapse = " ")
    return(res)
  }
  b2 <- block
  b2$method <- alt
  b2$test <- NULL
  b2$options[["if_assumptions_fail"]] <- NULL
  res2 <- sframe_run_one_block_core(b2, data, instrument, plots = plots, plot_palette = plot_palette)
  if (!is.null(res2$error)) {
    res$advisory <- paste(c(res$advisory, sprintf("The pre-declared alternative, %s, could not run: %s",
                                                  sframe_method_label(alt), res2$error)), collapse = " ")
    return(res)
  }
  planned <- res[setdiff(names(res), c("plot", "extra_plots", "diagnostic_plots"))]
  res2$planned <- planned
  res2$assumption_switch <- list(planned = test, reported = alt, reason = res$assumptions$reason)
  res2$assumptions <- res$assumptions
  res2$advisory <- paste(c(
    sprintf("The pre-declared alternative, %s, is reported because %s. The planned %s gave %s.",
            sframe_method_label(alt), res$assumptions$reason, sframe_method_label(test), res$apa),
    res2$advisory), collapse = " ")
  res2
}
