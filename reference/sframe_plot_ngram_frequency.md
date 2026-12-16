# N-gram-frequency plot: horizontal bar

Top 20 n-grams from an `ngram_freq` result as a horizontal bar chart,
drawn as the bar chart of
[`sframe_plot_term_frequency()`](https://surveyframe.org/reference/sframe_plot_term_frequency.md)
is. Unlike that function, it has no word-cloud mode and no faceting by
group.

## Usage

``` r
sframe_plot_ngram_frequency(result, palette = c("web", "print"))
```

## Arguments

- result:

  An `ngram_freq` result list from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md).

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` when the result carries no table.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
[`sframe_ngram_frequency()`](https://surveyframe.org/reference/sframe_ngram_frequency.md)

Other Text charts:
[`sframe_plot_cooccurrence()`](https://surveyframe.org/reference/sframe_plot_cooccurrence.md),
[`sframe_plot_cooccurrence_network()`](https://surveyframe.org/reference/sframe_plot_cooccurrence_network.md),
[`sframe_plot_sentiment()`](https://surveyframe.org/reference/sframe_plot_sentiment.md),
[`sframe_plot_term_frequency()`](https://surveyframe.org/reference/sframe_plot_term_frequency.md),
[`sframe_plot_topics()`](https://surveyframe.org/reference/sframe_plot_topics.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE)) {
  demo <- sframe_demo("open_text")
  res <- run_analysis_plan(demo$responses, demo$instrument)
  sframe_plot_ngram_frequency(res$RQ2)
}
# }
```
