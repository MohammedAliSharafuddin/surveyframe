# An author with an optional ORCID iD

An entry for `sframe_instrument(authors = )` or
`instrument$meta$authors` that carries an author's ORCID iD and
affiliation beside the name. The pre-analysis plan, the registration
answers and the report print the iD as a link. Plain names still work: a
list may mix the 2.

## Usage

``` r
sframe_author(name, orcid = NULL, affiliation = NULL, credit_roles = NULL)
```

## Arguments

- name:

  Character. The author's name as it should be printed.

- orcid:

  Character or `NULL`. The ORCID iD, as `0000-0002-1825-0097` or as its
  `https://orcid.org/` link. It is checked by its check digit.

- affiliation:

  Character or `NULL`. The author's institution.

- credit_roles:

  Character or `NULL`. What the author did, as roles from CRediT, the
  Contributor Roles Taxonomy (ANSI/NISO Z39.104-2022): any of
  `conceptualization`, `data_curation`, `formal_analysis`,
  `funding_acquisition`, `investigation`, `methodology`,
  `project_administration`, `resources`, `software`, `supervision`,
  `validation`, `visualization`, `writing_original_draft` and
  `writing_review_editing`. Kept in that order, each once.

## Value

A named list with `name` and, when given, `orcid`, `affiliation` and
`credit_roles`.

## See also

Other Design functions:
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
[`as_sframe()`](https://surveyframe.org/reference/as_sframe.md),
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md),
[`preview_survey()`](https://surveyframe.org/reference/preview_survey.md),
[`read_sframe()`](https://surveyframe.org/reference/read_sframe.md),
[`run_survey()`](https://surveyframe.org/reference/run_survey.md),
[`sframe_attention_check()`](https://surveyframe.org/reference/sframe_attention_check.md),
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
sframe_author("Josiah Carberry", orcid = "0000-0002-1825-0097",
              affiliation = "Brown University",
              credit_roles = c("conceptualization", "methodology"))
ins <- sframe_instrument("Demo", authors = list(
  sframe_author("Josiah Carberry", orcid = "0000-0002-1825-0097"),
  "Second Author"))
```
