# sf_scale.R

# The item types a scale can score: each answers with 1 number in 1 column.
# Text, dates, multiple choices, rankings and comparisons do not, and
# score_scales() read them as missing, so a scale of them scored nothing. A
# matrix answers with 1 number per row, so a scale lists its rows (see
# sframe_scale_entry_item()), never the matrix itself.
sframe_scale_item_types <- c("likert", "single_choice", "numeric", "slider", "rating")

# The row columns of a matrix item, <matrix id>__<row>, as the collectors
# write them and read_responses() reads them.
sframe_matrix_row_columns <- function(item) {
  if (!identical(as.character(item$type %||% "")[1], "matrix")) return(character(0))
  rows <- as.character(unlist(item$matrix_items %||% character(0)))
  if (!length(rows)) return(character(0))
  paste0(as.character(item$id %||% "")[1], "__", rows)
}

# The item a scale entry names: the item with that id, or the matrix whose
# row column it is. Each matrix row answers with 1 number on the matrix's
# choice set, in a column of its own, so a scale scores it as it scores a
# likert item. NULL when the entry names neither. `items` is a list of items,
# or an instrument.
sframe_scale_entry_item <- function(items, id) {
  if (inherits(items, "sframe")) items <- items$items
  id <- as.character(id)[1]
  for (i in items %||% list()) if (identical(as.character(i$id %||% "")[1], id)) return(i)
  for (i in items %||% list()) if (id %in% sframe_matrix_row_columns(i)) return(i)
  NULL
}

# What a scale can list, in item order: the id of every item it can score,
# and in place of a matrix, the column of each of its rows. SurveyStudio
# offers these when a scale is built.
sframe_scale_entry_ids <- function(items) {
  if (inherits(items, "sframe")) items <- items$items
  out <- lapply(items %||% list(), function(i) {
    type <- as.character(i$type %||% "")[1]
    if (identical(type, "matrix")) sframe_matrix_row_columns(i)
    else if (type %in% sframe_scale_item_types) as.character(i$id)[1]
    else character(0)
  })
  as.character(unlist(out, use.names = FALSE))
}

# Whether `scale` lists `item`, by its id or, for a matrix, by any of its rows.
sframe_scale_lists_item <- function(scale, item) {
  members <- as.character(unlist(scale$items %||% character(0)))
  any(c(as.character(item$id %||% "")[1], sframe_matrix_row_columns(item)) %in% members)
}

# The scale items an instrument lists whose type a scale cannot score, as
# messages that name the scale, the item and its type. Shared by
# sframe_instrument() and validate_sframe() (V-01). A matrix row column is
# an entry a scale can score, and the bare matrix id is refused with its rows
# named.
sframe_scale_item_type_problems <- function(scales, items) {
  types <- stats::setNames(
    vapply(items, function(i) as.character(i$type %||% "")[1], character(1)),
    vapply(items, function(i) as.character(i$id %||% "")[1], character(1)))
  kinds <- paste(sframe_scale_item_types[-length(sframe_scale_item_types)], collapse = ", ")
  out <- character(0)
  for (scale in scales) {
    ids <- as.character(unlist(scale$items %||% character(0)))
    bad <- ids[ids %in% names(types) & !types[ids] %in% sframe_scale_item_types]
    for (b in bad) {
      if (identical(types[[b]], "matrix")) {
        rows <- sframe_matrix_row_columns(sframe_scale_entry_item(items, b))
        out <- c(out, paste0(
          "Scale '", scale$id, "' lists item '", b, "', a matrix item, ",
          "which has 1 number per row and no single number to score. List the ",
          "rows the scale scores in place of '", b, "'",
          if (length(rows)) paste0(": ", paste0("'", rows, "'", collapse = ", ")), "."))
        next
      }
      out <- c(out, paste0(
        "Scale '", scale$id, "' lists item '", b, "', a ", types[[b]],
        " item, which has no number to score. A scale scores ", kinds,
        " and ", sframe_scale_item_types[length(sframe_scale_item_types)],
        " items and the rows of a matrix item. Remove '", b, "' from the scale."))
    }
  }
  out
}

