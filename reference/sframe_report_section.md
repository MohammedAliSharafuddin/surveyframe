# Print 1 section of a report

Prints a section of the report as Markdown: its heading, text, tables
and figures, numbered and cited as the whole report numbers and cites
them. In a Quarto chunk with `output: asis`, the section becomes part of
the document. A section the report leaves out, such as data quality
without responses, prints nothing.

## Usage

``` r
sframe_report_section(report, section, rq = NULL)
```

## Arguments

- report:

  The result of
  [`sframe_report_data()`](https://surveyframe.org/reference/sframe_report_data.md).

- section:

  Character. One of `"meta"`, `"study"`, `"quality"`, `"missing"`,
  `"descriptives"`, `"distributions"`, `"reliability"`, `"results"`,
  `"references"`, `"codebook"`, `"models"`, `"steps"`, `"full_tables"`,
  `"provenance"` or `"reproducibility"`.

- rq:

  For `section = "results"`, the research questions to print, by
  position or research question id. `NULL`, the default, prints the
  section heading and every research question.

## Value

`NULL`, invisibly. The section is printed.

## See also

[`sframe_report_data()`](https://surveyframe.org/reference/sframe_report_data.md),
[`render_report()`](https://surveyframe.org/reference/render_report.md)

Other Report functions:
[`render_report()`](https://surveyframe.org/reference/render_report.md),
[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`sframe_analysis_qmd()`](https://surveyframe.org/reference/sframe_analysis_qmd.md),
[`sframe_apa_cells()`](https://surveyframe.org/reference/sframe_apa_cells.md),
[`sframe_codebook()`](https://surveyframe.org/reference/sframe_codebook.md),
[`sframe_format_result()`](https://surveyframe.org/reference/sframe_format_result.md),
[`sframe_registration_answers()`](https://surveyframe.org/reference/sframe_registration_answers.md),
[`sframe_report_data()`](https://surveyframe.org/reference/sframe_report_data.md),
[`sframe_report_source()`](https://surveyframe.org/reference/sframe_report_source.md),
[`sframe_reports`](https://surveyframe.org/reference/sframe_reports.md),
[`sframe_save_figures()`](https://surveyframe.org/reference/sframe_save_figures.md),
[`sframe_show()`](https://surveyframe.org/reference/sframe_show.md)

## Examples

``` r
# \donttest{
d <- sframe_demo("two_group", preview = FALSE)
report <- sframe_report_data(instrument = d$instrument, data = d$responses)
sframe_report_section(report, "study")
# }
```
