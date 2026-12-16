# Plot analysis-plan results

Draws the charts that
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
attaches when called with `plots = TRUE`. With `which` supplied, returns
that single chart. With `which` omitted, prints every attached chart in
queue order and returns the list invisibly. Regression diagnostic panels
stay on the result's `diagnostic_plots` element and are not drawn here.

## Usage

``` r
# S3 method for class 'sframe_analysis_results'
plot(x, ..., which = NULL)
```

## Arguments

- x:

  An `sframe_analysis_results` object from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md).

- ...:

  Ignored.

- which:

  A research-question number or a research question id selecting one
  chart, or NULL for all.

## Value

A ggplot2 object when `which` is supplied, otherwise an invisible named
list of ggplot2 objects keyed by research question id.

## See also

Other Item and scale charts:
[`sframe_plot_correlation_matrix()`](https://surveyframe.org/reference/sframe_plot_correlation_matrix.md),
[`sframe_plot_descriptives()`](https://surveyframe.org/reference/sframe_plot_descriptives.md),
[`sframe_plot_likert_matrix()`](https://surveyframe.org/reference/sframe_plot_likert_matrix.md),
[`sframe_plot_likert_scale()`](https://surveyframe.org/reference/sframe_plot_likert_scale.md),
[`sframe_plot_missingness()`](https://surveyframe.org/reference/sframe_plot_missingness.md),
[`sframe_plot_quality()`](https://surveyframe.org/reference/sframe_plot_quality.md),
[`sframe_plot_reliability()`](https://surveyframe.org/reference/sframe_plot_reliability.md),
[`sframe_plot_validity()`](https://surveyframe.org/reference/sframe_plot_validity.md),
[`sframe_plot_variable_distribution()`](https://surveyframe.org/reference/sframe_plot_variable_distribution.md),
[`sframe_plots`](https://surveyframe.org/reference/sframe_plots.md),
[`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md)
