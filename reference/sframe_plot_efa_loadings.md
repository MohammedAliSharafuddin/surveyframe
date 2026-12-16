# Loadings heatmap from a fitted EFA solution

Draws each item's loading on each factor as a tile, so the item groups
behind each factor stand out.

## Usage

``` r
sframe_plot_efa_loadings(x, palette = c("web", "print"))
```

## Arguments

- x:

  An `sframe_efa_solution` object from
  [`sframe_efa_solution()`](https://surveyframe.org/reference/sframe_efa_solution.md).

- palette:

  One of `"web"` (diverging red/teal gradient) or `"print"`
  (white-to-black gradient by magnitude, with the sign shown by the
  printed label, so it stays legible in monochrome). See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object.

## See also

[`sframe_efa_solution()`](https://surveyframe.org/reference/sframe_efa_solution.md)

Other Model and decision charts:
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md),
[`sframe_plot_dematel_influence()`](https://surveyframe.org/reference/sframe_plot_dematel_influence.md),
[`sframe_plot_efa_scree()`](https://surveyframe.org/reference/sframe_plot_efa_scree.md),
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
  fit <- sframe_efa_solution(demo$responses, demo$instrument,
                       scales = c("organisation", "content"), nfactors = 2)
  sframe_plot_efa_loadings(fit)
}
# }
```
