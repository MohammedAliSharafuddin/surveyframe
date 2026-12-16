# Two-way ANOVA interaction plot

The mean of the outcome in each cell of a two-factor design, drawn as
one line per level of the second factor across the levels of the first,
with 95% confidence intervals. Lines that run apart or cross show an
interaction, and parallel lines show none. Each line has its own colour,
line type and point shape, so the levels stay apart in greyscale, and
the legend names the second factor and its levels by their labels.

## Usage

``` r
sframe_plot_interaction(result, data, palette = c("web", "print"))
```

## Arguments

- result:

  An `anova_two` result from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
  with `vars = c(factor1, factor2, outcome)`.

- data:

  The response data frame the result was computed from.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` if fewer than 2 cells have answers. The
plotted means and intervals equal those in `result$cell_means`.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Model and decision charts:
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md),
[`sframe_plot_dematel_influence()`](https://surveyframe.org/reference/sframe_plot_dematel_influence.md),
[`sframe_plot_efa_loadings()`](https://surveyframe.org/reference/sframe_plot_efa_loadings.md),
[`sframe_plot_efa_scree()`](https://surveyframe.org/reference/sframe_plot_efa_scree.md),
[`sframe_plot_electre_graph()`](https://surveyframe.org/reference/sframe_plot_electre_graph.md),
[`sframe_plot_group_comparison()`](https://surveyframe.org/reference/sframe_plot_group_comparison.md),
[`sframe_plot_paired_comparison()`](https://surveyframe.org/reference/sframe_plot_paired_comparison.md),
[`sframe_plot_regression_diagnostics()`](https://surveyframe.org/reference/sframe_plot_regression_diagnostics.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE)) {
  demo <- sframe_demo("multi_group")
  res <- run_analysis_plan(demo$responses, demo$instrument)
  two_way <- Filter(function(r) identical(r$test, "anova_two"), res)[[1]]
  sframe_plot_interaction(two_way, demo$responses)
}
# }
```