#' Define a scored scale
#'
#' Creates a scale definition that groups items and specifies how composite
#' scores are computed. The scale carries scoring rules used by [score_scales()]
#' and measurement structure used by [sframe_reliability_results()], [sframe_item_results()]
#' and [sframe_syntax_cfa()].
#'
#' @param id Character. A unique identifier for this scale. Referenced in the
#'   `scale_id` argument of [sframe_item()].
#' @param label Character. A human-readable name for the scale, used in
#'   reports and codebooks.
#' @param items Character vector. The `id` values of items that belong to this
#'   scale, each listed once. Order controls presentation in reports, while
#'   scoring uses the same item IDs regardless of order. Items themselves are
#'   passed to [sframe_instrument()] as separate components.
#'
#'   A scale scores items answered with 1 number: `likert`, `single_choice`,
#'   `numeric`, `slider` and `rating`. A text, long-text, date or other item
#'   has no number to score, and [sframe_instrument()] and [validate_sframe()]
#'   refuse a scale that lists one, naming it. A scale sees only ids, so the
#'   check runs where the items and the scale meet.
#'
#'   A matrix item answers with 1 number per row, each in its own column
#'   named `<matrix id>__<row>`, as the collectors write it. A scale lists
#'   the rows it scores by those column names, such as
#'   `"session__Lectures"`, and reverses a row through `reverse_items` on the
#'   matrix's choice set. The matrix's own ID has no single number to score
#'   and is refused, with its rows named.
#'
#'   A code declared in a scale's choices is scored as a value. Leave
#'   non-substantive answers out of the scale's choices, or treat them as
#'   missing before scoring. See [score_scales()] for the labels SurveyStudio's
#'   Quality screen looks for.
#' @param method Character. Scoring method. Either `"mean"` (default) or
#'   `"sum"`.
#' @param min_valid Integer or NULL. The minimum number of answered items
#'   required to compute a score for a respondent, a whole number from 1 to
#'   the number of items. When `NULL`, every item must be answered. An item
#'   whose column is absent from the data counts as unanswered. Used by
#'   [score_scales()]. With `method = "sum"`, a respondent who answered
#'   fewer than every item but at least `min_valid` gets a prorated sum: the
#'   mean of the answered items times the number of items (weighted, the
#'   weighted mean times the sum of the weights), so the score stays on the
#'   full scale's range. Before 0.4.3 an unanswered item counted as 0.
#' @param reverse_items Character vector or NULL. A subset of `items` that
#'   this scale reverse-codes. Reversal applies within this scale only, so the
#'   same item can be reversed in one scale and scored as answered in another.
#'   An item can also be flagged with `reverse = TRUE` in [sframe_item()], which
#'   reverses it within the scale named by its `scale_id`. A reversed item
#'   needs declared response bounds, from a numeric choice set, slider limits
#'   or a rating maximum.
#' @param weights Numeric vector or NULL. Item weights for weighted scoring,
#'   one positive finite number per item, in the order of `items`.
#'   [score_scales()] applies the weights to either `method = "mean"` or
#'   `method = "sum"`.
#'
#' @return An object of class `sf_scale` (a named list).
#' @export
#' @seealso [sframe_item()], [score_scales()], [sframe_reliability_results()]
#'
#' @examples
#' sat_scale <- sframe_scale(
#'   id            = "satisfaction",
#'   label         = "Customer Satisfaction",
#'   items         = c("sat_overall", "sat_speed", "sat_quality"),
#'   method        = "mean",
#'   min_valid     = 2,
#'   reverse_items = NULL
#' )
#' sat_scale
#' @family Design functions
sframe_scale <- function(
    id,
    label,
    items,
    method        = c("mean", "sum"),
    min_valid     = NULL,
    reverse_items = NULL,
    weights       = NULL
) {
  method <- rlang::arg_match(method)

  scale <- structure(
    list(
      id            = id,
      label         = label,
      items         = items,
      method        = method,
      min_valid     = min_valid,
      reverse_items = reverse_items,
      weights       = weights
    ),
    class = "sf_scale"
  )

  problems <- c(sframe_scale_parameter_problems(scale),
                sframe_scale_reverse_problems(scale))
  if (length(problems) > 0) {
    rlang::abort(problems, class = c("sframe_validation_error", "sframe_error"))
  }
  scale
}

# Problems with a scale's scoring parameters, shared by sframe_scale() and
# validate_sframe() so a scale that skipped the constructor, for example one
# read from a file, is held to the same rules.
sframe_scale_parameter_problems <- function(scale) {
  id <- as.character(scale$id %||% "?")[1]
  items <- scale$items
  if (!is.character(items) || length(items) == 0) {
    return(paste0("Scale '", id, "' needs `items` as a character vector of ",
                  "item IDs. Pass each item to sframe_instrument() as its own ",
                  "component and list its ID here."))
  }
  out <- character(0)
  if (anyDuplicated(items) > 0) {
    out <- c(out, paste0("Scale '", id, "' lists ", sframe_plural(length(unique(items[duplicated(items)])), "an item", "items"), " more than once: ",
                         paste(unique(items[duplicated(items)]), collapse = ", "),
                         "."))
  }
  mv <- scale$min_valid
  if (!is.null(mv)) {
    ok <- is.numeric(mv) && length(mv) == 1 && !is.na(mv) &&
      mv == round(mv) && mv >= 1 && mv <= length(items)
    if (!ok) {
      out <- c(out, paste0("Scale '", id, "' has min_valid ",
                           paste(format(mv), collapse = ", "),
                           ". It must be a whole number from 1 to ",
                           length(items), ", the number of items."))
    }
  }
  w <- scale$weights
  if (!is.null(w)) {
    ok <- is.numeric(w) && length(w) == length(items) && all(is.finite(w)) &&
      all(w > 0)
    if (!ok) {
      out <- c(out, paste0("Scale '", id, "' has unusable weights. weights ",
                           "must be ", length(items), " positive finite ",
                           "numbers, one per item."))
    }
  }
  out
}

# reverse_items that are not members of the scale declaring them.
sframe_scale_reverse_problems <- function(scale) {
  stray <- setdiff(as.character(scale$reverse_items %||% character(0)),
                   as.character(scale$items))
  if (length(stray) == 0) return(character(0))
  paste0("Scale '", as.character(scale$id %||% "?")[1], "' lists ",
         paste0("'", stray, "'", collapse = ", "),
         " in reverse_items, which are not among its items. Reversal applies ",
         "within the scale that declares it.")
}
