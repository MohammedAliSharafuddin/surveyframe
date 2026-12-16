# tests/testthat/test-figure-legend-size.R
#
# A group comparison's boxplot and a paired chart turn their legend off on
# the scale (guide = "none"), since the x axis already names the groups.
# The chart fit used to read only guides(), so it put the legend back with
# the raw title "group". The legend titles now name the question, the fit
# keeps a legend the scale hides, the upright axis title wraps to the
# figure's height, and the PDF report draws its charts at the page's text
# width and 4.5 inches tall, where Quarto's 5.5 by 3.5 inch default
# squeezed them.

skip_if_not_installed("ggplot2")

shows_legend <- function(p) {
  g <- ggplot2::ggplot_gtable(ggplot2::ggplot_build(p))
  boxes <- g$grobs[grepl("guide-box", g$layout$name)]
  length(boxes) > 0 && !all(vapply(boxes, function(b) inherits(b, "zeroGrob"), logical(1)))
}

plan_plot <- function(demo, test) {
  d <- sframe_demo(demo, preview = FALSE)
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument, plots = TRUE))
  Filter(function(r) identical(r$test, test), res)[[1]]$plot
}

test_that("a group comparison chart names the groups' question and shows no legend", {
  p <- plan_plot("two_group", "t_test_ind")
  labs <- surveyframe:::sframe_plot_labs(p)
  expect_identical(labs$fill, "How did you attend?")
  expect_false(shows_legend(p))
  expect_false(shows_legend(sframe_figure_plot(p)))
  expect_true(surveyframe:::sframe_guide_hidden(p, "fill"))
})

test_that("a paired chart shows no legend that repeats its x axis", {
  p <- plan_plot("paired", "t_test_pair")
  expect_identical(surveyframe:::sframe_plot_labs(p)$colour, "Condition")
  expect_false(shows_legend(p))
})

test_that("a chart whose legend carries meaning keeps it", {
  p <- plan_plot("multi_group", "anova_two")
  expect_true(shows_legend(p))
})

test_that("the upright axis title wraps to the figure's height", {
  p <- plan_plot("two_group", "t_test_ind")
  expect_identical(surveyframe:::sframe_plot_labs(p)$y, "How many sessions\ndid you attend?")
  wide <- surveyframe:::sframe_fit_plot(
    ggplot2::ggplot(data.frame(a = 1, b = 1), ggplot2::aes(.data$a, .data$b)) +
      ggplot2::labs(y = "How many sessions did you attend?") + ggplot2::coord_flip(),
    width = 6.5, height = 4)
  # Flipped, the y title runs across the page and keeps its 1 line.
  expect_identical(surveyframe:::sframe_plot_labs(wide)$y, "How many sessions did you attend?")
})

test_that("the PDF report draws its charts at the text width and 4.5 inches tall", {
  d <- sframe_demo("two_group", preview = FALSE)
  old_chunk <- knitr::opts_chunk$get()
  old_to <- knitr::opts_knit$get("rmarkdown.pandoc.to")
  on.exit({
    knitr::opts_chunk$restore(old_chunk)
    knitr::opts_knit$set(rmarkdown.pandoc.to = old_to)
  }, add = TRUE)
  size_for <- function(to) {
    knitr::opts_chunk$restore(old_chunk)
    knitr::opts_knit$set(rmarkdown.pandoc.to = to)
    sframe_report_data(instrument = d$instrument, data = d$responses, show_code = FALSE)
    c(knitr::opts_chunk$get("fig.width"), knitr::opts_chunk$get("fig.height"))
  }
  expect_identical(size_for("latex"), c(6.2, 4.5))
  expect_identical(size_for("typst"), c(6.2, 4.5))
  expect_identical(size_for("docx"), c(old_chunk$fig.width, old_chunk$fig.height))
})
