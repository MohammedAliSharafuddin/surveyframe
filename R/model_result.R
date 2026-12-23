# R/model_result.R

# One result shape for every model family (PCA, EFA, CFA, CB-SEM, PLS-SEM),
# so the report engines, sframe_format_result() and SurveyStudio draw the same
# sections from the same fields. Everything here is plain data, as every plan
# result is. A fitted lavaan or seminr object lives in the runtime attribute
# (sframe_set_runtime()), which no result file or JSON export carries.

# Default decision thresholds per family. A plan block can declare its own in
# options$thresholds before data are collected, and the report then states
# each check against the declared value. `rule` is the direction a value has
# to lie in to meet the threshold.
sframe_model_threshold_defaults <- list(
  pca = list(
    kmo = list(value = 0.60, rule = ">=", label = "KMO")
  ),
  efa = list(
    kmo = list(value = 0.60, rule = ">=", label = "KMO"),
    loading = list(value = 0.40, rule = ">=", label = "Primary loading"),
    cross_loading = list(value = 0.30, rule = "<", label = "Cross-loading")
  ),
  invariance = list(
    delta_cfi = list(value = 0.01, rule = "<=", label = "Drop in CFI")
  ),
  cmv = list(
    first_factor = list(value = 0.50, rule = "<", label = "First factor share"),
    vif = list(value = 3.3, rule = "<", label = "Full collinearity VIF")
  ),
  cfa = list(
    cfi = list(value = 0.95, rule = ">=", label = "CFI"),
    tli = list(value = 0.95, rule = ">=", label = "TLI"),
    rmsea = list(value = 0.06, rule = "<=", label = "RMSEA"),
    srmr = list(value = 0.08, rule = "<=", label = "SRMR"),
    loading = list(value = 0.50, rule = ">=", label = "Standardised loading"),
    composite_reliability = list(value = 0.70, rule = ">=", label = "Composite reliability"),
    ave = list(value = 0.50, rule = ">=", label = "AVE"),
    htmt = list(value = 0.85, rule = "<", label = "HTMT")
  ),
  pls_sem = list(
    loading = list(value = 0.708, rule = ">=", label = "Outer loading"),
    rho_c = list(value = 0.70, rule = ">=", label = "rho_C"),
    ave = list(value = 0.50, rule = ">=", label = "AVE"),
    htmt = list(value = 0.85, rule = "<", label = "HTMT"),
    vif = list(value = 5, rule = "<", label = "VIF")
  )
)
sframe_model_threshold_defaults$cb_sem <- sframe_model_threshold_defaults$cfa

# The thresholds a block runs against: the family's defaults, with any the
# block declares in options$thresholds in their place. A declared value that
# is not a single number is refused, since a check against it means nothing.
sframe_model_thresholds <- function(family, declared = NULL) {
  out <- sframe_model_threshold_defaults[[family]] %||% list()
  for (nm in names(declared %||% list())) {
    v <- declared[[nm]]
    if (is.list(v)) v <- v$value
    if (!is.numeric(v) || length(v) != 1 || is.na(v)) {
      sframe_abort_validation(sprintf(
        "Threshold '%s' must be 1 number, and the plan declares %s.",
        nm, paste(format(declared[[nm]]), collapse = ", ")))
    }
    if (is.null(out[[nm]])) {
      sframe_abort_validation(sprintf(
        "A %s block has no threshold '%s'. Its thresholds are %s.",
        family, nm, paste(names(out), collapse = ", ")))
    }
    out[[nm]]$value <- v
    out[[nm]]$declared <- TRUE
  }
  out
}

# 1 row of a result's checks table: the value, the threshold it is read
# against and whether it meets it. A value that could not be computed is
# "not applicable", never "met".
sframe_model_check_row <- function(check, target, value, threshold) {
  status <- if (is.null(value) || length(value) == 0 || is.na(value)) {
    "not applicable"
  } else {
    ok <- switch(threshold$rule,
      ">=" = value >= threshold$value,
      ">"  = value > threshold$value,
      "<=" = value <= threshold$value,
      "<"  = value < threshold$value)
    if (isTRUE(ok)) "met" else "missed"
  }
  data.frame(
    check = threshold$label %||% check,
    target = target %||% "",
    value = if (is.null(value) || length(value) == 0) NA_real_ else as.numeric(value),
    rule = threshold$rule,
    threshold = threshold$value,
    status = status,
    stringsAsFactors = FALSE
  )
}

