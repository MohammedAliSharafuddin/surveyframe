# Coerce to an instrument

Recovers the `sframe` instrument from a validation diagnostic. This is
the migration path for code that used the `strict = TRUE` return of
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
as an instrument after its class has changed.

## Usage

``` r
as_sframe(x, ...)
```

## Arguments

- x:

  An
  [sframe_validation](https://surveyframe.org/reference/sframe_validation.md)
  object or an `sframe`.

- ...:

  Passed to methods.

## Value

An `sframe` object. When the validation passed, its `meta$validated` is
`TRUE`.

## See also

[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[sframe_validation](https://surveyframe.org/reference/sframe_validation.md)

Other Design functions:
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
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
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
[`sframe_validation`](https://surveyframe.org/reference/sframe_validation.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

## Examples

``` r
item  <- sframe_item("q1", "How satisfied are you?", type = "text")
instr <- sframe_instrument("Demo", components = list(item))

validated <- as_sframe(validate_sframe(instr, strict = TRUE))
isTRUE(sframe_meta(validated)$validated)
```
