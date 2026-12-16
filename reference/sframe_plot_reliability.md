# Reliability plot: alpha and omega by scale

Draws Cronbach's alpha and McDonald's omega for each scale side by side,
against the usual .70 threshold.

## Usage

``` r
sframe_plot_reliability(x, palette = c("web", "print"))
```

## Arguments

- x:

  An `sframe_reliability_report` object from
  [`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md).

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object.

## See also

[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md)

Other Item and scale charts:
[`plot.sframe_analysis_results()`](https://surveyframe.org/reference/plot.sframe_analysis_results.md),
[`sframe_plot_correlation_matrix()`](https://surveyframe.org/reference/sframe_plot_correlation_matrix.md),
[`sframe_plot_descriptives()`](https://surveyframe.org/reference/sframe_plot_descriptives.md),
[`sframe_plot_likert_matrix()`](https://surveyframe.org/reference/sframe_plot_likert_matrix.md),
[`sframe_plot_likert_scale()`](https://surveyframe.org/reference/sframe_plot_likert_scale.md),
[`sframe_plot_missingness()`](https://surveyframe.org/reference/sframe_plot_missingness.md),
[`sframe_plot_quality()`](https://surveyframe.org/reference/sframe_plot_quality.md),
[`sframe_plot_validity()`](https://surveyframe.org/reference/sframe_plot_validity.md),
[`sframe_plot_variable_distribution()`](https://surveyframe.org/reference/sframe_plot_variable_distribution.md),
[`sframe_plots`](https://surveyframe.org/reference/sframe_plots.md),
[`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE) &&
    requireNamespace("psych", quietly = TRUE)) {
  demo <- sframe_demo("likert_scale")
  rr <- sframe_reliability_results(demo$responses, demo$instrument, omega = FALSE)
  sframe_plot_reliability(rr)
}
# }
```
