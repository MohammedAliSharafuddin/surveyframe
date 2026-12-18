# Distribution shape by variable, standardised

One violin per variable in an
[`sframe_descriptives_results()`](https://surveyframe.org/reference/sframe_descriptives_results.md)
table, built from the underlying response data, so the reader sees the
shape that the skewness and kurtosis numbers summarise: asymmetry,
multimodality and tails. When the variables sit on different original
scales (a 5-point Likert item next to a 0-100 slider), each is
standardised (z-scored) so they share one comparable y-axis. A single
variable, or more than one on the same scale, is plotted in its own
units. Standardising is a linear transform and does not change skewness.
Each variable's axis label gives its skewness. Grouped
[`sframe_descriptives_results()`](https://surveyframe.org/reference/sframe_descriptives_results.md)
output (one row per variable per `split_by` group) is faceted by group.

## Usage

``` r
sframe_plot_descriptives(x, data, palette = c("web", "print"))
```

## Arguments

- x:

  An `sframe_descriptives_report` object from
  [`sframe_descriptives_results()`](https://surveyframe.org/reference/sframe_descriptives_results.md).

- data:

  The same data.frame passed to
  [`sframe_descriptives_results()`](https://surveyframe.org/reference/sframe_descriptives_results.md).
  Required, because the violins need the raw values and `x` carries the
  summary table.

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` if none of the report's variables have
enough data to draw.

## See also

[`sframe_descriptives_results()`](https://surveyframe.org/reference/sframe_descriptives_results.md)

Other Item and scale charts:
[`plot.sframe_analysis_results()`](https://surveyframe.org/reference/plot.sframe_analysis_results.md),
[`sframe_plot_correlation_matrix()`](https://surveyframe.org/reference/sframe_plot_correlation_matrix.md),
[`sframe_plot_likert_matrix()`](https://surveyframe.org/reference/sframe_plot_likert_matrix.md),
[`sframe_plot_likert_scale()`](https://surveyframe.org/reference/sframe_plot_likert_scale.md),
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
  dr <- sframe_descriptives_results(demo$responses,
                                    variables = c("org_1", "org_2", "org_3", "org_4"))
  sframe_plot_descriptives(dr, demo$responses)
}
# }
```
