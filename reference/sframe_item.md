# Define a survey item

Creates a single survey item object for inclusion in an `sframe`
instrument. Items are the atomic units of a survey instrument. Every
item must have a unique `id` within the instrument it is added to.

## Usage

``` r
sframe_item(
  id,
  label,
  type = c("likert", "single_choice", "multiple_choice", "numeric",
    "text", "textarea", "date", "matrix", "slider", "ranking", "rating",
    "pairwise_comparison", "criteria_weight", "section_break",
    "text_block"),
  required = FALSE,
  choice_set = NULL,
  scale_id = NULL,
  reverse = FALSE,
  help = NULL,
  placeholder = NULL,
  matrix_items = NULL,
  comparison_items = NULL,
  comparison_scale = NULL,
  slider_min = NULL,
  slider_max = NULL,
  slider_step = NULL,
  rating_max = NULL,
  rating_icon = NULL,
  date_min = NULL,
  date_max = NULL,
  section_intro = NULL,
  page = NULL
)
```

## Arguments

- id:

  Character. A unique identifier for this item. Used as the column name
  in response data. Must contain only letters, numbers and `_`
  characters.

- label:

  Character. The question text or content displayed to the respondent.

- type:

  Character. The response type. One of `"likert"`, `"single_choice"`,
  `"multiple_choice"`, `"numeric"`, `"text"`, `"textarea"`, `"date"`,
  `"matrix"`, `"slider"`, `"ranking"`, `"rating"`,
  `"pairwise_comparison"`, `"criteria_weight"`, `"section_break"` or
  `"text_block"`.

- required:

  Logical. Whether the respondent must answer this item. Defaults to
  `FALSE`. A `text` or `textarea` answer of only spaces or line breaks
  counts as unanswered, on the survey page and in the Shiny module, and
  an answer with text in it is stored as typed, spaces included. A
  `text` or `textarea` answer, and the text typed for "Other, please
  specify", is capped at 50,000 characters on the survey page and in the
  Shiny module, because a Google Sheets cell holds no more. A longer
  paste is cut in the form, where the respondent sees it, rather than
  later in the Sheet.

- choice_set:

  Character or NULL. The `id` of a choice set defined with
  [`sframe_choice_set()`](https://surveyframe.org/reference/sframe_choice_set.md).

- scale_id:

  Character or NULL. The `id` of the scale this item belongs to.

- reverse:

  Logical. Whether this item is reverse-coded within its scale. Defaults
  to `FALSE`.

- help:

  Character or NULL. Help text displayed beneath the question.

- placeholder:

  Character or NULL. Placeholder text for text inputs.

- matrix_items:

  Character vector or NULL. Row labels for `"matrix"` type.

- comparison_items:

  Character vector or NULL. The things being compared or weighted, for
  `"pairwise_comparison"` and `"criteria_weight"` types. At least 2
  entries, all distinct. A `"saaty"` pairwise item renders `n(n-1)/2`
  unordered pair rows, an `"influence"` item renders `n(n-1)` ordered
  rows, and a `"criteria_weight"` item renders one numeric input per
  entry. An advisory warning is raised above 7 items (`"saaty"`) or 6
  (`"influence"`), and above 10 the item is rejected. For a `"saaty"`
  item the reason is the consistency ratio: the random index table ends
  at 10 criteria (R. W. Saaty, 1987, p. 171), and R. W. Saaty
  (1987, p. 172) advises comparing fewer than 10 elements, so that each
  priority stays above about 10 per cent and small errors do not change
  the order.

- comparison_scale:

  Character or NULL. For `"pairwise_comparison"` only. `"saaty"` (the
  default) gives the bipolar 1-9 importance scale used by AHP and ANP,
  while `"influence"` gives the unipolar 0-4 directed influence scale
  used by DEMATEL.

- slider_min:

  Numeric or NULL. The lowest accepted value for a `"slider"` or
  `"numeric"` question. A slider starts at this value. On a numeric
  question the respondent page refuses a lower answer, and
  [`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md)
  flags one that arrives anyway, for example in responses collected
  elsewhere. Either limit may be given alone. The names keep the
  slider\_ prefix for both types, so files written earlier read the
  same.

- slider_max:

  Numeric or NULL. The highest accepted value for a `"slider"` or
  `"numeric"` question, enforced in the same way. When both limits are
  given, `slider_min` has to be below `slider_max`.

- slider_step:

  Numeric or NULL. Step size for `"slider"` type.

- rating_max:

  Integer or NULL. Maximum rating for `"rating"` type.

- rating_icon:

  Character or NULL. Icon type: `"star"` or `"heart"`.

- date_min:

  Character or Date or NULL. Earliest selectable date for `"date"` type,
  as `"YYYY-MM-DD"`.

- date_max:

  Character or Date or NULL. Latest selectable date for `"date"` type,
  as `"YYYY-MM-DD"`.

- section_intro:

  Character or NULL. Intro text for `"section_break"` type.

- page:

  Integer or NULL. Page number for multi-page surveys.

## Value

An object of class `sf_item` (a named list).

## See also

[`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md),
[`sframe_choice_set()`](https://surveyframe.org/reference/sframe_choice_set.md),
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md)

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
[`sframe_item_flags()`](https://surveyframe.org/reference/sframe_item_flags.md),
[`sframe_link_git_commit()`](https://surveyframe.org/reference/sframe_link_git_commit.md),
[`sframe_sampling_methods()`](https://surveyframe.org/reference/sframe_sampling_methods.md),
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
[`sframe_validation`](https://surveyframe.org/reference/sframe_validation.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

## Examples

``` r
item <- sframe_item(
  id = "sat_overall", label = "Overall, how satisfied are you?",
  type = "likert", required = TRUE, choice_set = "agree5",
  scale_id = "satisfaction"
)

sec <- sframe_item("sec_1", "Demographic Information", type = "section_break",
                   section_intro = "Please answer the following questions.")
item
sec
```
