# Grouped diverging chart for a scale's Likert items

*Separate* Likert items that make up one
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md)
(unlike a `"matrix"` item's rows, which are one question) are, by
default, each reported as their own single-item diverging chart. That
scatters a related batch of items (a satisfaction scale's 2 or 3 items,
say) across separate charts. This function draws them the way a Likert
matrix is reported: 1 grouped chart, 1 diverging bar per item, sharing
an x scale and a legend. Applies only when every item in the scale
shares the same choice set. Scales that mix response scales fall back to
one chart per item.

## Usage

``` r
sframe_plot_likert_scale(
  items,
  data,
  choice_set,
  title,
  palette = c("web", "print")
)
```

## Arguments

- items:

  A list of `"likert"` sframe items belonging to one scale, in display
  order.

- data:

  The response data.frame, with one column per item id.

- choice_set:

  The shared choice set object (`values`, `labels`).

- title:

  Chart title, typically the scale's label.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` if no item has response data.

## See also

[`sframe_plot_likert_matrix()`](https://surveyframe.org/reference/sframe_plot_likert_matrix.md),
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md)

Other Item and scale charts:
[`plot.sframe_analysis_results()`](https://surveyframe.org/reference/plot.sframe_analysis_results.md),
[`sframe_plot_correlation_matrix()`](https://surveyframe.org/reference/sframe_plot_correlation_matrix.md),
[`sframe_plot_descriptives()`](https://surveyframe.org/reference/sframe_plot_descriptives.md),
[`sframe_plot_likert_matrix()`](https://surveyframe.org/reference/sframe_plot_likert_matrix.md),
[`sframe_plot_missingness()`](https://surveyframe.org/reference/sframe_plot_missingness.md),
[`sframe_plot_quality()`](https://surveyframe.org/reference/sframe_plot_quality.md),
[`sframe_plot_reliability()`](https://surveyframe.org/reference/sframe_plot_reliability.md),
[`sframe_plot_validity()`](https://surveyframe.org/reference/sframe_plot_validity.md),
[`sframe_plot_variable_distribution()`](https://surveyframe.org/reference/sframe_plot_variable_distribution.md),
[`sframe_plots`](https://surveyframe.org/reference/sframe_plots.md),
[`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE)) {
  demo <- sframe_demo("likert_scale")
  scale <- sframe_get_scales(demo$instrument)[["organisation"]]
  items <- sframe_get_items(demo$instrument)[scale$items]
  agree <- sframe_get_choice_sets(demo$instrument)[["agree5"]]
  sframe_plot_likert_scale(items, demo$responses, agree, scale$label)
}
# }
```
