# tests/testthat/helper-report-speed.R
#
# Every number in a set of analysis results, keyed by research question and
# by the path to it, so 2 runs can be compared number by number. Charts,
# fitted model objects and the data are left out. Numeric columns of a table
# are kept up to 500 rows.

sframe_speed_numbers <- function(results) {
  out <- list()
  skip <- c("plot", "plots", "data", "model", "fit", "object", "raw")
  walk <- function(x, path) {
    if (inherits(x, c("gg", "ggplot", "recordedplot", "htmlwidget", "formula",
                      "environment", "function"))) return(invisible())
    if (is.data.frame(x)) {
      if (nrow(x) > 500) return(invisible())
      for (col in names(x)) {
        v <- x[[col]]
        if (is.numeric(v) && !is.factor(v)) {
          out[[paste0(path, "$", col)]] <<- unname(as.numeric(v))
        }
      }
      return(invisible())
    }
    if (is.list(x) && !is.object(x) || inherits(x, "sframe_analysis_results")) {
      nms <- names(x) %||% rep("", length(x))
      for (k in seq_along(x)) {
        nm <- if (nzchar(nms[k])) nms[k] else paste0("[[", k, "]]")
        if (nm %in% skip) next
        walk(x[[k]], paste0(path, "$", nm))
      }
      return(invisible())
    }
    if (is.list(x)) {
      for (k in seq_along(x)) {
        nm <- names(x)[k] %||% paste0("[[", k, "]]")
        if (!is.na(nm) && !nm %in% skip) walk(x[[k]], paste0(path, "$", nm))
      }
      return(invisible())
    }
    if ((is.numeric(x) || is.logical(x) && length(x) > 0 && all(is.na(x))) &&
        !is.factor(x) && length(x) <= 500) {
      out[[path]] <<- unname(as.numeric(x))
    }
    invisible()
  }
  walk(unclass(results), "")
  out
}

# Differences between 2 sets of numbers from sframe_speed_numbers(), larger
# than floating-point noise (1e-10 relative), as "key: before | after".
sframe_speed_differences <- function(before, after, tolerance = 1e-10) {
  keys <- intersect(names(before), names(after))
  bad <- character(0)
  for (k in keys) {
    a <- before[[k]]; b <- after[[k]]
    fin <- is.finite(a)
    same <- length(a) == length(b) && identical(fin, is.finite(b)) &&
      identical(a[!fin], b[!fin]) &&
      all(abs(a[fin] - b[fin]) <= tolerance * pmax(1, abs(a[fin])))
    if (!isTRUE(same)) {
      bad <- c(bad, sprintf("%s: %s | %s", k,
                            paste(utils::head(signif(a, 8), 4), collapse = " "),
                            paste(utils::head(signif(b, 8), 4), collapse = " ")))
    }
  }
  bad
}
