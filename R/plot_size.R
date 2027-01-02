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
  out <- list(kx = 0L, ky = 0L, lines_x = 1L, chars_y = 0L, cols = 1L, rows = 1L, x_axis = NULL)
  b <- tryCatch(ggplot2::ggplot_build(gg), error = function(e) NULL)
  if (is.null(b)) return(out)
  out$x_axis <- .sframe_x_axis(gg, b)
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
# Facets multiply the panel size. X axis labels turned upright and a caption of
# 3 lines or more add the height they take. The result stays within 4 to 12
# inches wide and 3 to 12 tall.
sframe_plot_size <- function(gg, width = NULL, height = NULL, base = c(7.2, 4.2),
                             lay = NULL) {
  if (!is.null(width) && !is.null(height)) return(c(width = width, height = height))
  if (!inherits(gg, "ggplot") || !requireNamespace("ggplot2", quietly = TRUE)) {
    return(c(width = width %||% base[1], height = height %||% base[2]))
  }
  lay <- lay %||% sframe_plot_layout(gg)
  w <- base[1]; h <- base[2]
  if (lay$kx > 6L) w <- w + 0.5 * (lay$kx - 6L)
  if (lay$lines_x > 2L) h <- h + 0.18 * (lay$lines_x - 2L)
  if (lay$ky > 8L) h <- h + 0.32 * (lay$ky - 8L)
  if (lay$chars_y > 24L) w <- w + 0.06 * (lay$chars_y - 24L)
  if (lay$cols > 1L) w <- max(w, 3.2 * lay$cols)
  if (lay$rows > 1L) h <- max(h, 2.6 * lay$rows)
  w <- min(max(w, 4), 12)
  h <- h + sframe_turned_height(lay$x_axis, width %||% w) * lay$rows + sframe_caption_height(gg)
  h <- min(max(h, 3), 12)
  c(width = width %||% round(w, 1), height = height %||% round(h, 1))
}

# ---------------------------------------------------------------------------
# Category labels on an x axis: level where they fit side by side, upright
# where they do not.

# Inches each label takes along its widest line, at the 9.6 point axis text of
# theme_surveyframe(). A share of the point size for each kind of letter, as
# Helvetica has them, and an eighth more, since DejaVu Sans, what many Linux
# machines draw with, is that much wider. No device is opened to measure.
sframe_axis_width <- function(labels) {
  vapply(strsplit(as.character(labels), "\n", fixed = TRUE), function(lines) {
    em <- vapply(strsplit(lines, ""), function(ch) {
      sum(ifelse(nchar(ch, type = "width") > 1L, 1,
          ifelse(grepl("[ijlftI.,:;'|!() -]", ch), 0.3,
          ifelse(grepl("[mwMW@%]", ch), 0.88,
          ifelse(grepl("[A-Z]", ch), 0.69,
          ifelse(grepl("[sckvxyzr]", ch), 0.5, 0.56))))))
    }, numeric(1))
    max(0, em) * 1.125 * 9.6 / 72
  }, numeric(1))
}
# Inches left between 2 level labels.
.sframe_axis_gap <- 0.05
# Inches one line of axis text takes across, its gap included.
.sframe_axis_line <- 0.145
# The narrowest report figure: Quarto draws a Word figure 5 inches wide. A
# chart drawn with no size named is laid out for it.
.sframe_narrow_figure <- 5

# The x axis labels of each panel as the chart prints them, for a discrete x
# axis that runs along the bottom, with the panel columns and the width of the
# y axis labels. NULL for any other chart.
sframe_x_axis <- function(p) {
  if (!inherits(p, "ggplot") || inherits(p$coordinates, "CoordFlip")) return(NULL)
  # A chart's label functions read the instrument's labels only while the plan
  # draws. The printed chart reads none, so its own labels are measured.
  .sframe_with_plot_labels(character(0), .sframe_x_axis(
    p, tryCatch(ggplot2::ggplot_build(p), error = function(e) NULL)))
}

