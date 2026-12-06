# An author with an optional ORCID iD

An entry for `sframe_instrument(authors = )` or
`instrument$meta$authors` that carries an author's ORCID iD and
affiliation beside the name. The pre-analysis plan, the registration
answers and the report print the iD as a link. Plain names still work: a
list may mix the 2.

## Usage

``` r
sframe_author(name, orcid = NULL, affiliation = NULL)
```

## Arguments

- name:

  Character. The author's name as it should be printed.

- orcid:

  Character or `NULL`. The ORCID iD, as `0000-0002-1825-0097` or as its
  `https://orcid.org/` link. It is checked by its check digit.

- affiliation:

  Character or `NULL`. The author's institution.

## Value

A named list with `name` and, when given, `orcid` and `affiliation`.

## See also

Other Design functions:
[`as_sframe()`](https://surveyframe.org/reference/as_sframe.md),
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md),
[`read_sframe()`](https://surveyframe.org/reference/read_sframe.md),
[`sframe_attention_check()`](https://surveyframe.org/reference/sframe_attention_check.md),
[`sframe_branch()`](https://surveyframe.org/reference/sframe_branch.md),
[`sframe_choice_set()`](https://surveyframe.org/reference/sframe_choice_set.md),
[`sframe_conjoint_design()`](https://surveyframe.org/reference/sframe_conjoint_design.md),
[`sframe_get_study()`](https://surveyframe.org/reference/sframe_get_study.md),
[`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md),
[`sframe_item()`](https://surveyframe.org/reference/sframe_item.md),
[`sframe_sampling_methods()`](https://surveyframe.org/reference/sframe_sampling_methods.md),
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
[`sframe_validation`](https://surveyframe.org/reference/sframe_validation.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

## Examples

``` r
sframe_author("Josiah Carberry", orcid = "0000-0002-1825-0097",
              affiliation = "Brown University")
ins <- sframe_instrument("Demo", authors = list(
  sframe_author("Josiah Carberry", orcid = "0000-0002-1825-0097"),
  "Second Author"))
```
