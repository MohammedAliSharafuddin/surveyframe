# Generate a data quality report for survey responses

Evaluates collected response data against the instrument specification
and produces a structured quality report. The report covers attention
check performance, completion time, straight-lining within scales,
item-level missingness, respondent-level missingness and duplicate
respondent IDs where supplied.

## Usage

``` r
sframe_quality_results(
  data,
  instrument,
  respondent_id = "respondent_id",
  submitted_at = "submitted_at",
  started_at = NULL,
  time_min = NULL,
  straightline_scales = TRUE,
  straightline_min_items = 4L,
  missing_threshold = 0.2,
  speed_ratio = NULL,
  duplicate_window = 60,
  exclude = NULL,
  straightline_scope = "scale",
  exclude_answers = NULL,
  exclude_respondents = NULL
)
```

## Arguments

- data:

  A `tibble` or `data.frame` of responses, typically produced by
  [`read_responses()`](https://surveyframe.org/reference/read_responses.md).

- instrument:

  An `sframe` object created by
  [`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md).

- respondent_id:

  Character or NULL. The column name holding unique respondent
  identifiers. Used for duplicate detection. Defaults to
  `"respondent_id"`, the column
  [`read_responses()`](https://surveyframe.org/reference/read_responses.md)
  and surveyframe's collectors write, and is skipped when the data have
  no such column.

- submitted_at:

  Character or NULL. The column name holding submission timestamps. Used
  for completion time analysis. Defaults to `"submitted_at"`, skipped
  when absent.

- started_at:

  Character or NULL. The column name holding survey start timestamps.
  When `NULL`, `sframe_quality_results()` looks for a recognised
  start-time column automatically.

- time_min:

  Numeric or NULL. Minimum acceptable completion time in seconds.
  Respondents with a submission time below this threshold are flagged as
  speeders when timing data are available.

- straightline_scales:

  Logical. Whether to check for straight-lining within each defined
  scale. Defaults to `TRUE`.

- straightline_min_items:

  Integer. The minimum number of items a scale must have before it is
  checked for straight-lining. Defaults to `4`. A respondent who gives
  the identical response to every item in a 2-item scale has done
  exactly what a genuinely consistent respondent does, so this is not
  evidence of inattention on its own. Checking scales that short flags a
  large share of honest respondents (3 scales of 2 items each can flag
  most honest respondents without this threshold). Set to `2` to restore
  the previous, more permissive behaviour. Many published scales have 3
  items, and the default leaves them unchecked. Set `3` to check them,
  and read a flag on a 3-item scale as a prompt to look at the
  respondent, since identical answers to 3 items are common among
  attentive respondents. The printed report names each scale it skipped
  and the setting that would check it. In an analysis plan, pass it on
  the quality check's research question as
  `options = list(straightline_min_items = 3)`.

- missing_threshold:

  Numeric. The proportion of missing item responses above which a
  respondent is flagged. Defaults to `0.2`.

- speed_ratio:

  Numeric or NULL. A cut-off as a share of the median completion time:
  `1/3` flags anyone who took less than a third of the median, a common
  rule for speeders. With `time_min` as well, the larger cut-off
  applies. Without either, no one is flagged as too fast.

- duplicate_window:

  Numeric. Minutes. A respondent whose answers to every question match
  an earlier respondent's, and who started within this many minutes of
  them, is flagged as a duplicate submission, such as a form sent twice
  under a new id. It needs a start-time column and at least 3 answers.
  Defaults to `60`. Set `0` to turn the check off.

- exclude:

  Character or NULL. Which flags exclude a respondent from the analysis:
  any of `"speed"`, `"straightline"`, `"missing"`, `"duplicate"` and
  `"range"`. A failed attention check excludes when its `fail_action` is
  `"exclude"`, whatever this says. A duplicate excludes the later copy
  and keeps the first. The excluded rows are in `$exclusions`, and
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
  leaves them out of every research question but the quality check when
  the plan's quality question sets this.

- straightline_scope:

  Where straight-lining is checked: `"scale"`, the default, checks each
  scale and each grid on its own. `"survey"` checks every rating answer
  together, the rating questions, the rows of each grid and the items of
  each scale, so a respondent is flagged only for the same answer to
  every rating question in the survey. `"both"` runs the 2 checks. The
  whole-survey check follows `straightline_min_items` as a scale does.
  In an analysis plan, set it on the quality check's research question
  as `options = list(straightline_scope = "survey")`.

- exclude_answers:

  A named list or NULL. Answers that exclude a respondent whatever else
  they answer, such as a screening question: each name is a question's
  id and each value the codes that exclude, as in
  `list(student = "no")`. A respondent who gave any of them is excluded.
  In an analysis plan, set it on the quality check's research question
  as `options = list(exclude_answers = list(student = "no"))`.

- exclude_respondents:

  Character or NULL. Respondent ids whose responses were removed from
  the analysis, matched against the `respondent_id` column. Each is
  excluded whatever they answered. The response data are not changed. In
  an analysis plan this is the quality check's
  `options = list(exclude_respondents = "DEMO-051")`, which
  SurveyStudio's Remove a response sets and records as an amendment.

## Value

An object of class `sframe_quality_report`, a named list with elements:
`summary`, `attention`, `timing`, `straightline`, `missing`,
`duplicates`, `range` (answers to a numeric or slider question outside
its `slider_min` and `slider_max`), `problems` (every value the codebook
does not accept, as
[`sframe_response_problems()`](https://surveyframe.org/reference/sframe_response_problems.md)
lists them, taken from `attr(data, "sframe_problems")` when
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)
read the data), `nonsubstantive` (each scale choice labelled as a
non-substantive answer, such as "Don't know", with whether
[`score_scales()`](https://surveyframe.org/reference/score_scales.md)
scores its code (see that function's help for the labels)), `screening`
(1 entry per question named in `exclude_answers`, with the rows that
gave an excluding answer), `removed` (the ids in `exclude_respondents`,
the rows they match and the ids the data do not hold), `flags` (1 row
per respondent and reason, with the respondent, the check, the reason
and whether it excludes) and `exclusions` (the rows excluded, with their
reasons). Use [`print()`](https://rdrr.io/r/base/print.html) for a
formatted summary.

## Details

Timing analysis is available when the data contain a submission
timestamp column and either an explicit `started_at` column or one of
the recognised defaults: `started_at`, `start_time`, `started` or
`.started_at`.

This function uses its own arguments and ignores the instrument's
analysis plan. SurveyStudio's Quality screen runs
[`sframe_plan_quality()`](https://surveyframe.org/reference/sframe_plan_quality.md),
which passes the settings of the plan's data quality question to this
function: its speed cut-off, missing threshold, duplicate window and the
flags that exclude. Call
[`sframe_plan_quality()`](https://surveyframe.org/reference/sframe_plan_quality.md)
to get the numbers SurveyStudio shows. Called with its defaults, this
function flags no one as too fast and excludes no one, so on a plan that
sets a speed cut-off and exclusions it flags fewer respondents and
excludes none. The printed report says so when the plan declares
settings this call did not apply.

## See also

[`sframe_attention_check()`](https://surveyframe.org/reference/sframe_attention_check.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md),
[`score_scales()`](https://surveyframe.org/reference/score_scales.md)

Other Collect functions:
[`export_google_sheet()`](https://surveyframe.org/reference/export_google_sheet.md),
[`export_responses()`](https://surveyframe.org/reference/export_responses.md),
[`export_survey()`](https://surveyframe.org/reference/export_survey.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md),
[`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md),
[`sframe_missing_data_results()`](https://surveyframe.org/reference/sframe_missing_data_results.md),
[`sframe_outlier_results()`](https://surveyframe.org/reference/sframe_outlier_results.md),
[`sframe_plan_quality()`](https://surveyframe.org/reference/sframe_plan_quality.md),
[`sframe_response_problems()`](https://surveyframe.org/reference/sframe_response_problems.md),
[`sframe_survey_server()`](https://surveyframe.org/reference/sframe_survey_server.md),
[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md)

## Examples

``` r
instr <- read_sframe(
  system.file("extdata", "demos", "first_survey.sframe",
              package = "surveyframe")
)
# The demo holds an age of 330 on purpose: the read keeps it, names it
# with a warning, and every analysis treats it as missing.
responses <- read_responses(
  system.file("extdata", "demos", "first_survey_responses.csv",
              package = "surveyframe"),
  instr,
  meta_cols = "data_status"
)
qr <- sframe_quality_results(responses, instr)
print(qr)
qr$problems
```
