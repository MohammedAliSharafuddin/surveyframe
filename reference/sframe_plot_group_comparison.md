# Group-comparison boxplot

Boxplot with jittered points for a `t_test_ind`, `mann_whitney`,
`kruskal_wallis` or `anova_one` research question, whose result carries
`vars = c(group_column, outcome_column)`. The 4 tests compare the same
thing, an outcome split by a grouping factor, so 1 chart serves them
all.

## Usage

``` r
sframe_plot_group_comparison(result, data, palette = c("web", "print"))
```

## Arguments

- result:

  A result list from one of the 4 methods above, with
  `vars = c(group_column, outcome_column)`.

- data:

  The response data frame the result was computed from.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` if the columns are missing, fewer than 2
groups remain after removing missing values, or ggplot2 is unavailable.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Model and decision charts:
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md),
[`sframe_plot_dematel_influence()`](https://surveyframe.org/reference/sframe_plot_dematel_influence.md),
[`sframe_plot_efa_loadings()`](https://surveyframe.org/reference/sframe_plot_efa_loadings.md),
[`sframe_plot_efa_scree()`](https://surveyframe.org/reference/sframe_plot_efa_scree.md),
[`sframe_plot_electre_graph()`](https://surveyframe.org/reference/sframe_plot_electre_graph.md),
[`sframe_plot_interaction()`](https://surveyframe.org/reference/sframe_plot_interaction.md),
[`sframe_plot_paired_comparison()`](https://surveyframe.org/reference/sframe_plot_paired_comparison.md),
[`sframe_plot_regression_diagnostics()`](https://surveyframe.org/reference/sframe_plot_regression_diagnostics.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE)) {
  demo <- sframe_demo("two_group")
  res <- run_analysis_plan(demo$responses, demo$instrument)
  sframe_plot_group_comparison(res$RQ1, demo$responses)
}
# }
```
