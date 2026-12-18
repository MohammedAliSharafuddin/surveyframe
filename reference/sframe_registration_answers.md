# Answers for a registry's preregistration form

Writes the instrument's study, analysis plan and preregistration fields
as answers to a registry's questions, in the registry's own order, so
each can be pasted into the form. The `.sframe` file stays the same
whichever registry is chosen: the registry is only a way of arranging
the answers.

## Usage

``` r
sframe_registration_answers(
  instrument,
  registry = c("generic", "osf", "aspredicted"),
  output_file = NULL,
  format = c("docx", "md", "html", "pdf")
)
```

## Arguments

- instrument:

  An `sframe` object.

- registry:

  `"generic"` (the default), `"osf"` or `"aspredicted"`.

- output_file:

  Character or `NULL`. Where to write the answers. With `NULL` nothing
  is written and the answers are returned.

- format:

  `"docx"` (the default), `"md"`, `"html"` or `"pdf"`, used when
  `output_file` is given. Word and PDF need Quarto.

## Value

With `output_file = NULL`, a data frame with 1 row per question:
`section`, `question`, `asks` and `answer`. Otherwise the path to the
file written, invisibly.

## Details

- `"generic"`: every field, under surveyframe's own headings, for any
  registry or an ethics application.

- `"osf"`: the 29 questions of the OSF Preregistration template (6 of
  them metadata), in its sections. Questions OSF answers with a choice
  (study type, foreknowledge of the data, causal interpretation,
  blinding) show the instrument's text to choose by.

- `"aspredicted"`: AsPredicted's 8 questions and its title.

Answers the file can give are built from it: the hypotheses from the
plan research questions, the measured variables from the items, the
indices from the scales, the statistical models from the plan and the
models, the inference criteria from each research question's
significance level and decision rule, and exclusions from the data
quality question's rules and the attention checks. A question the file
cannot answer reads "Not specified", with where to add it. The
instrument's SHA-256 hash is at the top, and surveyframe and R are cited
with a reference list at the end.

## See also

Other Report functions:
[`render_report()`](https://surveyframe.org/reference/render_report.md),
[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`sframe_analysis_qmd()`](https://surveyframe.org/reference/sframe_analysis_qmd.md),
[`sframe_apa_cells()`](https://surveyframe.org/reference/sframe_apa_cells.md),
[`sframe_codebook()`](https://surveyframe.org/reference/sframe_codebook.md),
[`sframe_format_result()`](https://surveyframe.org/reference/sframe_format_result.md),
[`sframe_report_data()`](https://surveyframe.org/reference/sframe_report_data.md),
[`sframe_report_section()`](https://surveyframe.org/reference/sframe_report_section.md),
[`sframe_report_source()`](https://surveyframe.org/reference/sframe_report_source.md),
[`sframe_reports`](https://surveyframe.org/reference/sframe_reports.md),
[`sframe_save_figures()`](https://surveyframe.org/reference/sframe_save_figures.md),
[`sframe_show()`](https://surveyframe.org/reference/sframe_show.md)

## Examples

``` r
ins <- sframe_demo("first_survey")$instrument
ans <- sframe_registration_answers(ins, "aspredicted")
ans[, c("question", "answer")]
out <- sframe_registration_answers(ins, "osf",
                                   output_file = tempfile(fileext = ".md"),
                                   format = "md")
```
