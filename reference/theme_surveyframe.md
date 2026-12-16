# surveyframe brand theme for ggplot2

A `theme_classic()`-based ggplot2 theme (visible axis lines, no floating
panel), verified against WCAG 2.2 contrast minimums: 4.5:1 for text, 3:1
for non-text graphical objects. Apply it to any ggplot object, including
the plots returned by
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
when `plots = TRUE`.

## Usage

``` r
theme_surveyframe(
  base_size = 12,
  base_family = "",
  palette = c("web", "print")
)
```

## Arguments

- base_size:

  Numeric. Base font size in points. Defaults to 12.

- base_family:

  Character. Base font family. Defaults to `""` (the device default).

- palette:

  One of `"web"` (brand colours, for on-screen use) or `"print"` (black,
  grey and white only, for journal-ready figures).

## Value

A ggplot2 theme object.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Item and scale charts:
[`plot.sframe_analysis_results()`](https://surveyframe.org/reference/plot.sframe_analysis_results.md),
[`sframe_plot_correlation_matrix()`](https://surveyframe.org/reference/sframe_plot_correlation_matrix.md),
[`sframe_plot_descriptives()`](https://surveyframe.org/reference/sframe_plot_descriptives.md),
[`sframe_plot_likert_matrix()`](https://surveyframe.org/reference/sframe_plot_likert_matrix.md),
[`sframe_plot_likert_scale()`](https://surveyframe.org/reference/sframe_plot_likert_scale.md),
[`sframe_plot_missingness()`](https://surveyframe.org/reference/sframe_plot_missingness.md),
[`sframe_plot_quality()`](https://surveyframe.org/reference/sframe_plot_quality.md),
[`sframe_plot_reliability()`](https://surveyframe.org/reference/sframe_plot_reliability.md),
[`sframe_plot_validity()`](https://surveyframe.org/reference/sframe_plot_validity.md),
[`sframe_plot_variable_distribution()`](https://surveyframe.org/reference/sframe_plot_variable_distribution.md),
[`sframe_plots`](https://surveyframe.org/reference/sframe_plots.md)

## Examples

``` r
library(ggplot2)
ggplot(mtcars, aes(wt, mpg)) +
  geom_point(colour = "#0E9694") +
  theme_surveyframe()
```