# The same from a chart built already.
.sframe_x_axis <- function(p, b) {
  if (is.null(b) || inherits(p$coordinates, "CoordFlip")) return(NULL)
  printed <- function(pp, axis) {
    sc <- pp[[axis]]
    if (is.null(sc) || !inherits(sc, "ViewScale")) return(NULL)
    l <- tryCatch(as.character(unlist(sc$get_labels())), error = function(e) NULL)
    if (!length(l)) return(NULL)
    l[!is.na(l)]
  }
  pps <- b$layout$panel_params
  x <- pps[[1]]$x
  if (is.null(x) || !inherits(x, "ViewScale") || !isTRUE(x$is_discrete())) return(NULL)
  labels <- lapply(pps, printed, "x")
  if (!any(lengths(labels) > 1L)) return(NULL)
  width_y <- max(0, sframe_axis_width(unlist(lapply(pps, printed, "y"))))
  lay <- b$layout$layout
  turned <- sframe_x_turned(p)
  list(labels = labels, width_y = width_y, turned = turned,
       # The labels as they read level, on lines of about 14 characters.
       level = if (turned) lapply(labels, sframe_rewrap_label, 14) else labels,
       cols = if (is.data.frame(lay) && nrow(lay)) max(1L, lay$COL) else 1L)
}

# Inches from one category to the next, by panel, on a figure `width` inches
# wide. The margins, the y axis title and its labels come off first.
sframe_x_spacing <- function(ax, width) {
  panel <- (width - 0.6 - max(0.15, ax$width_y)) / ax$cols - 0.1 * (ax$cols > 1L)
  panel / (lengths(ax$labels) + 0.2)
}

# TRUE where every label, level, fits between its neighbours.
sframe_x_fits <- function(ax, width) {
  space <- sframe_x_spacing(ax, width)
  all(vapply(seq_along(ax$level), function(i) {
    w <- sframe_axis_width(ax$level[[i]])
    length(w) < 2L || max(w[-1] + w[-length(w)]) / 2 + .sframe_axis_gap <= space[i]
  }, logical(1)))
}

# TRUE where sframe_turn_x() has turned the x axis labels of this chart.
sframe_x_turned <- function(p) {
  isTRUE(tryCatch({
    g <- if (is.list(p$guides) && !inherits(p$guides, "ggproto")) p$guides$x else p$guides$guides$x
    angle <- if (inherits(g, "ggproto")) g$params$angle else g$angle
    is.numeric(angle) && identical(as.numeric(angle)[1], 90)
  }, error = function(e) FALSE))
}

# A chart with its x axis labels level where they fit at `width` inches and
# turned to 90 degrees where they do not. A turned label takes as few lines as
# the space between 2 categories holds, so its lines do not meet the next
# label. Where even 1 line does not fit, the text gets smaller. No label is
# ever left out. A chart whose labels are level and fit is returned unchanged.
sframe_turn_x <- function(p, width = .sframe_narrow_figure, ax = sframe_x_axis(p)) {
  if (!requireNamespace("ggplot2", quietly = TRUE)) return(p)
  tryCatch(if (is.null(ax)) p else .sframe_turn_x(p, width, ax), error = function(e) p)
}

.sframe_turn_x <- function(p, width, ax) {
  rewrap <- function(chars) {
    own <- p$scales$get_scales("x")
    if (is.null(own)) return(ggplot2::scale_x_discrete(labels = function(x) sframe_rewrap_label(x, chars)))
    # A copy, since a scale is shared with the plot the caller holds.
    own <- own$clone()
    was <- own$labels
    own$labels <- function(x) sframe_rewrap_label(if (is.function(was)) was(x) else x, chars)
    own
  }
  if (sframe_x_fits(ax, width)) {
    if (!ax$turned) return(p)
    return(suppressMessages(p + rewrap(14)) + ggplot2::guides(x = ggplot2::guide_axis()) +
             ggplot2::theme(axis.text.x = ggplot2::element_text(size = ggplot2::rel(1))))
  }
  space <- min(sframe_x_spacing(ax, width))
  lines <- function(chars) max(lengths(strsplit(sframe_rewrap_label(unlist(ax$labels), chars), "\n", fixed = TRUE)))
  chars <- c(14, 20, 28, 40)
  fits <- vapply(chars, lines, numeric(1)) * .sframe_axis_line <= space
  chars <- if (any(fits)) chars[which(fits)[1]] else 40
  shrink <- min(1, space / (lines(chars) * .sframe_axis_line))
  suppressMessages(p + rewrap(chars)) + ggplot2::guides(x = ggplot2::guide_axis(angle = 90)) +
    ggplot2::theme(axis.text.x = ggplot2::element_text(size = ggplot2::rel(max(shrink, 0.5))))
}

