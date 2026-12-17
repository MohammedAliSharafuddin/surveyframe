# R/studio_explore.R
#
# SurveyStudio's Explore screen. A matrix question has no column of its own:
# each row answers in its own column, <matrix id>__<row>. Explore's Items
# view looked for a column named after the question and showed "No data for
# this item" for every matrix question, however many answers it had.

# The answer counts of 1 matrix question, 1 row per matrix row and answer
# value, from the <id>__<row> columns. Values are the choice set's, in its
# order, so an answer nobody gave still shows with a count of 0. Returns an
# empty data frame when no row column is in the data.
sframe_studio_matrix_counts <- function(item, data, choice_set = NULL) {
  rows <- as.character(item$matrix_items %||% character(0))
  cols <- paste0(item$id, "__", rows)
  have <- cols %in% names(data)
  if (!length(rows) || !any(have)) {
    return(data.frame(row = character(0), row_label = character(0),
                      value = character(0),
                      label = character(0), count = integer(0),
                      percent = numeric(0), stringsAsFactors = FALSE))
  }
  rows <- rows[have]
  cols <- cols[have]
  row_text <- sframe_matrix_row_text(item, rows)
  if (!is.null(choice_set) && length(choice_set$values)) {
    values <- as.character(choice_set$values)
    labels <- as.character(choice_set$labels %||% choice_set$values)
  } else {
    values <- sort(unique(stats::na.omit(unlist(lapply(cols, function(cl) {
      as.character(data[[cl]])
    }), use.names = FALSE))))
    labels <- values
  }
  out <- do.call(rbind, lapply(seq_along(rows), function(k) {
    x <- as.character(data[[cols[k]]])
    counts <- as.integer(table(factor(x, levels = values)))
    total <- sum(!is.na(x) & x %in% values)
    data.frame(row = rows[k], row_label = row_text[k], value = values,
               label = labels,
               count = counts,
               percent = if (total > 0) 100 * counts / total else 0,
               stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

# The choices of Explore's Select item list: each item's id and its whole
# label. The label used to be cut at 40 characters, so a question read "How
# would you rate each part of the cour" (finding 97). The list wraps a long
# label onto a second line.
sframe_studio_item_choices <- function(items) {
  ids <- vapply(items, function(i) as.character(i$id %||% "")[1], character(1))
  labs <- vapply(items, function(i) {
    lab <- trimws(as.character(i$label %||% "")[1])
    if (is.na(lab) || !nzchar(lab)) i$id else paste0(i$id, ": ", lab)
  }, character(1))
  stats::setNames(ids, labs)
}
