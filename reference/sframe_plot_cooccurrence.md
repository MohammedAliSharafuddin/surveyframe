# Term co-occurrence heatmap

Tile heatmap of pairwise within-response term co-occurrence counts for a
`co_occurrence` result. The result's edge list (`term_a`, `term_b`, `n`)
is pivoted into a full symmetric term-by-term grid before plotting, so
each pair's tile appears twice, once on either side of the diagonal, and
the chart reads as a full grid, as
[`sframe_plot_correlation_matrix()`](https://surveyframe.org/reference/sframe_plot_correlation_matrix.md)
and
[`sframe_plot_efa_loadings()`](https://surveyframe.org/reference/sframe_plot_efa_loadings.md)
do.

## Usage

``` r
sframe_plot_cooccurrence(result, palette = c("web", "print"))
```

## Arguments

- result:

  A `co_occurrence` result list from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md).

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` when the result carries no table.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
[`sframe_term_frequency()`](https://surveyframe.org/reference/sframe_term_frequency.md)

Other Text charts:
[`sframe_plot_cooccurrence_network()`](https://surveyframe.org/reference/sframe_plot_cooccurrence_network.md),
[`sframe_plot_ngram_frequency()`](https://surveyframe.org/reference/sframe_plot_ngram_frequency.md),
[`sframe_plot_sentiment()`](https://surveyframe.org/reference/sframe_plot_sentiment.md),
[`sframe_plot_term_frequency()`](https://surveyframe.org/reference/sframe_plot_term_frequency.md),
[`sframe_plot_topics()`](https://surveyframe.org/reference/sframe_plot_topics.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE)) {
  demo <- sframe_demo("open_text")
  res <- run_analysis_plan(demo$responses, demo$instrument)
  sframe_plot_cooccurrence(res$RQ4)
}
# }
```
