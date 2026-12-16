# Drop items from scales or models

Takes items out of the named scales or models, and out of any research
question role that lists them with other variables, such as the item
list of a reliability or factor analysis. The questions stay in the
instrument and their answers stay in the data. Nothing is recorded:
record the change with
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
where a change to how a scale is scored is a design amendment and needs
a deviation report.

## Usage

``` r
sframe_drop_items(instrument, items, from)
```

## Arguments

- instrument:

  An `sframe` object.

- items:

  Character. The item ids to drop.

- from:

  Character. The ids of the scales or models to drop them from.

## Value

The changed `sframe` object, with a message of class
`sframe_drop_items_message` saying what changed.

## Details

A role that names only the dropped item, such as the variable of a
frequency table, keeps it, since that research question analyses the
item itself. A scale's reverse keys and weights follow its items, and a
dropped item no longer names the scale (`scale_id`) or carries its
reverse flag. A model drops the item from every construct that measures
it.

## See also

[`sframe_item_flags()`](https://surveyframe.org/reference/sframe_item_flags.md)
to find the items past the usual cut-offs,
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md) to
record the drop.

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
ins <- sframe_demo("likert_scale")$instrument
revised <- sframe_drop_items(ins, "org_4", from = "organisation")
revised$scales[[1]]$items
```
