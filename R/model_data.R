# R/model_data.R

# The data a measurement or structural model is fitted on. One resolver
# feeds every fit (CFA, CB-SEM and PLS-SEM), so the indicator columns, their
# coding direction, the missing-data rule and the identification guards are
# settled in 1 place, before lavaan or seminr runs.

# Item types whose answer is 1 interval-scaled number, the only kind an
# indicator can be. A matrix item stands for its rows, each 1 such number.
sframe_model_indicator_types <- c("likert", "single_choice", "numeric",
                                  "slider", "rating")

# A column name lavaan and seminr both accept: letters, digits and `_`,
# starting with a letter. A matrix row column such as "sat__Opening keynote"
# carries a space, which lavaan's syntax cannot hold.
sframe_model_safe_column <- function(x) {
  out <- gsub("[^A-Za-z0-9_]+", "_", x)
  out <- gsub("_+$", "", out)
  ifelse(grepl("^[A-Za-z]", out), out, paste0("v_", out))
}

# Every item reversed anywhere in the instrument: on the item, or in a scale's
# reverse_items. The rule sframe_syntax_cfa() uses for its comment, so the
# syntax and the fit name the same reversed indicators.
sframe_model_reverse_ids <- function(instrument) {
  item_level <- vapply(instrument$items, function(i) {
    if (isTRUE(i$reverse)) as.character(i$id)[1] else NA_character_
  }, character(1))
  scale_level <- unlist(lapply(instrument$scales %||% list(), function(s) {
    sframe_scale_reverse_ids(instrument, s)
  }), use.names = FALSE)
  unique(c(item_level[!is.na(item_level)], scale_level))
}

# The response columns 1 declared indicator stands for. A plain item is its
# own column. A matrix item is each of its row columns. A row column is
# itself. Anything else is refused with the reason, in words a researcher can
# act on.
sframe_model_indicator_columns <- function(instrument, indicator, construct_id) {
  scale_ids <- vapply(instrument$scales %||% list(), function(s) as.character(s$id)[1],
                      character(1))
  item <- sframe_scale_entry_item(instrument$items, indicator)
  if (is.null(item)) {
    if (indicator %in% scale_ids) {
      sframe_abort_validation(paste0(
        "Construct '", construct_id, "' names '", indicator, "', which is a scale, ",
        "as an indicator. A model is fitted on the items themselves, so list ",
        "the scale's items in place of the scale."))
    }
    owner <- NULL
    for (i in instrument$items) {
      cols <- sframe_item_expansion_columns(instrument, list(i))
      if (indicator %in% cols) owner <- i
    }
    if (!is.null(owner) && owner$type %in% c("ranking", "multiple_choice")) {
      sframe_abort_validation(paste0(
        "Construct '", construct_id, "' names '", indicator, "', a column of ",
        owner$type, " item '", owner$id, "'. Its values are ",
        if (owner$type == "ranking") "ranks" else "0 or 1 choices",
        ", not points on a scale, so it cannot be an indicator."))
    }
    sframe_abort_validation(paste0(
      "Construct '", construct_id, "' names '", indicator, "', which is no item ",
      "of this instrument."))
  }
  type <- as.character(item$type %||% "")[1]
  if (identical(type, "matrix")) {
    if (identical(as.character(item$id)[1], indicator)) return(sframe_matrix_row_columns(item))
    return(indicator)
  }
  if (type %in% c("ranking", "multiple_choice")) {
    sframe_abort_validation(paste0(
      "Construct '", construct_id, "' names ", type, " item '", indicator, "'. ",
      "Its answers are ", if (type == "ranking") "ranks" else "0 or 1 choices",
      ", not points on a scale, so it cannot be an indicator."))
  }
  if (!type %in% sframe_model_indicator_types) {
    sframe_abort_validation(paste0(
      "Construct '", construct_id, "' names ", type, " item '", indicator, "'. ",
      "An indicator answers with 1 number on a scale: a likert, single choice, ",
      "numeric, slider or rating item, or a row of a matrix."))
  }
  indicator
}

