# tests/testthat/test-plot-size.R
#
# A chart's size from what it draws: many categories widen it, many
# horizontal bars lengthen it, and a size the user states wins.

test_that("a chart's size follows its categories", {
  skip_if_not_installed("ggplot2")
  few <- ggplot2::ggplot(data.frame(x = c("a", "b"), y = 1:2), ggplot2::aes(x, y)) + ggplot2::geom_col()
  many <- ggplot2::ggplot(data.frame(x = sprintf("c%02d", 1:14), y = 1:14), ggplot2::aes(x, y)) + ggplot2::geom_col()
  long <- ggplot2::ggplot(data.frame(x = sprintf("category %02d", 1:20), y = 1:20), ggplot2::aes(y, x)) + ggplot2::geom_col()
  s_few <- surveyframe:::sframe_plot_size(few)
  s_many <- surveyframe:::sframe_plot_size(many)
  s_long <- surveyframe:::sframe_plot_size(long)
  expect_identical(unname(s_few), c(7.2, 4.2))
  expect_identical(unname(s_many[["width"]]), 11.2)
  expect_gt(s_long[["height"]], s_few[["height"]])
  expect_identical(unname(surveyframe:::sframe_plot_size(many, width = 5, height = 3)), c(5, 3))
  expect_identical(unname(surveyframe:::sframe_plot_size(many, width = 5)[["width"]]), 5)
})

test_that("a size stays within 4 to 12 inches wide and 3 to 12 tall", {
  skip_if_not_installed("ggplot2")
  huge <- ggplot2::ggplot(data.frame(x = sprintf("c%03d", 1:60), y = 1:60), ggplot2::aes(y, x)) + ggplot2::geom_col()
  s <- surveyframe:::sframe_plot_size(huge)
  expect_lte(s[["height"]], 12)
  expect_lte(s[["width"]], 12)
})
