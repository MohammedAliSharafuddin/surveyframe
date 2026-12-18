# Define a scored scale

Creates a scale definition that groups items and specifies how composite
scores are computed. The scale carries scoring rules used by
[`score_scales()`](https://surveyframe.org/reference/score_scales.md)
and measurement structure used by
[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md),
[`sframe_item_results()`](https://surveyframe.org/reference/sframe_item_results.md)
and
[`sframe_syntax_cfa()`](https://surveyframe.org/reference/sframe_syntax_cfa.md).

## Usage

``` r
sframe_scale(
  id,
  label,
  items,
  method = c("mean", "sum"),
  min_valid = NULL,
  reverse_items = NULL,
  weights = NULL
)
```

## Arguments

- id:

  Character. A unique identifier for this scale. Referenced in the
  `scale_id` argument of
  [`sframe_item()`](https://surveyframe.org/reference/sframe_item.md).

- label:

  Character. A human-readable name for the scale, used in reports and
  codebooks.

- items:

  Character vector. The `id` values of items that belong to this scale,
  each listed once. Order controls presentation in reports, while
  scoring uses the same item IDs regardless of order. Items themselves
  are passed to
  [`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md)
  as separate components.

  A scale scores items answered with 1 number: `likert`,
  `single_choice`, `numeric`, `slider` and `rating`. A text, long-text,
  date or other item has no number to score, and
  [`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md)
  and
  [`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
  refuse a scale that lists one, naming it. A scale sees only ids, so
  the check runs where the items and the scale meet.

  A matrix item answers with 1 number per row, each in its own column
  named `<matrix id>__<row>`, as the collectors write it. A scale lists
  the rows it scores by those column names, such as
  `"session__Lectures"`, and reverses a row through `reverse_items` on
  the matrix's choice set. The matrix's own ID has no single number to
  score and is refused, with its rows named.

  A code declared in a scale's choices is scored as a value. Leave
  non-substantive answers out of the scale's choices, or treat them as
  missing before scoring. See
  [`score_scales()`](https://surveyframe.org/reference/score_scales.md)
  for the labels SurveyStudio's Quality screen looks for.

- method:

  Character. Scoring method. Either `"mean"` (default) or `"sum"`.

- min_valid:

  Integer or NULL. The minimum number of answered items required to
  compute a score for a respondent, a whole number from 1 to the number
  of items. When `NULL`, every item must be answered. An item whose
  column is absent from the data counts as unanswered. Used by
  [`score_scales()`](https://surveyframe.org/reference/score_scales.md).
  With `method = "sum"`, a respondent who answered fewer than every item
  but at least `min_valid` gets a prorated sum: the mean of the answered
  items times the number of items (weighted, the weighted mean times the
  sum of the weights), so the score stays on the full scale's range.
  Before 0.4.3 an unanswered item counted as 0.

- reverse_items:

  Character vector or NULL. A subset of `items` that this scale
  reverse-codes. Reversal applies within this scale only, so the same
  item can be reversed in one scale and scored as answered in another.
  An item can also be flagged with `reverse = TRUE` in
  [`sframe_item()`](https://surveyframe.org/reference/sframe_item.md),
  which reverses it within the scale named by its `scale_id`. A reversed
  item needs declared response bounds, from a numeric choice set, slider
  limits or a rating maximum.

- weights:

  Numeric vector or NULL. Item weights for weighted scoring, one
  positive finite number per item, in the order of `items`.
  [`score_scales()`](https://surveyframe.org/reference/score_scales.md)
  applies the weights to either `method = "mean"` or `method = "sum"`.

## Value

An object of class `sf_scale` (a named list).

## See also

[`sframe_item()`](https://surveyframe.org/reference/sframe_item.md),
[`score_scales()`](https://surveyframe.org/reference/score_scales.md),
[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md)

Other Design functions:
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
[`as_sframe()`](https://surveyframe.org/reference/as_sframe.md),
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md),
[`preview_survey()`](https://surveyframe.org/reference/preview_survey.md),
[`read_sframe()`](https://surveyframe.org/reference/read_sframe.md),
[`run_survey()`](https://surveyframe.org/reference/run_survey.md),
[`sframe_attention_check()`](https://surveyframe.org/reference/sframe_attention_check.md),
[`sframe_author()`](https://surveyframe.org/reference/sframe_author.md),
[`sframe_branch()`](https://surveyframe.org/reference/sframe_branch.md),
[`sframe_choice_set()`](https://surveyframe.org/reference/sframe_choice_set.md),
[`sframe_conjoint_design()`](https://surveyframe.org/reference/sframe_conjoint_design.md),
[`sframe_drop_items()`](https://surveyframe.org/reference/sframe_drop_items.md),
[`sframe_get_amendments()`](https://surveyframe.org/reference/sframe_get_amendments.md),
[`sframe_get_study()`](https://surveyframe.org/reference/sframe_get_study.md),
[`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md),
[`sframe_item()`](https://surveyframe.org/reference/sframe_item.md),
[`sframe_item_flags()`](https://surveyframe.org/reference/sframe_item_flags.md),
[`sframe_link_git_commit()`](https://surveyframe.org/reference/sframe_link_git_commit.md),
[`sframe_sampling_methods()`](https://surveyframe.org/reference/sframe_sampling_methods.md),
[`sframe_validation`](https://surveyframe.org/reference/sframe_validation.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

## Examples

``` r
sat_scale <- sframe_scale(
  id            = "satisfaction",
  label         = "Customer Satisfaction",
  items         = c("sat_overall", "sat_speed", "sat_quality"),
  method        = "mean",
  min_valid     = 2,
  reverse_items = NULL
)
sat_scale
```
