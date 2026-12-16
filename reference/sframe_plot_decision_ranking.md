# Ranked dot plot for a decision-family result

The shared chart for every MCDM ranking method and for AHP and ANP
weights: 1 dot per alternative (or criterion) at its score, ordered by
rank with the first at the top, and the value printed beside it. A dot
plot shows close scores apart where bars from 0 hide the differences, so
its axis need not start at 0. The score is the method's headline
quantity (a closeness coefficient, VIKOR's Q, a net flow, a weight), and
the axis takes its label from the result. VIKOR's Q is plotted as Q,
lower is better. ELECTRE I is drawn as an outranking graph instead, by
[`sframe_plot_electre_graph()`](https://surveyframe.org/reference/sframe_plot_electre_graph.md).

## Usage

``` r
sframe_plot_decision_ranking(result, palette = c("web", "print"))
```

## Arguments

- result:

  A decision-family result list from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
  carrying either `scores` and `alternatives` or a ranking `table`.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` when the result carries no ranking.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Model and decision charts:
[`sframe_plot_dematel_influence()`](https://surveyframe.org/reference/sframe_plot_dematel_influence.md),
[`sframe_plot_efa_loadings()`](https://surveyframe.org/reference/sframe_plot_efa_loadings.md),
[`sframe_plot_efa_scree()`](https://surveyframe.org/reference/sframe_plot_efa_scree.md),
[`sframe_plot_electre_graph()`](https://surveyframe.org/reference/sframe_plot_electre_graph.md),
[`sframe_plot_group_comparison()`](https://surveyframe.org/reference/sframe_plot_group_comparison.md),
[`sframe_plot_interaction()`](https://surveyframe.org/reference/sframe_plot_interaction.md),
[`sframe_plot_paired_comparison()`](https://surveyframe.org/reference/sframe_plot_paired_comparison.md),
[`sframe_plot_regression_diagnostics()`](https://surveyframe.org/reference/sframe_plot_regression_diagnostics.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE)) {
  demo <- sframe_demo("mcdm_choice")
  res <- run_analysis_plan(demo$responses, demo$instrument)
  sframe_plot_decision_ranking(res$RQ4)
}
# }
```
