# Topic-model top-terms plot: faceted bars, one facet per topic

Draws the top terms of each topic from a `topic_model_lda` or
`stm_topics` research question of
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md).
Both methods give a `$table` with the same `topic`, `term` and `beta`
columns (LDA's beta from
[`tidytext::tidy()`](https://generics.r-lib.org/reference/tidy.html),
STM's from its fitted word-topic distribution), so the plot reads either
one the same way.

## Usage

``` r
sframe_plot_topics(result, palette = c("web", "print"))
```

## Arguments

- result:

  A `topic_model_lda` or `stm_topics` result list from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md).

- palette:

  One of `"web"` (brand colours) or `"print"` (black, grey and white).
  See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

## Value

A ggplot2 object, or `NULL` when the result carries no usable table.

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
[`sframe_extract_quotes()`](https://surveyframe.org/reference/sframe_extract_quotes.md)

Other Text charts:
[`sframe_plot_cooccurrence()`](https://surveyframe.org/reference/sframe_plot_cooccurrence.md),
[`sframe_plot_cooccurrence_network()`](https://surveyframe.org/reference/sframe_plot_cooccurrence_network.md),
[`sframe_plot_ngram_frequency()`](https://surveyframe.org/reference/sframe_plot_ngram_frequency.md),
[`sframe_plot_sentiment()`](https://surveyframe.org/reference/sframe_plot_sentiment.md),
[`sframe_plot_term_frequency()`](https://surveyframe.org/reference/sframe_plot_term_frequency.md)

## Examples

``` r
# \donttest{
if (requireNamespace("ggplot2", quietly = TRUE) &&
    requireNamespace("stm", quietly = TRUE) &&
    requireNamespace("tidytext", quietly = TRUE)) {
  demo <- sframe_demo("open_text")
  res <- run_analysis_plan(demo$responses, demo$instrument)
  sframe_plot_topics(res$RQ10)
}
# }
```