# Free parameters of a covariance-based model fitted with std.lv = TRUE: a
# loading and a residual variance per indicator (a single-item construct has
# a fixed loading and no residual), the paths, the declared covariances, a
# covariance between each pair of exogenous constructs, and a disturbance
# variance for each endogenous construct. A CFA treats every construct as
# exogenous. Means are not counted, since lavaan fits them only when asked.
sframe_model_free_parameters <- function(model, indicators) {
  constructs <- sframe_model_constructs(model)
  single <- vapply(constructs, function(con) identical(con$mode, "single_item"), logical(1))
  k <- sum(lengths(indicators[!single]))
  n_load <- k
  n_resid <- k
  paths <- sframe_model_paths(model)
  # A second-order loading counts as a path from the higher order.
  for (h in names(sframe_model_hoc(model))) for (l in sframe_model_hoc(model)[[h]]) paths[[length(paths) + 1]] <- list(from = h, to = l)
  ids <- vapply(constructs, function(con) con$id, character(1))
  endo <- unique(vapply(paths, function(p) p$to, character(1)))
  exo <- setdiff(ids, endo)
  n_paths <- length(paths)
  n_exo_cov <- length(exo) * (length(exo) - 1) / 2
  n_dist <- length(endo)
  n_cov <- length(sframe_model_covariances(model))
  as.integer(n_load + n_resid + n_paths + n_exo_cov + n_dist + n_cov)
}

