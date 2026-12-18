# Render a survey from an instrument object

Launches a Shiny survey with a welcome page, configurable header, all
item types, branching logic, required-field enforcement, progress
tracking, standard and conversational (one-question-at-a-time) display
modes, and a customisable thank-you page. Responses can be persisted to
CSV or passed to a callback.

## Usage

``` r
run_survey(
  instrument,
  mode = c("shiny"),
  title = NULL,
  theme = NULL,
  save_responses = c("none", "csv"),
  output_path = NULL,
  on_submit = NULL
)
```

## Arguments

- instrument:

  An `sframe` object.

- mode:

  Character. Deployment mode. Currently `"shiny"`.

- title:

  Character or NULL. Override for the survey title.

- theme:

  Character or NULL. Hex colour for the survey theme.

- save_responses:

  Character. `"none"` (default) or `"csv"`.

- output_path:

  Character or NULL. CSV path when `save_responses = "csv"`.

- on_submit:

  Function or NULL. Callback receiving the submitted row.

## Value

A `shiny.appobj`.

## Details

The survey's own wording, such as its buttons, messages and thank-you
screen, follows the first code in `meta$languages`, with the same
wording as
[`export_survey()`](https://surveyframe.org/reference/export_survey.md).
A CSV of responses is written as UTF-8.

## See also

[`launch_studio()`](https://surveyframe.org/reference/launch_studio.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)

Other Design functions:
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
[`as_sframe()`](https://surveyframe.org/reference/as_sframe.md),
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md),
[`preview_survey()`](https://surveyframe.org/reference/preview_survey.md),
[`read_sframe()`](https://surveyframe.org/reference/read_sframe.md),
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
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
[`sframe_validation`](https://surveyframe.org/reference/sframe_validation.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

## Examples

``` r
# \donttest{
cs <- sframe_choice_set("ag5", 1:5,
                        c("Strongly disagree", "Disagree", "Neutral",
                          "Agree", "Strongly agree"))
item <- sframe_item("sat_1", "How satisfied are you?",
                    type = "likert", choice_set = "ag5")
instr <- sframe_instrument("My Survey", components = list(cs, item))
app <- run_survey(instr)
app <- run_survey(instr, save_responses = "csv",
                  output_path = tempfile(fileext = ".csv"))
# }
```
