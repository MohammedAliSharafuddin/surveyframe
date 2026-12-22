# R/plot_size.R
#
# A chart's size worked out from what it draws. Every chart used to be saved
# at 7.2 by 4.2 inches whatever it held, so a bar chart of 15 categories
# crowded its labels and a chart of 2 bars sat in a wide empty frame. The
# rule here reads the built chart: the categories on each discrete axis, the
# longest label after wrapping, whether the bars run across, and the facets.
# A size the user states always wins.

# The categories, label lines and label width on a built chart's discrete
# axes, and its facet grid.
sframe_plot_layout <- function(gg) {
  out <- list(kx = 0L, ky = 0L, lines_x = 1L, chars_y = 0L, cols = 1L, rows = 1L)
  b <- tryCatch(ggplot2::ggplot_build(gg), error = function(e) NULL)
  if (is.null(b)) return(out)
  pp <- b$layout$panel_params[[1]]
  labs <- function(axis) {
    sc <- pp[[axis]]
    if (is.null(sc) || !inherits(sc, "ViewScale") || !isTRUE(sc$is_discrete())) return(NULL)
    l <- tryCatch(sc$get_labels(), error = function(e) NULL)
    as.character(unlist(l))
  }
  lx <- labs("x"); ly <- labs("y")
  if (length(lx)) {
    out$kx <- length(lx)
    out$lines_x <- max(1L, lengths(strsplit(lx, "\n", fixed = TRUE)))
  }
  if (length(ly)) {
    out$ky <- length(ly)
    out$chars_y <- max(0L, nchar(unlist(strsplit(ly, "\n", fixed = TRUE))))
  }
  lay <- b$layout$layout
  if (is.data.frame(lay) && nrow(lay)) {
    out$cols <- max(1L, lay$COL)
    out$rows <- max(1L, lay$ROW)
  }
  out
}

# Width and height in inches. A discrete x axis widens the chart by about
# half an inch a category past 6, and a label wrapped onto more lines adds
# height for them. A discrete y axis (horizontal bars) adds a third of an
# inch of height a category past 8, and room on the left for long labels.
# Facets multiply the panel size. The result stays within 4 to 12 inches
# wide and 3 to 12 tall.
sframe_plot_size <- function(gg, width = NULL, height = NULL, base = c(7.2, 4.2)) {
  if (!is.null(width) && !is.null(height)) return(c(width = width, height = height))
  if (!inherits(gg, "ggplot") || !requireNamespace("ggplot2", quietly = TRUE)) {
    return(c(width = width %||% base[1], height = height %||% base[2]))
  }
  lay <- sframe_plot_layout(gg)
  w <- base[1]; h <- base[2]
  if (lay$kx > 6L) w <- w + 0.5 * (lay$kx - 6L)
  if (lay$lines_x > 2L) h <- h + 0.18 * (lay$lines_x - 2L)
  if (lay$ky > 8L) h <- h + 0.32 * (lay$ky - 8L)
  if (lay$chars_y > 24L) w <- w + 0.06 * (lay$chars_y - 24L)
  if (lay$cols > 1L) w <- max(w, 3.2 * lay$cols)
  if (lay$rows > 1L) h <- max(h, 2.6 * lay$rows)
  w <- min(max(w, 4), 12)
  h <- min(max(h, 3), 12)
  c(width = width %||% round(w, 1), height = height %||% round(h, 1))
}
