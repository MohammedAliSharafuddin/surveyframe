# Fit an LDA topic model on open-ended text

Cleans the text item via
[`sframe_clean_text()`](https://surveyframe.org/reference/sframe_clean_text.md),
tokenises with the tokeniser that
[`sframe_term_frequency()`](https://surveyframe.org/reference/sframe_term_frequency.md)
uses, so both apply the same cleaning and stop-word rules, casts the
token counts to a document-term matrix with
[`tidytext::cast_dtm()`](https://juliasilge.github.io/tidytext/reference/document_term_casters.html),
and fits
[`topicmodels::LDA()`](https://rdrr.io/pkg/topicmodels/man/lda.html).

## Usage

``` r
sframe_run_topic_model_lda(data, roles, options, instrument)
```

## Arguments

- data:

  A data.frame of responses.

- roles:

  A list with `item`, the text/textarea item id.

- options:

  A list with `k` (topic count, default `4L`, which is a demonstration
  value to tune for real data: see the topic modelling section of
  [`vignette("text-analysis")`](https://surveyframe.org/articles/text-analysis.md)
  for
  [`topicmodels::perplexity()`](https://rdrr.io/pkg/topicmodels/man/perplexity.html)-based
  selection), `seed` (default `42L`), `stop_words` (passed through to
  the tokeniser).

- instrument:

  Optional `sframe` instrument, passed to
  [`sframe_clean_text()`](https://surveyframe.org/reference/sframe_clean_text.md)
  for item-type validation.

## Value

A runner-contract result list: `test = "topic_model_lda"`, `table`
(topic/term/beta/rank, top 10 terms per topic), `fit` (a runtime-only
list holding the LDA model object and the mapping from document rows to
respondents needed by
[`sframe_extract_quotes()`](https://surveyframe.org/reference/sframe_extract_quotes.md)),
`apa`, `prompt`. On failure:
`list(test = "topic_model_lda", error = <message>)`.
