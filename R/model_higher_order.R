# R/model_higher_order.R

# Higher-order constructs: a construct measured by other constructs of the
# same model, its lower-order constructs. CFA and CB-SEM fit a second-order
# factor through lavaan, and PLS-SEM uses seminr's 2-stage approach.

# The higher-order constructs of a model, each with its lower-order ones.
sframe_model_hoc <- function(model) {
  cons <- sframe_model_constructs(model)
  out <- list()
  for (con in cons) {
    locs <- as.character(con$constructs %||% character(0))
    if (length(locs)) out[[con$id]] <- locs
  }
  out
}

sframe_model_is_hoc <- function(con) length(con$constructs %||% character(0)) > 0

# Checks a validator adds for higher-order constructs: each lower-order
# construct is in the model, none is itself, no construct is measured by
# itself through others, a covariance-based second-order factor has 3 or
# more lower-order constructs, and no path points at a lower-order one.
sframe_model_hoc_problems <- function(model) {
  out <- character(0)
  cons <- sframe_model_constructs(model)
  ids <- vapply(cons, function(con) con$id %||% "", character(1))
  hoc <- sframe_model_hoc(model)
  if (!length(hoc)) return(out)
  type <- model$type %||% ""
  for (id in names(hoc)) {
    locs <- hoc[[id]]
    unknown <- setdiff(locs, ids)
    if (length(unknown)) {
      out <- c(out, paste0("Higher-order construct '", id, "' names ",
                           paste0("'", unknown, "'", collapse = ", "),
                           ", which ", if (length(unknown) == 1) "is" else "are",
                           " not a construct of model '", model$id, "'."))
    }
    if (id %in% locs) out <- c(out, paste0("Construct '", id, "' names itself as a lower-order construct."))
    twice <- unique(locs[duplicated(locs)])
    if (length(twice)) {
      out <- c(out, paste0("Higher-order construct '", id, "' names ",
                           paste0("'", twice, "'", collapse = ", "), " more than once."))
    }
    locs <- unique(locs)
    if (length(locs) < 2) {
      out <- c(out, paste0("Higher-order construct '", id, "' needs at least 2 lower-order constructs."))
    } else if (type %in% c("cfa", "cb_sem") && length(locs) < 3) {
      out <- c(out, paste0(
        "Higher-order construct '", id, "' has 2 lower-order constructs. A second-order ",
        "factor over 2 constructs is identified only by fixing its 2 loadings equal, ",
        "and then its fit cannot differ from the 2 constructs correlated. Declare ",
        "'", locs[1], "' and '", locs[2], "' as correlated first-order constructs instead."))
    }
    con <- cons[[match(id, ids)]]
    if (type %in% c("cfa", "cb_sem") && !identical(con$mode %||% "reflective", "reflective")) {
      out <- c(out, paste0(
        "Higher-order construct '", id, "' is ", con$mode, ". A covariance-based ",
        "model fits a reflective second-order factor, so a ", con$mode,
        " higher-order construct needs a PLS-SEM model."))
    }
  }
  # A lower-order construct that is itself higher-order is fine, but no
  # construct may reach itself.
  reach <- function(start) {
    seen <- character(0)
    todo <- hoc[[start]] %||% character(0)
    while (length(todo)) {
      nxt <- todo[1]
      todo <- todo[-1]
      if (nxt %in% seen) next
      seen <- c(seen, nxt)
      todo <- c(todo, hoc[[nxt]] %||% character(0))
    }
    seen
  }
  for (id in names(hoc)) {
    if (id %in% reach(id)) out <- c(out, paste0("Construct '", id, "' is measured by itself through other constructs."))
  }
  if (identical(type, "pls_sem") && any(names(hoc) %in% unlist(hoc))) {
    out <- c(out, "A PLS-SEM model takes 1 higher order: a lower-order construct cannot itself be higher-order.")
  }
  locs_all <- unique(unlist(hoc))
  for (p in sframe_model_paths(model)) {
    for (end in intersect(c(p$from, p$to), locs_all)) {
      top <- names(hoc)[vapply(hoc, function(l) end %in% l, logical(1))][1]
      out <- c(out, paste0(
        "Path '", p$from, " -> ", p$to, "' uses '", end, "', a lower-order construct of '",
        top, "'. Point the path at '", top, "'."))
    }
  }
  unique(out)
}

# The lavaan lines of the second-order factors.
sframe_lavaan_hoc_syntax <- function(model, lv) {
  hoc <- sframe_model_hoc(model)
  vapply(names(hoc), function(id) sprintf("%s =~ %s", lv[[id]], paste(lv[hoc[[id]]], collapse = " + ")),
         character(1), USE.NAMES = FALSE)
}

