# Missing-data report plot: missingness rate by item

Draws the share of missing answers for each item, highest first.

## Usage

``` r
sframe_plot_missingness(x, palette = c("web", "print"))
```

## Arguments

- x:

  An `sframe_missing_data_report` object from
  [`sframe_missing_data_results()`](https://surveyframe.org/reference/sframe_missing_data_results.md).

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object. When no item has missing values, this is a short "no
missing responses" message.

## See also

[`sframe_missing_data_results()`](https://surveyframe.org/reference/sframe_missing_data_results.md)

Other Item and scale charts:
[`plot.sframe_analysis_results()`](https://surveyframe.org/reference/plot.sframe_analysis_results.md),
[`sframe_plot_correlation_matrix()`](https://surveyframe.org/reference/sframe_plot_correlation_matrix.md),
[`sframe_plot_descriptives()`](https://surveyframe.org/reference/sframe_plot_descriptives.md),
[`sframe_plot_likert_matrix()`](https://surveyframe.org/reference/sframe_plot_likert_matrix.md),
[`sframe_plot_likert_scale()`](https://surveyframe.org/reference/sframe_plot_likert_scale.md),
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
  demo <- sframe_demo("first_survey")
  mr <- sframe_missing_data_results(demo$responses, demo$instrument)
  sframe_plot_missingness(mr)
}
# }
```
