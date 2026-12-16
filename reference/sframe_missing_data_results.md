# Missing-data report

Reports item-wise missingness, respondent-wise missingness, missing-data
patterns, listwise and pairwise deletion counts, and scale scoring
missing rules. No imputation is performed.

## Usage

``` r
sframe_missing_data_results(data, instrument = NULL, variables = NULL)
```

## Arguments

- data:

  A data.frame of responses. A blank answer (an empty string, or only
  spaces) counts as missing, and a factor's unused levels are dropped.

- instrument:

  Optional `sframe` object.

- variables:

  Optional response columns. Defaults to instrument item IDs when an
  instrument is supplied, otherwise all columns.

## Value

An object of class `sframe_missing_data_report`. Its `item_missing` and
`respondent_missing` tables give `missing_prop`, a proportion between 0
and 1, and `missing_pct`, the same share as a percentage from 0 to 100,
as its name says. The `patterns` table gives each pattern's `n`, its
`percent` from 0 to 100 and its `prop` between 0 and 1.

## See also

Other Collect functions:
[`export_google_sheet()`](https://surveyframe.org/reference/export_google_sheet.md),
[`export_responses()`](https://surveyframe.org/reference/export_responses.md),
[`export_survey()`](https://surveyframe.org/reference/export_survey.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md),
[`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md),
[`sframe_outlier_results()`](https://surveyframe.org/reference/sframe_outlier_results.md),
[`sframe_plan_quality()`](https://surveyframe.org/reference/sframe_plan_quality.md),
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md),
[`sframe_response_problems()`](https://surveyframe.org/reference/sframe_response_problems.md),
[`sframe_survey_server()`](https://surveyframe.org/reference/sframe_survey_server.md),
[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md)

## Examples

``` r
demo <- sframe_demo("first_survey")
mr <- sframe_missing_data_results(demo$responses, demo$instrument)
mr$item_missing
```