# The empty checks table, with the columns every family's table has.
sframe_model_checks_empty <- function() {
  data.frame(check = character(0), target = character(0), value = numeric(0),
             rule = character(0), threshold = numeric(0), status = character(0),
             stringsAsFactors = FALSE)
}

# Build a model result. `status` is "ok", or why the result is not a normal
# result: "not_converged", "inadmissible" (a negative variance or a
# correlation above 1) or "error". A result that is not "ok" carries the
# reason in `diagnostics$error`, and no renderer prints its estimates as if
# they were sound.
sframe_new_model_result <- function(family,
                                    model_id = NULL,
                                    status = "ok",
                                    estimation = list(),
                                    data = list(),
                                    checks = NULL,
                                    measurement = list(),
                                    structural = list(),
                                    prediction = list(),
                                    diagnostics = list(),
                                    apa = character(0),
                                    fit = NULL) {
  status <- rlang::arg_match0(status, c("ok", "not_converged", "inadmissible", "error"))
  out <- structure(
    list(
      family = family,
      model_id = model_id,
      status = status,
      estimation = estimation,
      data = data,
      checks = checks %||% sframe_model_checks_empty(),
      measurement = measurement,
      structural = structural,
      prediction = prediction,
      diagnostics = utils::modifyList(
        list(notes = character(0), warnings = character(0), error = NULL),
        diagnostics),
      apa = apa
    ),
    class = c(paste0("sframe_", family, "_result"), "sframe_model_result")
  )
  if (!is.null(fit)) out <- sframe_set_runtime(out, "fit", fit)
  out
}

# The data summary every result carries, from sframe_model_data().
sframe_model_data_summary <- function(md) {
  list(
    n_total = md$n_total,
    n_used = md$n_used,
    missing = md$missing,
    missing_share = as.list(md$missing_share),
    ordered = md$ordered,
    reversed = md$reversed,
    indicators = lapply(md$indicators, as.character),
    columns = md$columns
  )
}

sframe_model_family_label <- function(family) {
  switch(family,
    pca = "Principal component analysis",
    efa = "Exploratory factor analysis",
    cfa = "Confirmatory factor analysis",
    cb_sem = "Covariance-based structural equation model",
    pls_sem = "PLS structural equation model",
    invariance = "Measurement invariance",
    cmv = "Common method variance diagnostics",
    family)
}

#' @export
print.sframe_model_result <- function(x, ...) {
  cat(sframe_model_family_label(x$family))
  if (!is.null(x$model_id)) cat(" '", x$model_id, "'", sep = "")
  cat("\n")
  if (!identical(x$status, "ok")) {
    cat("  Not a usable result (", gsub("_", " ", x$status), "): ",
        x$diagnostics$error %||% "", "\n", sep = "")
  }
  if (length(x$data)) {
    cat(sprintf("  %s of %s rows used (%s)\n", format(x$data$n_used),
                format(x$data$n_total), x$data$missing))
  }
  est <- x$estimation
  if (length(est)) {
    bits <- c(
      if (!is.null(est$estimator)) paste0("estimator ", est$estimator),
      if (!is.null(est$rotation)) paste0("rotation ", est$rotation),
      if (!is.null(est$bootstrap)) paste0(est$bootstrap, " bootstrap samples"),
      if (!is.null(est$seed)) paste0("seed ", est$seed))
    if (length(bits)) cat("  ", paste(bits, collapse = ", "), "\n", sep = "")
  }
  if (identical(x$status, "ok")) {
    for (line in x$apa) cat("  ", line, "\n", sep = "")
    if (nrow(x$checks)) {
      missed <- x$checks[x$checks$status == "missed", , drop = FALSE]
      cat(sprintf("  Checks: %d met, %d missed, %d not applicable\n",
                  sum(x$checks$status == "met"), nrow(missed),
                  sum(x$checks$status == "not applicable")))
      for (i in seq_len(nrow(missed))) {
        cat(sprintf("    %s%s = %s, against %s %s\n", missed$check[i],
                    if (nzchar(missed$target[i])) paste0(" (", missed$target[i], ")") else "",
                    format(round(missed$value[i], 3)), missed$rule[i],
                    format(missed$threshold[i])))
      }
    }
  }
  if (identical(x$status, "ok")) sframe_model_hoc_print(x$measurement$higher_order)
  for (w in x$diagnostics$risks) cat("  Warning: ", w, "\n", sep = "")
  for (n in c(x$diagnostics$warnings, x$diagnostics$notes)) cat("  Note: ", n, "\n", sep = "")
  invisible(x)
}
