# The quality screening rules the plan declares

Runs
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md)
with the settings of the plan's data quality question: its speed
cut-off, missing threshold, duplicate window and the flags that exclude.
Without such a question it runs the defaults. The respondent id and
timestamp columns are found by their standard names. SurveyStudio's
Quality screen, the report and
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
apply the same rules, so they agree on who is excluded. This is the
function that gives the numbers on SurveyStudio's Quality screen.
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md)
called on its own ignores the plan and uses its defaults, which flag no
one as too fast and exclude no one.

## Usage

``` r
sframe_plan_quality(data, instrument, respondent_id = NULL)
```

## Arguments

- data:

  A data frame of responses.

- instrument:

  An `sframe` instrument.

- respondent_id:

  Character or NULL. A respondent id column to use when the plan names
  none. The column `respondent_id` is used when present.

## Value

An `sframe_quality_report`. Its `flags` element lists who was flagged
and why, and `exclusions` the respondents the plan excludes.

## See also

[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md),
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Collect functions:
[`export_google_sheet()`](https://surveyframe.org/reference/export_google_sheet.md),
[`export_responses()`](https://surveyframe.org/reference/export_responses.md),
[`export_survey()`](https://surveyframe.org/reference/export_survey.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md),
[`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md),
[`sframe_missing_data_results()`](https://surveyframe.org/reference/sframe_missing_data_results.md),
[`sframe_outlier_results()`](https://surveyframe.org/reference/sframe_outlier_results.md),
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md),
[`sframe_response_problems()`](https://surveyframe.org/reference/sframe_response_problems.md),
[`sframe_survey_server()`](https://surveyframe.org/reference/sframe_survey_server.md),
[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md)

## Examples

``` r
d <- sframe_demo("first_survey")
qr <- sframe_plan_quality(d$responses, d$instrument)
qr$exclusions
```