#' Resolve the data a model is fitted on
#'
#' Turns a response frame into the indicator frame a measurement or
#' structural model is fitted on. Every fit in surveyframe reads its data
#' through this function, so it is the 1 place that settles which columns
#' are indicators, how they are coded and which rows are used.
#'
#' * **Raw indicators.** A model is fitted on the item columns. A scale id
#'   named as an indicator is refused, since a scale score is a sum of items.
#' * **Columns.** A matrix item named as an indicator stands for each of its
#'   rows, every row a separate indicator. A ranking or multiple-choice item
#'   is refused, since its values are ranks or 0 or 1 choices.
#' * **Coding.** Answers are read as numbers through the choice set, codes
#'   outside the set's scoring run (such as 99 for "do not know") are
#'   missing, and every reverse-coded item is reversed on its declared
#'   bounds, exactly as [score_scales()] does. A reversed item
#'   therefore loads in the same direction as the others. Syntax from
#'   [sframe_syntax_cfa()] fitted on raw data leaves them as answered, and
#'   there a reversed item loads negatively.
#' * **Ordinal indicators.** With `ordered = TRUE` the indicators are
#'   returned as ordered factors.
#' * **Missing data.** `"listwise"` keeps the rows that answer every
#'   indicator. `"fiml"` keeps every row that answers at least 1, for full
#'   information maximum likelihood, and cannot be combined with
#'   `ordered = TRUE`. `"mean_replacement"` keeps every row and leaves the
#'   gaps for seminr to fill with indicator means, its own default.
#' * **Guards.** A construct with 1 indicator must have mode
#'   `"single_item"`. A construct with 2 indicators is noted as locally just
#'   identified. For a covariance-based model, fewer rows than free
#'   parameters is an error and fewer than 5 rows per free parameter is
#'   noted.
#'
#' @param instrument An `sframe` object.
#' @param data A response data frame.
#' @param model An [sframe_model_spec()] object, or the id of a model added
#'   to `instrument`.
#' @param missing How rows with missing answers are handled: `"listwise"`,
#'   `"fiml"` or `"mean_replacement"`. Defaults to `"listwise"`, or to
#'   `"mean_replacement"` for a PLS-SEM model, seminr's own default.
#' @param ordered Logical. Whether to return the indicators as ordered
#'   factors. Defaults to `FALSE`.
#'
#' @return An object of class `sframe_model_data`: `data` (the indicator
#'   frame, 1 column per indicator, under names lavaan and seminr accept),
#'   `indicators` (the indicator columns of each construct), `columns` (each
#'   indicator's response column, item, construct and whether it was
#'   reversed), `n_total`, `n_used`, `missing_share` (the share of answers
#'   missing per indicator), `missing`, `ordered`, `reversed`,
#'   `free_parameters` (for a covariance-based model) and `notes`.
#' @export
#' @seealso [sframe_syntax_cfa()], [score_scales()]
#' @examples
#' demo <- sframe_demo("sem_pls")
#' m <- sframe_model_spec(
#'   "cfa1", type = "cfa",
#'   constructs = list(
#'     sframe_construct("cq", items = c("cq_1", "cq_2", "cq_3")),
#'     sframe_construct("sa", items = c("sa_1", "sa_2", "sa_3"))
#'   )
#' )
#' md <- sframe_model_data(demo$instrument, demo$responses, m)
#' md$n_used
#' head(md$data)
#' @family Models and syntax functions
sframe_model_data <- function(instrument, data, model,
                              missing = NULL,
                              ordered = FALSE) {
  sframe_check_instrument(instrument)
  if (!is.data.frame(data)) {
    rlang::abort("`data` must be a data frame of responses.", class = "sframe_error")
  }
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
  model <- sframe_model_as_list(model)
  type <- (model$type %||% "")[1]
  if (!type %in% c("cfa", "cb_sem", "pls_sem")) {
    sframe_abort_validation(paste0(
      "sframe_model_data() resolves data for a CFA, CB-SEM or PLS-SEM model, ",
      "and model '", model$id %||% "", "' is of type '", type, "'."))
  }
  missing <- missing %||% if (type == "pls_sem") "mean_replacement" else "listwise"
  missing <- rlang::arg_match0(missing, c("listwise", "fiml", "mean_replacement"))
  if (!is.logical(ordered) || length(ordered) != 1 || is.na(ordered)) {
    rlang::abort("`ordered` must be TRUE or FALSE.", class = "sframe_error")
  }
  if (isTRUE(ordered) && missing == "fiml") {
    sframe_abort_validation(paste0(
      "missing = \"fiml\" cannot be combined with ordered = TRUE. Ordinal ",
      "indicators are fitted by WLSMV, which has no full information ",
      "likelihood. Use missing = \"listwise\", or treat the indicators as ",
      "continuous."))
  }
  if (type == "pls_sem" && isTRUE(ordered)) {
    sframe_abort_validation(paste0(
      "PLS-SEM treats every indicator as metric, so ordered = TRUE has no ",
      "meaning for model '", model$id, "'."))
  }
  if (type == "pls_sem" && missing == "fiml") {
    sframe_abort_validation(paste0(
      "Full information maximum likelihood belongs to covariance-based models. ",
      "A PLS-SEM model takes missing = \"listwise\" or \"mean_replacement\"."))
  }
  if (type != "pls_sem" && missing == "mean_replacement") {
    sframe_abort_validation(paste0(
      "Mean replacement is seminr's rule for PLS-SEM. A ", toupper(sub("_", "-", type)),
      " model takes missing = \"listwise\" or \"fiml\"."))
  }

  constructs <- sframe_model_constructs(model)
  if (length(constructs) == 0) {
    sframe_abort_validation(paste0("Model '", model$id, "' declares no constructs."))
  }
  reverse_all <- sframe_model_reverse_ids(instrument)
  notes <- character(0)

  # Resolve each declared indicator to its response columns.
  rows <- list()
  hoc_msgs <- sframe_model_hoc_problems(model)
  if (length(hoc_msgs)) sframe_abort_validation(paste(hoc_msgs, collapse = " "))
  higher_order <- sframe_model_hoc(model)
  for (con in constructs) {
    if (sframe_model_is_hoc(con)) next
    mode <- con$mode %||% "reflective"
    if (type %in% c("cfa", "cb_sem") && mode %in% c("formative", "composite")) {
      sframe_abort_validation(paste0(
        "Construct '", con$id, "' is ", mode, ". A covariance-based model ",
        "measures every construct reflectively, so a ", mode, " construct ",
        "needs a PLS-SEM model."))
    }
    cols <- unlist(lapply(as.character(con$items %||% character(0)), function(ind) {
      sframe_model_indicator_columns(instrument, ind, con$id)
    }), use.names = FALSE)
    if (length(cols) == 0) {
      sframe_abort_validation(paste0("Construct '", con$id, "' has no indicators."))
    }
    if (length(cols) == 1 && mode != "single_item") {
      sframe_abort_validation(paste0(
        "Construct '", con$id, "' has 1 indicator. Give it at least 2, or ",
        "declare it with mode = \"single_item\", which fixes its loading and ",
        "sets its residual to 0."))
    }
    if (length(cols) == 2 && mode != "single_item" && type != "pls_sem") {
      notes <- c(notes, paste0(
        "Construct '", con$id, "' has 2 indicators, so it is identified only ",
        "through its covariance with the other constructs."))
    }
    rows[[length(rows) + 1]] <- data.frame(
      construct = con$id, column = cols, mode = mode,
      stringsAsFactors = FALSE)
  }
  columns <- do.call(rbind, rows)
  dup <- unique(columns$column[duplicated(columns$column)])
  if (length(dup) > 0) {
    sframe_abort_validation(paste0(
      "Indicator ", paste0("'", dup, "'", collapse = ", "), " belongs to more ",
      "than 1 construct. Each indicator measures 1 construct."))
  }
  absent <- setdiff(columns$column, colnames(data))
  if (length(absent) > 0) {
    have <- setdiff(colnames(data), sframe_reserved_response_columns)
    sframe_abort_validation(paste0(
      "The responses have no column for indicator ",
      paste0("'", absent, "'", collapse = ", "), ". Columns in the data: ",
      paste(utils::head(have, 12), collapse = ", "),
      if (length(have) > 12) paste0(" and ", length(have) - 12, " more") else "", "."))
  }
  columns$item <- vapply(columns$column, function(col) {
    as.character(sframe_scale_entry_item(instrument$items, col)$id)[1]
  }, character(1))
  # A row column is reversed when it is listed itself, or when its matrix is.
  columns$reversed <- columns$column %in% reverse_all | columns$item %in% reverse_all
  safe <- make.unique(sframe_model_safe_column(columns$column), sep = "_")
  columns$indicator <- safe

  # Coding: the scale machinery, 1 pseudo-scale per construct, so a fitted
  # loading and a scale score never disagree about direction.
  frame <- list()
  for (con_id in unique(columns$construct)) {
    sub <- columns[columns$construct == con_id, , drop = FALSE]
    pseudo <- list(id = con_id, items = sub$column,
                   reverse_items = sub$column[sub$reversed])
    m <- withCallingHandlers(
      sframe_scale_matrix(data, instrument, pseudo, sub$column),
      message = function(msg) {
        msg$message <- sub("^Scale '", "Construct '", conditionMessage(msg))
        message(msg)
        invokeRestart("muffleMessage")
      }
    )
    for (j in seq_len(nrow(sub))) frame[[sub$indicator[j]]] <- m[[sub$column[j]]]
  }
  frame <- as.data.frame(frame, check.names = FALSE, stringsAsFactors = FALSE)
  frame <- frame[, columns$indicator, drop = FALSE]

  constant <- names(frame)[vapply(frame, function(v) {
    length(unique(v[!is.na(v)])) < 2
  }, logical(1))]
  if (length(constant) > 0) {
    sframe_abort_validation(paste0(
      "Indicator ", paste0("'", columns$column[match(constant, columns$indicator)], "'", collapse = ", "),
      " has fewer than 2 distinct answers, so it carries no variance to model."))
  }

  n_total <- nrow(frame)
  missing_share <- vapply(frame, function(v) mean(is.na(v)), numeric(1))
  answered_any <- rowSums(!is.na(frame)) > 0
  complete <- stats::complete.cases(frame)
  keep <- switch(missing,
    listwise = complete,
    fiml = answered_any,
    mean_replacement = answered_any
  )
  used <- frame[keep, , drop = FALSE]
  rownames(used) <- NULL
  n_used <- nrow(used)
  if (missing == "listwise" && n_total > 0 && (n_total - n_used) / n_total > 0.10) {
    notes <- c(notes, sprintf(
      "Listwise deletion dropped %s of %s rows (%s%%). sframe_missing_data_results() shows where the answers are missing, and missing = \"fiml\" keeps the partly answered rows.",
      format(n_total - n_used), format(n_total),
      format(round(100 * (n_total - n_used) / n_total))))
  }
  if (missing == "mean_replacement" && any(missing_share > 0)) {
    notes <- c(notes, paste0(
      "seminr fills each missing answer with its indicator's mean, so all ",
      n_used, " rows are used."))
  }

  if (isTRUE(ordered)) {
    for (col in names(used)) {
      levs <- sort(unique(used[[col]][!is.na(used[[col]])]))
      used[[col]] <- factor(used[[col]], levels = levs, ordered = TRUE)
    }
  }

  indicators <- lapply(stats::setNames(unique(columns$construct), unique(columns$construct)),
                       function(id) columns$indicator[columns$construct == id])

  free <- NA_integer_
  if (type %in% c("cfa", "cb_sem")) {
    free <- sframe_model_free_parameters(model, indicators)
    if (n_used < free) {
      sframe_abort_validation(sprintf(
        "Model '%s' has %d free parameters and %s usable %s, so it cannot be fitted. Collect more responses or simplify the model.",
        model$id, free, format(n_used), if (n_used == 1) "row" else "rows"))
    }
    if (n_used / free < 5) {
      notes <- c(notes, sprintf(
        "%s rows for %d free parameters is %.1f per parameter, under the 5 per parameter often asked of a covariance-based model. Read the estimates as provisional.",
        format(n_used), free, n_used / free))
    }
  }

  structure(
    list(
      data = used,
      indicators = indicators,
      columns = columns[, c("indicator", "column", "item", "construct", "mode", "reversed")],
      n_total = n_total,
      n_used = n_used,
      rows = which(keep),
      missing_share = missing_share,
      missing = missing,
      ordered = isTRUE(ordered),
      reversed = columns$column[columns$reversed],
      free_parameters = free,
      notes = notes,
      model_id = model$id,
      model_type = type,
      higher_order = if (length(higher_order)) higher_order
    ),
    class = "sframe_model_data"
  )
}

#' @export
print.sframe_model_data <- function(x, ...) {
  cat(sprintf("Model data for '%s' (%s)\n", x$model_id, x$model_type))
  cat(sprintf("  %s of %s rows used (%s)\n", format(x$n_used), format(x$n_total), x$missing))
  for (id in names(x$indicators)) {
    cat(sprintf("  %s: %s\n", id, paste(x$indicators[[id]], collapse = ", ")))
  }
  if (length(x$reversed)) cat("  Reversed: ", paste(x$reversed, collapse = ", "), "\n", sep = "")
  if (!is.na(x$free_parameters)) cat("  Free parameters: ", x$free_parameters, "\n", sep = "")
  for (id in names(x$higher_order)) cat(sprintf("  %s: %s (higher order)\n", id, paste(x$higher_order[[id]], collapse = ", ")))
  for (n in x$notes) cat("  Note: ", n, "\n", sep = "")
  invisible(x)
}