# Second-order loadings: each lower-order construct on its higher-order
# construct, with the share of its variance the higher order explains.
sframe_lavaan_hoc_loadings <- function(fit, model, lv, level = 0.95) {
  hoc <- sframe_model_hoc(model)
  if (!length(hoc)) return(NULL)
  back <- stats::setNames(names(lv), unname(lv))
  ss <- lavaan::standardizedSolution(fit, level = level)
  pe <- lavaan::parameterEstimates(fit)
  rows <- ss$op == "=~" & ss$lhs %in% lv[names(hoc)]
  s <- ss[rows, , drop = FALSE]
  pe <- pe[pe$op == "=~", , drop = FALSE]
  out <- data.frame(
    construct = unname(back[s$lhs]), lower_order = unname(back[s$rhs]),
    estimate = pe$est[match(paste(s$lhs, s$rhs), paste(pe$lhs, pe$rhs))],
    loading = s$est.std, se = s$se, ci_lower = s$ci.lower, ci_upper = s$ci.upper, p = s$pvalue,
    explained = s$est.std^2, stringsAsFactors = FALSE)
  fixed <- is.na(out$se) | out$se == 0
  out$se[fixed] <- NA_real_
  out$ci_lower[fixed] <- NA_real_
  out$ci_upper[fixed] <- NA_real_
  out$p[fixed] <- NA_real_
  rownames(out) <- NULL
  out
}

