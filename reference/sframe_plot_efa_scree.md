# Scree plot from an EFA readiness report

Plots the parallel-analysis eigenvalues from
[`sframe_efa_readiness_results()`](https://surveyframe.org/reference/sframe_efa_readiness_results.md)
(both the observed factor-analysis eigenvalues and the simulated
comparison line), with the suggested factor count marked.

## Usage

``` r
sframe_plot_efa_scree(x, palette = c("web", "print"))
```

## Arguments

- x:

  An `sframe_efa_report` object from
  [`sframe_efa_readiness_results()`](https://surveyframe.org/reference/sframe_efa_readiness_results.md).

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object.

## See also

[`sframe_efa_readiness_results()`](https://surveyframe.org/reference/sframe_efa_readiness_results.md)

Other Model and decision charts:
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md),
[`sframe_plot_dematel_influence()`](https://surveyframe.org/reference/sframe_plot_dematel_influence.md),
[`sframe_plot_efa_loadings()`](https://surveyframe.org/reference/sframe_plot_efa_loadings.md),
[`sframe_plot_electre_graph()`](https://surveyframe.org/reference/sframe_plot_electre_graph.md),
[`sframe_plot_group_comparison()`](https://surveyframe.org/reference/sframe_plot_group_comparison.md),
[`sframe_plot_interaction()`](https://surveyframe.org/reference/sframe_plot_interaction.md),
[`sframe_plot_paired_comparison()`](https://surveyframe.org/reference/sframe_plot_paired_comparison.md),
[`sframe_plot_regression_diagnostics()`](https://surveyframe.org/reference/sframe_plot_regression_diagnostics.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE) &&
    requireNamespace("psych", quietly = TRUE)) {
  demo <- sframe_demo("factor_structure")
  er <- sframe_efa_readiness_results(demo$responses, demo$instrument)
  sframe_plot_efa_scree(er)
}
# }
```
