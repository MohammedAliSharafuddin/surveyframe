# Outranking graph for an ELECTRE I result

ELECTRE I's result is a relation, not a score, so it is drawn as Roy
(1968) draws it: 1 point per alternative, an arrow from each alternative
to every alternative it outranks, and the kernel marked by filled
points. Alternatives sit on a circle in rank order, clockwise from the
top.

## Usage

``` r
sframe_plot_electre_graph(result, palette = c("web", "print"))
```

## Arguments

- result:

  An `electre` result list from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
  carrying `outranking`, `kernel` and `alternatives`.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` when the result carries no relation.

## See also

[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md)

Other Model and decision charts:
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md),
[`sframe_plot_dematel_influence()`](https://surveyframe.org/reference/sframe_plot_dematel_influence.md),
[`sframe_plot_efa_loadings()`](https://surveyframe.org/reference/sframe_plot_efa_loadings.md),
[`sframe_plot_efa_scree()`](https://surveyframe.org/reference/sframe_plot_efa_scree.md),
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
  sframe_plot_electre_graph(res$RQ10)
}
# }
```