# A label wrapped again at another width, its first breaks removed.
sframe_rewrap_label <- function(x, chars) {
  sframe_wrap_label(gsub("\n", " ", as.character(x), fixed = TRUE), chars)
}

# Inches a chart gains when its x axis labels are turned at this width: the
# longest label on its side, less the 1 line it took level.
sframe_turned_height <- function(ax, width) {
  if (is.null(ax) || sframe_x_fits(ax, width)) return(0)
  w <- max(sframe_axis_width(gsub("\n", " ", unlist(ax$labels), fixed = TRUE)))
  max(0, min(w, 3) - .sframe_axis_line)
}

# Inches for a caption of 3 lines or more, as the key of a DEMATEL map can be.
sframe_caption_height <- function(gg) {
  # A caption is always stated by the chart, so the chart is not built to read it.
  cap <- gg$labels$caption
  if (!is.character(cap) || length(cap) != 1L || is.na(cap)) return(0)
  0.15 * max(0L, lengths(strsplit(cap, "\n", fixed = TRUE)) - 2L)
}

# A chart with the size it is saved at, its x axis labels laid out for that
# size. `width` and `height` are the sizes a user states, and win.
sframe_sized_plot <- function(gg, width = NULL, height = NULL, base = c(7.2, 4.2)) {
  lay <- if (inherits(gg, "ggplot") && requireNamespace("ggplot2", quietly = TRUE)) sframe_plot_layout(gg)
  sz <- sframe_plot_size(gg, width, height, base, lay = lay)
  if (!is.null(lay)) gg <- sframe_turn_x(gg, sz[["width"]], lay$x_axis)
  list(plot = gg, width = sz[["width"]], height = sz[["height"]])
}

# The size a chart needs on the page of a Quarto report, where each figure
# starts from the format's own size. It grows only for a chart whose x axis
# labels are turned or whose caption is a key, up to the text width of an A4
# page and 8.5 inches tall. At least 2.2 inches are left for the panel, 2.8 in
# a chart with a key, and a sixth of an inch for each row of a heat map.
sframe_page_plot <- function(gg, width, height, fixed = FALSE) {
  lay <- sframe_plot_layout(gg)
  key <- sframe_caption_height(gg)
  w <- width; h <- height
  if (!fixed && !sframe_x_fits_or_none(lay$x_axis, w)) w <- max(w, sframe_pdf_figure_size[["width"]])
  turned <- sframe_turned_height(lay$x_axis, w)
  if (!fixed && key > 0) w <- max(w, sframe_pdf_figure_size[["width"]])
  if (!fixed && (turned > 0 || key > 0)) {
    h <- min(8.5, max(h, 1.5 + turned + key + max(if (key > 0) 2.8 else 2.2, 0.165 * lay$ky)))
  }
  list(plot = sframe_turn_x(gg, w, lay$x_axis), width = w, height = round(h, 1))
}

sframe_x_fits_or_none <- function(ax, width) is.null(ax) || sframe_x_fits(ax, width)

# Writes a chart sframe_page_plot() sized to a file, with the device the
# report draws its other figures with, and returns the path.
sframe_page_figure <- function(sized, stem, dev, dpi) {
  w <- sized$width; h <- sized$height
  dev <- if (isTRUE(dev %in% c("svg", "svglite", "pdf", "cairo_pdf"))) dev else "png"
  file <- paste0(stem, ".", c(svg = "svg", svglite = "svg", pdf = "pdf", cairo_pdf = "pdf", png = "png")[[dev]])
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  before <- grDevices::dev.cur()
  switch(dev,
         svg = grDevices::svg(file, width = w, height = h),
         svglite = svglite::svglite(file, width = w, height = h),
         pdf = grDevices::pdf(file, width = w, height = h),
         cairo_pdf = grDevices::cairo_pdf(file, width = w, height = h),
         png = grDevices::png(file, width = w, height = h, units = "in", res = dpi))
  on.exit({
    grDevices::dev.off()
    if (before > 1) grDevices::dev.set(before)
  })
  # Drawn without a new page: knitr listens for one, and would then print the
  # chart before this one after it.
  grid::grid.draw(ggplot2::ggplotGrob(sized$plot))
  file
}
