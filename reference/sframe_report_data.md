# Build the inputs of a report's sections

Reads or computes everything the report's sections print: the
instrument, the responses, the plan results, the codebook, the charts,
the declared plan and the provenance, and the helpers that number tables
and figures and cite references. Pass the result to
[`sframe_report_section()`](https://surveyframe.org/reference/sframe_report_section.md).

## Usage

``` r
sframe_report_data(
  params = NULL,
  instrument = NULL,
  data = NULL,
  interpretations = list(),
  references = NULL,
  plot_palette = "web",
  show_code = TRUE,
  use_citations = TRUE
)
```

## Arguments

- params:

  A list of the report's parameters, as a Quarto document rendered by
  [`render_report()`](https://surveyframe.org/reference/render_report.md)
  receives them in `params`. `NULL` when `instrument` is given.

- instrument:

  An `sframe` object, when `params` is `NULL`.

- data:

  A `data.frame` of responses, or `NULL` for a report of the design
  alone.

- interpretations:

  A named list of written interpretations, keyed by research question
  id, as in
  [`render_report()`](https://surveyframe.org/reference/render_report.md).

- references:

  Further references, as in
  [`render_report()`](https://surveyframe.org/reference/render_report.md).

- plot_palette, show_code:

  As in
  [`render_report()`](https://surveyframe.org/reference/render_report.md).

- use_citations:

  Logical. Whether references are cited in the text as `[@key]`, for a
  document with a bibliography. Defaults to `TRUE`.

## Value

An environment of class `sframe_report_data`.

## Details

Inside a Quarto document rendered by
[`render_report()`](https://surveyframe.org/reference/render_report.md),
or the report source folder written by `render_report(format = "qmd")`,
call it with the document's `params`. In a notebook of your own, give
the instrument and its responses.

## See also

[`sframe_report_section()`](https://surveyframe.org/reference/sframe_report_section.md),
[`render_report()`](https://surveyframe.org/reference/render_report.md)

Other Report functions:
[`render_report()`](https://surveyframe.org/reference/render_report.md),
[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`sframe_analysis_qmd()`](https://surveyframe.org/reference/sframe_analysis_qmd.md),
[`sframe_apa_cells()`](https://surveyframe.org/reference/sframe_apa_cells.md),
[`sframe_codebook()`](https://surveyframe.org/reference/sframe_codebook.md),
[`sframe_format_result()`](https://surveyframe.org/reference/sframe_format_result.md),
[`sframe_registration_answers()`](https://surveyframe.org/reference/sframe_registration_answers.md),
[`sframe_report_section()`](https://surveyframe.org/reference/sframe_report_section.md),
[`sframe_report_source()`](https://surveyframe.org/reference/sframe_report_source.md),
[`sframe_reports`](https://surveyframe.org/reference/sframe_reports.md),
[`sframe_save_figures()`](https://surveyframe.org/reference/sframe_save_figures.md),
[`sframe_show()`](https://surveyframe.org/reference/sframe_show.md)

## Examples

``` r
# \donttest{
d <- sframe_demo("two_group", preview = FALSE)
report <- sframe_report_data(instrument = d$instrument, data = d$responses)
report
sframe_report_section(report, "quality")
# }
```