# Reliability at the higher order, as semTools::reliabilityL2() defines it:
# omega L1, the share of the variance of the sum of the items that the
# second-order factor explains, omega L2, its share of the variance of the
# sum of the first-order factors, and partial omega L1, with the first-order uniqueness set aside.
sframe_lavaan_hoc_omega <- function(fit, md, model, lv) {
  hoc <- sframe_model_hoc(model)
  if (!length(hoc)) return(NULL)
  est <- lavaan::lavInspect(fit, "est")
  lambda <- est$lambda
  beta <- est$beta
  psi <- est$psi
  theta <- est$theta
  rows <- lapply(names(hoc), function(id) {
    locs <- lv[hoc[[id]]]
    items <- unlist(md$indicators[hoc[[id]]], use.names = FALSE)
    L1 <- lambda[items, locs, drop = FALSE]
    g <- beta[locs, lv[[id]], drop = FALSE]
    var_h <- psi[lv[[id]], lv[[id]]]
    common2 <- L1 %*% g %*% var_h %*% t(g) %*% t(L1)
    dist <- psi[locs, locs, drop = FALSE]
    common1 <- L1 %*% (g %*% var_h %*% t(g) + dist) %*% t(L1)
    total <- common1 + theta[items, items, drop = FALSE]
    th <- theta[items, items, drop = FALSE]
    l2 <- sum(g)^2 * var_h
    data.frame(construct = id, omega_l1 = sum(common2) / sum(total), omega_l2 = l2 / (l2 + sum(dist)),
               partial_omega_l1 = sum(common2) / (sum(common2) + sum(th)), stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# The correlated first-order model a second-order model replaces: the same
# measurement with no second-order lines, so the 2 can be compared.
sframe_lavaan_first_order_syntax <- function(syntax, model, lv) {
  setdiff(syntax, sframe_lavaan_hoc_syntax(model, lv))
}

# The second-order model against the correlated first-order model: the
# chi-square difference and the target coefficient, the first-order
# chi-square over the second-order chi-square.
sframe_lavaan_hoc_comparison <- function(fit_second, fit_first) {
  fm2 <- lavaan::fitMeasures(fit_second, c("chisq", "df"))
  fm1 <- lavaan::fitMeasures(fit_first, c("chisq", "df"))
  lrt <- tryCatch(suppressWarnings(lavaan::lavTestLRT(fit_first, fit_second)), error = function(e) NULL)
  d_chisq <- unname(fm2["chisq"] - fm1["chisq"])
  d_df <- as.integer(fm2["df"] - fm1["df"])
  p <- if (!is.null(lrt) && "Pr(>Chisq)" %in% names(lrt)) utils::tail(lrt[["Pr(>Chisq)"]], 1) else
    if (d_df > 0) stats::pchisq(d_chisq, d_df, lower.tail = FALSE) else NA_real_
  data.frame(first_order_chisq = unname(fm1["chisq"]), first_order_df = as.integer(fm1["df"]),
             second_order_chisq = unname(fm2["chisq"]), second_order_df = as.integer(fm2["df"]),
             delta_chisq = d_chisq, delta_df = d_df, p = unname(p),
             target_coefficient = unname(fm1["chisq"] / fm2["chisq"]), stringsAsFactors = FALSE)
}

# Everything a fit reports for its higher-order constructs, from the fitted
# measurement model: second-order loadings, omega at the higher order and
# the comparison with the correlated first-order model, which is fitted
# here on the same data and estimator.
sframe_lavaan_hoc_results <- function(fit, md, model, syntax, est, level = 0.95) {
  if (!length(md$higher_order)) return(NULL)
  lv <- sframe_model_lv(md)
  out <- list(
    loadings = sframe_lavaan_hoc_loadings(fit, model, lv, level),
    reliability = sframe_lavaan_hoc_omega(fit, md, model, lv))
  first <- sframe_lavaan_run(lavaan::cfa, sframe_lavaan_first_order_syntax(syntax, model, lv), md, est)
  if (identical(first$status, "ok")) {
    out$comparison <- sframe_lavaan_hoc_comparison(fit, first$fit)
    if (any(out$comparison$delta_df == 0)) {
      out$comparison$delta_chisq[out$comparison$delta_df == 0] <- 0
      out$comparison_note <- paste0(
        "With 3 lower-order constructs a second-order factor is just identified, so it fits ",
        "exactly as the 3 correlated first-order constructs do. Its loadings restate their 3 ",
        "correlations, and the fit cannot show whether the higher order is needed.")
    }
  } else {
    out$comparison_note <- paste0("The correlated first-order model could not be fitted for comparison: ",
                                  first$error %||% first$status, ".")
  }
  out
}

# The plan-block tables of the higher-order part of a CFA or CB-SEM result.
sframe_model_hoc_tables <- function(h, add) {
  if (is.null(h)) return(invisible(NULL))
  ld <- h$loadings
  add(sframe_model_table(data.frame(Construct = ld$construct, `Lower order` = ld$lower_order,
                                    B = ld$estimate, Loading = ld$loading, SE = ld$se,
                                    ci_low = ld$ci_lower, ci_high = ld$ci_upper, p = ld$p,
                                    R2 = ld$explained, check.names = FALSE, stringsAsFactors = FALSE),
                         labels = c(Loading = "\u03b2", R2 = "<em>R</em>\u00b2"), bounded = c("Loading", "R2")),
      "Second-order loadings")
  rel <- h$reliability
  add(sframe_model_table(data.frame(Construct = rel$construct, `Omega L1` = rel$omega_l1,
                                    `Omega L2` = rel$omega_l2, `Partial omega L1` = rel$partial_omega_l1,
                                    check.names = FALSE, stringsAsFactors = FALSE),
                         bounded = c("Omega L1", "Omega L2", "Partial omega L1")),
      "Reliability at the higher order",
      note = "Omega L1 is the share of the variance of the summed items that the second-order factor explains. Omega L2 is its share of the variance of the summed first-order factors. Computed as semTools reliabilityL2() does.")
  cmp <- h$comparison
  if (!is.null(cmp)) {
    add(sframe_model_table(data.frame(`First-order chi2` = cmp$first_order_chisq, `First-order df` = cmp$first_order_df,
                                      `Second-order chi2` = cmp$second_order_chisq, `Second-order df` = cmp$second_order_df,
                                      `Difference chi2` = cmp$delta_chisq, `Difference df` = cmp$delta_df, p = cmp$p,
                                      `Target coefficient` = cmp$target_coefficient, check.names = FALSE),
                           bounded = "Target coefficient"),
        "Second-order model against the correlated first-order constructs", note = h$comparison_note)
  }
  invisible(NULL)
}

# 1 line per higher-order construct for print().
sframe_model_hoc_print <- function(h) {
  if (is.null(h)) return(invisible(NULL))
  for (id in unique(h$loadings$construct)) {
    ld <- h$loadings[h$loadings$construct == id, , drop = FALSE]
    rel <- h$reliability[h$reliability$construct == id, , drop = FALSE]
    cat(sprintf("  Higher order '%s': loadings %s, omega L2 = %s\n", id,
                paste(sprintf("%s %s", ld$lower_order, sframe_model_risk_number(ld$loading)), collapse = ", "),
                sframe_model_risk_number(rel$omega_l2)))
  }
  if (!is.null(h$comparison_note)) cat("  Note: ", h$comparison_note, "\n", sep = "")
  invisible(NULL)
}
