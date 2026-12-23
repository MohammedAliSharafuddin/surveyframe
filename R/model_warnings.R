# R/model_warnings.R

# Warnings for model choices that can give misleading estimates: a
# reflective construct whose items do not move together, a formative item
# that overlaps the others, a construct of 1 or 2 items and a sample small
# for the model. Each says what was found, why it matters and what to
# check. None changes the model or stops the fit, and each says that its
# cutoff is a rule of thumb.

# Cutoffs, all rules of thumb.
.sframe_model_risk_cut <- list(mean_r = 0.20, vif = 5, pls_times = 10)

sframe_model_risk_number <- function(x, digits = 2) {
  out <- formatC(x, digits = digits, format = "f")
  sub("^(-?)0\\.", "\\1.", out)
}

# The construct and item names as a reader knows them.
sframe_model_risk_label <- function(id, instrument) {
  lk <- tryCatch(sframe_model_label_lookup(instrument), error = function(e) character(0))
  if (length(lk) && !is.na(lk[id])) unname(lk[id]) else id
}

# Warnings read from the model data before the fit: item correlations of
# each reflective construct, the number of items and, for PLS-SEM, the
# sample size against the most arrows that point at 1 construct.
sframe_model_risks <- function(md, model, type, instrument = NULL) {
  out <- character(0)
  cols <- md$columns
  frame <- md$data
  num <- as.data.frame(lapply(frame, function(v) as.numeric(v)), check.names = FALSE)
  cut <- .sframe_model_risk_cut
  for (con_id in unique(cols$construct)) {
    sub <- cols[cols$construct == con_id, , drop = FALSE]
    mode <- sub$mode[1]
    lab <- sframe_model_risk_label(con_id, instrument)
    k <- nrow(sub)
    if (identical(mode, "reflective") && k >= 2) {
      r <- suppressWarnings(stats::cor(num[, sub$indicator, drop = FALSE], use = "pairwise.complete.obs"))
      low <- r[lower.tri(r)]
      low <- low[!is.na(low)]
      if (length(low) && (min(low) < 0 || mean(low) < cut$mean_r)) {
        out <- c(out, sprintf(paste0(
          "Construct '%s' is measured reflectively, but its items correlate weakly ",
          "(mean r = %s, lowest r = %s). A reflective construct assumes its items rise ",
          "and fall together, so its loadings and reliability are then hard to read. ",
          "Check the wording and the reverse coding of its items, and whether the ",
          "construct is better declared formative. The cutoff, a mean below %s or any ",
          "negative correlation, is a rule of thumb."),
          lab, sframe_model_risk_number(mean(low)), sframe_model_risk_number(min(low)),
          sframe_model_risk_number(cut$mean_r)))
      }
    }
    if (identical(mode, "single_item") || k == 1) {
      out <- c(out, sprintf(paste0(
        "Construct '%s' is measured by 1 item, so its measurement error cannot be ",
        "estimated and its paths are likely to be understated. Check whether a ",
        "validated multi-item measure exists for it."), lab))
    } else if (k == 2 && identical(type, "pls_sem") && !identical(mode, "formative")) {
      out <- c(out, sprintf(paste0(
        "Construct '%s' has 2 items, so its composite rests on little information and ",
        "its reliability estimates are unstable. Check whether a third item was ",
        "planned for it."), lab))
    }
  }
  if (identical(type, "pls_sem")) {
    paths <- sframe_model_paths(model)
    to <- vapply(paths, function(p) as.character(p$to %||% "")[1], character(1))
    arrows <- if (length(to)) max(table(to)) else 0L
    formative <- vapply(unique(cols$construct), function(id)
      sum(cols$construct == id & cols$mode == "formative"), integer(1))
    most <- max(c(arrows, formative))
    if (most > 0 && md$n_used < cut$pls_times * most) {
      out <- c(out, sprintf(paste0(
        "%s rows were used, under %d times the %d arrows that point at 1 construct ",
        "(%d). With so few rows the paths and weights vary a great deal from one ",
        "sample to the next. Check the planned sample size, and read the bootstrap ",
        "intervals before the estimates. The cutoff, the 10 times rule, is a rule of ",
        "thumb and a lower bound at best."),
        format(md$n_used), as.integer(cut$pls_times), as.integer(most),
        as.integer(cut$pls_times * most)))
    }
  }
  unique(out)
}

# Warnings read from the fitted PLS model: a formative item whose VIF passes
# the cutoff the plan declares, 5 by default.
sframe_model_vif_risks <- function(vif_items, threshold = .sframe_model_risk_cut$vif, instrument = NULL) {
  if (!is.data.frame(vif_items) || !nrow(vif_items)) return(character(0))
  hit <- vif_items[!is.na(vif_items$vif) & vif_items$vif >= threshold, , drop = FALSE]
  if (!nrow(hit)) return(character(0))
  vapply(seq_len(nrow(hit)), function(i) sprintf(paste0(
    "Item '%s' of formative construct '%s' has VIF = %s. It overlaps the other ",
    "items so much that its weight has a large standard error and can take the ",
    "wrong sign. Check whether 2 of the construct's items ask the same thing. The ",
    "cutoff of %s is a rule of thumb."),
    sframe_model_risk_label(hit$column[i], instrument), sframe_model_risk_label(hit$construct[i], instrument),
    formatC(hit$vif[i], digits = 2, format = "f"), format(threshold)), character(1))
}
