# Copy a demo's Quarto notebook so you can run and change it

The code route through a demo is a notebook that renders to a report,
which is what a research workflow looks like. This writes one for the
named demo: load and validate the instrument and responses, inspect the
complete ordered analysis plan, screen data quality, run the plan with
status and plots, inspect each result and its reproducible syntax,
compare the bundled expected results, render analysis and full reports,
and export the data for checking elsewhere.

## Usage

``` r
sframe_demo_qmd(name, dir, overwrite = FALSE)
```

## Arguments

- name:

  Character. A demo name, as listed by
  [`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md).

- dir:

  Directory to write into. Required: use `dir = "."` for the working
  directory or `dir = tempdir()` for a temporary folder.

- overwrite:

  Logical. Whether to overwrite an existing file of the same name.
  Defaults to `FALSE`.

## Value

The path written, invisibly.

## See also

[`sframe_demo()`](https://surveyframe.org/reference/sframe_demo.md),
[`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md)

Other Demo functions:
[`sframe_demo()`](https://surveyframe.org/reference/sframe_demo.md),
[`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md)

## Examples

``` r
out <- sframe_demo_qmd("two_group", dir = tempfile("demo-qmd-"))
sframe_show(out)
```
