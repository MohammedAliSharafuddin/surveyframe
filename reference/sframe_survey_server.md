# Shiny module server for an embedded survey

Draws the survey and collects the respondent's answers. Returns a
`reactive` holding `NULL` until the survey has been submitted and saved.

## Usage

``` r
sframe_survey_server(id, instrument, on_submit = NULL)
```

## Arguments

- id:

  A character string matching the `id` passed to
  [`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md).

- instrument:

  An `sframe` object, or a `reactive` that returns one.

- on_submit:

  Optional function of one argument, called with the response list
  before the survey is marked complete. Use it to store the response. An
  error it raises is shown to the respondent, and the survey stays open
  for another attempt.

## Value

A `reactive` that returns `NULL` until a response is submitted and
`on_submit`, when supplied, has returned. After that it returns the
response list.

## Details

The survey's own wording, such as its buttons, messages and thank-you
screen, follows the first code in `meta$languages`, with the same
wording as
[`export_survey()`](https://surveyframe.org/reference/export_survey.md).
The module's own `lang` and `dir` are set to match.

## Supported item types

Every item type is supported, with the same controls
[`run_survey()`](https://surveyframe.org/reference/run_survey.md) uses:
likert, single choice, multiple choice, numeric, text, text area, date,
slider, rating, ranking, matrix, pairwise comparison and criteria
weight, plus section breaks and text blocks.

## What is submitted

The response is a named list. It starts with `response_id`, `started_at`
and `submitted_at`, followed by one element per response column, named
as
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)
expects. A multi-column item contributes one element per column:
`item__row` for a matrix, `item__option` for ranking and multiple
choice, and one element per pair or criterion for decision items. Values
are character.

An item hidden by branching is `NA`, so an answer given before branching
hid its item is never submitted. An unanswered item is `NA` too. A
slider counts as answered once the respondent moves it, and a ranking
once the respondent reorders it or chooses "Keep this order". Date
questions start empty.

## Saving, and a failed save

`on_submit` is called with the response before the survey is marked
complete. If it raises an error, the respondent sees a message and stays
on the last page, can submit again, and the returned reactive stays
`NULL`. The thank-you screen appears only after `on_submit` returns.
Without `on_submit` the module stores nothing, and its thank-you screen
tells the respondent the response has not been saved.

## Changing the instrument

When `instrument` is a reactive and its value changes, the survey
returns to the welcome screen, the returned reactive goes back to
`NULL`, and no answer given to the previous instrument carries into the
new one.

## See also

[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md),
[`run_survey()`](https://surveyframe.org/reference/run_survey.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)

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
[`sframe_response_problems()`](https://surveyframe.org/reference/sframe_response_problems.md),
[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md)

## Examples

``` r
if (interactive()) {
cs    <- sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA"))
item  <- sframe_item("q1", "Rate your experience.", type = "likert",
                     choice_set = "ag5", required = TRUE)
instr <- sframe_instrument("Quick Survey", components = list(cs, item))
store <- file.path(tempdir(), "response.rds")

ui <- shiny::fluidPage(sframe_survey_ui("demo"))
server <- function(input, output, session) {
  sframe_survey_server("demo", instrument = instr,
                       on_submit = function(response) saveRDS(response, store))
}
shiny::shinyApp(ui, server)
}
```
