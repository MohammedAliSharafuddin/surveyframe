# tests/testthat/test-count-axis.R
#
# A chart of counts marks whole numbers only. With 1 or 2 answers the axis
# used to read 0.00, 0.25, 0.50, which no count can be. A table given
# weighted counts keeps its decimals. Invented data only.

skip_if_not_installed("ggplot2")

count_ticks <- function(p, axis = "y") {
  b <- ggplot2::ggplot_build(p)
  out <- lapply(b$layout$panel_params, function(q) q[[axis]]$get_breaks())
  out <- unlist(out)
  out[!is.na(out)]
}
expect_whole <- function(ticks) {
  expect_gte(length(ticks), 2)
  expect_equal(ticks, round(ticks))
}
freq_table <- function(n, labels = c("No", "Yes")) {
  data.frame(Value = labels, Code = seq_along(labels), Frequency = rep_len(n, length(labels)))
}

test_that("a frequency chart marks whole numbers at 1, 4 and 200 answers", {
  for (n in c(1, 2, 4, 200)) {
    ticks <- count_ticks(sframe_plot_frequency(list(table = freq_table(n), variable = "q1")))
    expect_whole(ticks)
    expect_lte(length(ticks), 8)
    expect_true(0 %in% ticks)
  }
})

test_that("a flipped and a faceted frequency chart mark whole numbers", {
  long <- freq_table(1, c("An answer that runs well past the limit", "Another answer that is just as long"))
  p <- sframe_plot_frequency(list(table = long, variable = "q1"))
  expect_s3_class(p$coordinates, "CoordFlip")
  # coord_flip() draws the counts along x.
  expect_whole(count_ticks(p, "x"))
  two <- rbind(cbind(Variable = "a", freq_table(1)), cbind(Variable = "b", freq_table(2)))
  expect_whole(count_ticks(sframe_plot_frequency(list(table = two))))
})

test_that("weighted counts keep their decimals", {
  ticks <- count_ticks(sframe_plot_frequency(list(table = freq_table(c(0.4, 0.7)), variable = "q1")))
  expect_true(any(ticks != round(ticks)))
})

test_that("the other charts of counts mark whole numbers too", {
  cs <- sframe_choice_set("yn", values = c(0, 1), labels = c("No", "Yes"))
  expect_whole(count_ticks(sframe_plot_item_chart(
    list(id = "smoke", label = "Smoke?", type = "single_choice"), 1, cs)))
  expect_whole(count_ticks(sframe_plot_item_chart(
    list(id = "age", label = "Age?", type = "numeric"), c(20, 35), NULL)))
  expect_whole(count_ticks(sframe_plot_scale_chart(c(2.5, 4), "Trust")))
  tab <- as.data.frame.matrix(table(c("a", "b"), c("x", "y")))
  expect_whole(count_ticks(sframe_plot_crosstab(list(table = tab, vars = c("g", "h")))))
  # Percentages are not counts.
  pct <- cbind(g = c("a", "b"), data.frame(x = c(0.4, 0), y = c(0, 0.6)))
  ticks <- count_ticks(sframe_plot_crosstab(list(table = tab, vars = c("g", "h"), percent = "row", percent_table = pct)))
  expect_true(any(ticks != round(ticks)))
})
