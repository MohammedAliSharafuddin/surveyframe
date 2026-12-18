# Format a result table's cells as an APA 7 report prints them

The cells of a table from
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
as both report engines and
[`sframe_format_result()`](https://surveyframe.org/reference/sframe_format_result.md)
print them, so a table shows the same numbers wherever it appears. A p
value column shows 3 decimals with the APA 7 form `.032`, or `<.001`. A
column bounded by 1, such as `r`, `tau` or `alpha`, drops its leading
zero. Other numbers show 2 decimals. Whole numbers in an integer column,
a column of counts (n, df, Frequency) or a percentage column show no
decimals. A p value above .999 shows `>.999`. A missing value is a blank
cell.

## Usage

``` r
sframe_apa_cells(x, digits = 2)

sframe_apa_col_labels(names, format = c("html", "markdown"), conf_level = 0.95)
```

## Arguments

- x:

  A data frame, such as a result's `table`.

- digits:

  Decimals for numbers other than p values.

- names:

  Column names.

- format:

  `"html"` for HTML headings, `"markdown"` for the pipe tables of Word,
  OpenDocument and PDF reports.

- conf_level:

  The confidence level a `ci_low` or `ci_high` heading states.

## Value

A data frame of character columns with the same names.

## Details

Both are exported for code that writes its own tables in the same style,
and because the Quarto report template runs in a separate R session
against the installed package.

`sframe_apa_col_labels()` gives the headings both report engines print
for a table's columns: words for a column such as `valid_n` ("Valid
*n*"), statistic symbols in italics (*M*, *SD*, *Mdn*, *SE*) and the
confidence level in an interval heading ("95% CI *LL*").

## See also

[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`render_report()`](https://surveyframe.org/reference/render_report.md)

Other Report functions:
[`render_report()`](https://surveyframe.org/reference/render_report.md),
[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`sframe_analysis_qmd()`](https://surveyframe.org/reference/sframe_analysis_qmd.md),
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
sframe_apa_cells(data.frame(t = 2.345, p = 0.004, r = 0.53, n = 40L))
sframe_apa_col_labels(c("valid_n", "mean", "sd", "ci_low"), "markdown")
```
