# Write a Quarto analysis notebook for any instrument

Unlike
[`sframe_demo_qmd()`](https://surveyframe.org/reference/sframe_demo_qmd.md),
which only works for one of the bundled demo instruments (it looks
`name` up in
[`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md)),
this writes a runnable Quarto notebook for any instrument, using its own
responses. It exposes the complete ordered plan, screening, run status,
detailed results, plots and reports. The notebook reads the instrument
and its responses back from 2 companion files written alongside it, and
lists its references from a third, so all 4 files must stay together.
Word is its first format, so Render in RStudio gives a Word document,
and it prints the study's problem and objectives and ends with
References citing surveyframe and R.

## Usage

``` r
sframe_analysis_qmd(
  instrument,
  data,
  dir,
  basename = NULL,
  overwrite = FALSE
)
```

## Arguments

- instrument:

  An `sframe` object.

- data:

  A `data.frame` of responses, read by
  [`read_responses()`](https://surveyframe.org/reference/read_responses.md)
  when the notebook runs.

- dir:

  Directory to write into. Required: use `dir = "."` for the working
  directory or `dir = tempdir()` for a temporary folder.

- basename:

  Character or `NULL`. File base name shared by the `.qmd`, `.sframe`
  and `_responses.csv` files. Defaults to a slug of the instrument's
  title.

- overwrite:

  Logical. Whether to overwrite existing files of the same name.
  Defaults to `FALSE`.

## Value

A list with `qmd`, `sframe`, `csv` and `references` paths, invisibly.

## See also

[`sframe_demo_qmd()`](https://surveyframe.org/reference/sframe_demo_qmd.md),
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)

Other Report functions:
[`render_report()`](https://surveyframe.org/reference/render_report.md),
[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`sframe_apa_cells()`](https://surveyframe.org/reference/sframe_apa_cells.md),
[`sframe_codebook()`](https://surveyframe.org/reference/sframe_codebook.md),
[`sframe_format_result()`](https://surveyframe.org/reference/sframe_format_result.md),
[`sframe_registration_answers()`](https://surveyframe.org/reference/sframe_registration_answers.md),
[`sframe_report_data()`](https://surveyframe.org/reference/sframe_report_data.md),
[`sframe_report_section()`](https://surveyframe.org/reference/sframe_report_section.md),
[`sframe_report_source()`](https://surveyframe.org/reference/sframe_report_source.md),
[`sframe_reports`](https://surveyframe.org/reference/sframe_reports.md),
[`sframe_save_figures()`](https://surveyframe.org/reference/sframe_save_figures.md),
[`sframe_show()`](https://surveyframe.org/reference/sframe_show.md)

## Examples

``` r
item  <- sframe_item("q1", "How satisfied are you?", type = "text")
instr <- sframe_instrument("Demo", components = list(item))
resp  <- data.frame(q1 = c("Great", "Fine"))
out <- sframe_analysis_qmd(instr, resp, dir = tempfile("analysis-qmd-"))
sframe_show(out$qmd)
```
