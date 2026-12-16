# Link an instrument to its current Git commit

Records the current Git commit SHA and subject line for `repo_path`. It
is a pointer into Git history, where a reviewer reads what changed and
why.

## Usage

``` r
sframe_link_git_commit(instrument, repo_path = ".", path = NULL)
```

## Arguments

- instrument:

  An `sframe` object.

- repo_path:

  Character. Path to check for a Git repository. Defaults to the current
  working directory.

- path:

  Character or `NULL`. The instrument's `.sframe` file, relative to
  `repo_path`. When given, the instrument is compared with the file as
  committed at HEAD.

## Value

A list with `linked` (logical), and when `linked` is `TRUE`, `commit`
(the full commit SHA), `message` (the commit's subject line), `path` and
`verified` (logical). `reason` explains an unlinked result
(`"git not found"` or `"not a git repository"`) or an unverified one.

## Details

Given `path`, the tracked `.sframe` file, it also compares the
instrument with that file as committed at HEAD, and sets
`verified = TRUE` only when their content hashes match. Without `path`,
nothing is compared and `verified` is `FALSE`. A verified link shows the
instrument matches a committed file. It does not show who wrote the
instrument or when, beyond what the commit itself records.

Git is entirely optional. When `repo_path` is not inside a Git
repository, or the `git` executable is not on the `PATH`, this returns a
result with `linked = FALSE`, and the call still succeeds. The rest of
surveyframe never requires Git.

## See also

[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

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
[`sframe_drop_items()`](https://surveyframe.org/reference/sframe_drop_items.md),
[`sframe_get_amendments()`](https://surveyframe.org/reference/sframe_get_amendments.md),
[`sframe_get_study()`](https://surveyframe.org/reference/sframe_get_study.md),
[`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md),
[`sframe_item()`](https://surveyframe.org/reference/sframe_item.md),
[`sframe_item_flags()`](https://surveyframe.org/reference/sframe_item_flags.md),
[`sframe_sampling_methods()`](https://surveyframe.org/reference/sframe_sampling_methods.md),
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
[`sframe_validation`](https://surveyframe.org/reference/sframe_validation.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)

## Examples

``` r
item  <- sframe_item("q1", "How satisfied are you?", type = "text")
instr <- sframe_instrument("Demo", components = list(item))
sframe_link_git_commit(instr, repo_path = tempdir())
```
