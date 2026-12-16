# Check response values against the codebook

Lists every value in a set of responses that the instrument does not
accept: a code its choice set does not declare, a label typed in place
of its code, a fraction on a scale of whole numbers, and a value outside
a numeric, slider or rating item's limits. It also lists a respondent id
given more than once, a start or submission time that cannot be read,
and a response submitted before it was started.
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)
runs it on every read and keeps the table in
`attr(responses, "sframe_problems")`.

## Usage

``` r
sframe_response_problems(
  data,
  instrument,
  respondent_id = "respondent_id",
  started_at = "started_at",
  submitted_at = "submitted_at"
)
```

## Arguments

- data:

  A data frame of responses, as
  [`read_responses()`](https://surveyframe.org/reference/read_responses.md)
  returns.

- instrument:

  An `sframe` object.

- respondent_id, started_at, submitted_at:

  Column names. They default to the columns surveyframe's collectors
  write, and a column absent from `data` is skipped.

## Value

A data frame with one row per column, problem and value: `column`,
`problem` (a short code), `description`, `value` (as text), `count` and
`rows` (up to 10 row numbers).

## Details

Nothing is recoded here. Every analysis treats a value this check names
as missing, as
[`score_scales()`](https://surveyframe.org/reference/score_scales.md)
does, and says how many it set aside in its table note.

## See also

[`read_responses()`](https://surveyframe.org/reference/read_responses.md),
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md)

Other Collect functions:
[`export_google_sheet()`](https://surveyframe.org/reference/export_google_sheet.md),
[`export_responses()`](https://surveyframe.org/reference/export_responses.md),
[`export_survey()`](https://surveyframe.org/reference/export_survey.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md),
[`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md),
[`sframe_missing_data_results()`](https://surveyframe.org/reference/sframe_missing_data_results.md),
[`sframe_outlier_results()`](https://surveyframe.org/reference/sframe_outlier_results.md),
[`sframe_plan_quality()`](https://surveyframe.org/reference/sframe_plan_quality.md),
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md),
[`sframe_survey_server()`](https://surveyframe.org/reference/sframe_survey_server.md),
[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md)

## Examples

``` r
ins <- sframe_instrument("Check", components = list(
  sframe_choice_set("agree", 1:5, c("Strongly disagree", "Disagree", "Neutral",
                                    "Agree", "Strongly agree")),
  sframe_item("q1", "The course was useful.", "likert", choice_set = "agree")))
sframe_response_problems(data.frame(q1 = c(1, 4, 7, 99, 2.5)), ins)
```
