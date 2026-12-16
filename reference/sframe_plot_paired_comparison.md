# Paired-comparison slope plot

One line per respondent connecting their 2 paired values, shared by
`t_test_pair` and `wilcoxon_pair` (both carry
`vars = c(x_column, y_column)` on the same respondents). The standard
visual for a paired design: it shows the direction and consistency of
individual change, which a plain bar-of-means would hide.

## Usage

``` r
sframe_plot_paired_comparison(result, data, palette = c("web", "print"))
```

## Arguments

- result:

  A result list from `t_test_pair`/`wilcoxon_pair`, with
  `vars = c(x_column, y_column)`.

- data:

  The response data frame the result was computed from.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` if fewer than 2 complete pairs remain, or
ggplot2 is unavailable.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Model and decision charts:
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md),
[`sframe_plot_dematel_influence()`](https://surveyframe.org/reference/sframe_plot_dematel_influence.md),
[`sframe_plot_efa_loadings()`](https://surveyframe.org/reference/sframe_plot_efa_loadings.md),
[`sframe_plot_efa_scree()`](https://surveyframe.org/reference/sframe_plot_efa_scree.md),
[`sframe_plot_electre_graph()`](https://surveyframe.org/reference/sframe_plot_electre_graph.md),
[`sframe_plot_group_comparison()`](https://surveyframe.org/reference/sframe_plot_group_comparison.md),
[`sframe_plot_interaction()`](https://surveyframe.org/reference/sframe_plot_interaction.md),
[`sframe_plot_regression_diagnostics()`](https://surveyframe.org/reference/sframe_plot_regression_diagnostics.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE)) {
  demo <- sframe_demo("paired")
  res <- run_analysis_plan(demo$responses, demo$instrument)
  sframe_plot_paired_comparison(res$RQ1, demo$responses)
}
# }
```
