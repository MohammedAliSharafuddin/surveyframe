# Prominence-relation scatter for a DEMATEL result

The dedicated DEMATEL chart: 1 point per criterion, prominence (D + R)
on x and relation (D - R) on y, with a horizontal quadrant line at
relation = 0 separating causes (above) from effects (below). Causes are
triangles and effects circles, so the 2 roles stay apart in greyscale,
and an arrow runs from a criterion to each criterion it influences at or
above the threshold, the mean of the total-relation matrix. This is
deliberately a different shape from
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md):
DEMATEL classifies criteria on 2 axes. It produces a causal map in place
of a single ranked score, so a ranking chart would misrepresent it.

## Usage

``` r
sframe_plot_dematel_influence(result, palette = c("web", "print"))
```

## Arguments

- result:

  A `dematel` result list from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
  carrying `prominence`, `relation` and `criteria`, and `total_relation`
  and `threshold` for the arrows.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` when the result lacks the DEMATEL fields to
plot.

## See also

[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md)

Other Model and decision charts:
[`sframe_plot_decision_ranking()`](https://surveyframe.org/reference/sframe_plot_decision_ranking.md),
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
  sframe_plot_dematel_influence(res$RQ3)
}
# }
```
