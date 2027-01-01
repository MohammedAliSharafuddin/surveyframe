# tests/testthat/helper-label-boxes.R
#
# Draws a chart at the sizes the reports use and measures the box of every
# text on it, for the tests that no 2 labels print over each other. All data
# here are invented.

label_words <- c("accommodation", "infrastructure", "transportation", "communication",
                 "organisation", "certification", "documentation", "participation",
                 "registration", "administration", "environment", "international",
                 "sustainability", "responsibility", "entertainment", "establishment",
                 "neighbourhood", "collaboration", "interpretation", "recommendation",
                 "understanding", "qualification", "refurbishment", "advertisement",
                 "conservation", "consideration", "specification", "approximation",
                 "demonstration", "investigation")
# 12 words of 14 characters.
label_words14 <- c("accommodations", "infrastructure", "transportation", "communications",
                   "sustainability", "certifications", "determinations", "participations",
                   "responsibility", "administration", "recommendation", "interpretation")
label_factors <- c("Green purchasing policy", "Supplier certification", "Top management support",
                   "Staff environmental training", "Energy saving equipment",
                   "Waste separation at source", "Water reuse system", "Guest awareness campaign",
                   "Local sourcing of food", "Government incentives", "Cost of compliance",
                   "Market pressure", "Information sharing", "Logistics integration",
                   "Carbon reporting")

# The box of every text a chart draws, in inches from the corner of the figure.
label_boxes <- function(p, width, height) {
  file <- tempfile(fileext = ".png")
  grDevices::png(file, width, height, units = "in", res = 100)
  on.exit({ grDevices::dev.off(); unlink(file) })
  grid::grid.draw(ggplot2::ggplotGrob(p))
  grid::grid.force()
  drawn <- grid::grid.ls(viewports = TRUE, print = FALSE)
  out <- list()
  for (i in grep("text", drawn$name)) {
    grid::upViewport(0)
    path <- c(if (nzchar(drawn$gPath[i])) strsplit(drawn$gPath[i], "::", fixed = TRUE)[[1]], drawn$name[i])
    g <- tryCatch(grid::grid.get(do.call(grid::gPath, as.list(path)), strict = TRUE),
                  error = function(e) NULL)
    if (!inherits(g, "text")) next
    vp <- sub("^ROOT(::)?", "", drawn$vpPath[i])
    if (nzchar(vp)) grid::downViewport(vp)
    to_page <- grid::current.transform()
    n <- length(g$label)
    x <- rep_len(grid::convertX(g$x, "in", TRUE), n)
    y <- rep_len(grid::convertY(g$y, "in", TRUE), n)
    turn <- rep_len(g$rot, n) * pi / 180
    hjust <- rep_len(grid::resolveHJust(g$just, g$hjust), n)
    vjust <- rep_len(grid::resolveVJust(g$just, g$vjust), n)
    for (k in which(!is.na(g$label) & nzchar(as.character(g$label)))) {
      gp <- unclass(g$gp)
      gp <- lapply(gp[intersect(names(gp), c("fontsize", "lineheight", "font", "fontfamily"))],
                   function(v) rep_len(v, n)[k])
      one <- grid::textGrob(g$label[k], gp = do.call(grid::gpar, gp))
      w <- grid::convertWidth(grid::grobWidth(one), "in", TRUE)
      h <- grid::convertHeight(grid::grobHeight(one), "in", TRUE)
      cx <- c(0, w, w, 0) - hjust[k] * w
      cy <- c(0, 0, h, h) - vjust[k] * h
      at <- cbind(x[k] + cx * cos(turn[k]) - cy * sin(turn[k]),
                  y[k] + cx * sin(turn[k]) + cy * cos(turn[k]), 1) %*% to_page
      out[[length(out) + 1L]] <- data.frame(
        label = as.character(g$label[k]), on_axis = grepl("axis-b", vp, fixed = TRUE), turned = turn[k] != 0,
        x0 = min(at[, 1]), x1 = max(at[, 1]), y0 = min(at[, 2]), y1 = max(at[, 2]))
    }
  }
  do.call(rbind, out)
}

# The pairs of boxes that overlap, as text a failed test can print.
label_overlaps <- function(b, slack = 0.005) {
  hits <- character(0)
  for (i in seq_len(nrow(b) - 1L)) {
    j <- (i + 1L):nrow(b)
    over <- pmin(b$x1[i], b$x1[j]) - pmax(b$x0[i], b$x0[j]) > slack &
      pmin(b$y1[i], b$y1[j]) - pmax(b$y0[i], b$y0[j]) > slack
    hits <- c(hits, sprintf("'%s' on '%s'", b$label[i], b$label[j][over]))
  }
  hits
}

# A chart as each report draws it: the built-in HTML page at the size worked
# out from the chart, Quarto at the format's own figure size.
label_reports <- list(html = NULL, quarto_html = c(7, 5), pdf = c(6.2, 4.5), word = c(5, 4))
label_report_figure <- function(p, report) {
  p <- sframe_figure_plot(sframe_fit_plot(p))
  size <- label_reports[[report]]
  # Before the fix the reports drew the chart as it came.
  if (!exists("sframe_page_plot", mode = "function")) {
    size <- size %||% unname(sframe_plot_size(p))
    return(list(plot = p, width = size[1], height = size[2]))
  }
  if (is.null(size)) sframe_sized_plot(p) else sframe_page_plot(p, size[1], size[2])
}

expect_clear_labels <- function(draw, name, reports = names(label_reports),
                                palettes = c("web", "print")) {
  problems <- character(0)
  for (palette in palettes) {
    p <- draw(palette)
    for (report in reports) {
      fig <- label_report_figure(p, report)
      b <- label_boxes(fig$plot, fig$width, fig$height)
      where <- sprintf("%s, %s, %s: ", name, palette, report)
      hits <- label_overlaps(b)
      if (length(hits)) problems <- c(problems, paste0(where, length(hits), " overlaps, ", hits[1]))
      out <- b$x0 < -0.01 | b$x1 > fig$width + 0.01 | b$y0 < -0.01 | b$y1 > fig$height + 0.01
      if (any(out)) problems <- c(problems, paste0(where, "'", b$label[out][1], "' is cut at the edge"))
    }
  }
  expect_identical(problems, character(0))
}

label_cooccurrence <- function(n) {
  words <- label_words[seq_len(n)]
  set.seed(1)
  answers <- vapply(seq_len(max(12, n)), function(i) paste(sample(words, min(8, n)), collapse = " "), "")
  s <- sframe_instrument("Invented words", version = "1.0.0", components = list(
    sframe_item("Q1", "Which words matter?", type = "textarea")))
  sframe_run_co_occurrence(data.frame(Q1 = answers), list(item = "Q1"), list(top_n = as.integer(n)), s)
}

# Influence of 2 or 3 between every pair, so D + R and D - R come out close.
label_dematel <- function(n, names = label_factors[seq_len(n)]) {
  set.seed(7)
  m <- matrix(sample(2:3, n * n, TRUE), n, n)
  diag(m) <- 0
  sframe_run_dematel(data.frame(), list(), list(matrix = m, criteria = names), NULL)
}
