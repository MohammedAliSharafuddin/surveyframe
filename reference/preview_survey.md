# Preview a survey as a respondent sees it

Opens an instrument as a respondent would meet it, either as a
standalone page in the browser or in SurveyStudio's Design, with its
canvas in Try it. The preview has its collector removed, so trying it is
safe: no answer is sent anywhere.

## Usage

``` r
preview_survey(x, where = c("browser", "studio"), open = interactive())
```

## Arguments

- x:

  An `sframe` instrument, or a demo name from
  [`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md).
  A demo is shown with the standard demo branding, as
  `sframe_demo(name, branded = TRUE)` applies it.

- where:

  One of `"browser"`, a standalone HTML page written by
  [`export_survey()`](https://surveyframe.org/reference/export_survey.md),
  or `"studio"`, Design in Try it in
  [`launch_studio()`](https://surveyframe.org/reference/launch_studio.md).

- open:

  Logical. Whether to open the browser. Defaults to
  [`interactive()`](https://rdrr.io/r/base/interactive.html).

## Value

For `"browser"`, the path of the HTML page, invisibly. For `"studio"`,
what
[`launch_studio()`](https://surveyframe.org/reference/launch_studio.md)
returns.

## See also

[`export_survey()`](https://surveyframe.org/reference/export_survey.md)
for the page you send to respondents,
[`launch_studio()`](https://surveyframe.org/reference/launch_studio.md),
[`sframe_demo()`](https://surveyframe.org/reference/sframe_demo.md)

Other Design functions:
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
[`as_sframe()`](https://surveyframe.org/reference/as_sframe.md),
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md),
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
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
[`sframe_validation`](https://surveyframe.org/reference/sframe_validation.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

## Examples

``` r
# A demo by name
path <- preview_survey("two_group", open = FALSE)
sframe_show(path)

# Your own instrument
ins <- sframe_demo("first_survey")$instrument
path <- preview_survey(ins, open = FALSE)
sframe_show(path)
```
