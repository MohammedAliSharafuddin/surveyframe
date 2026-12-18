# Render a reproducible survey report

Writes the study's report as HTML, Word, PDF or OpenDocument: the study,
data quality, descriptives, reliability and validity, the result of each
research question, the codebook and the references, with a record of the
files it was made from. Quarto is the report engine. Where Quarto is not
installed yet, surveyframe still writes a plain results page with the
numbers, tables, charts and APA result lines, under a banner that links
to the Quarto installation page. The full report needs Quarto. Quarto
renders in a fresh R session, which loads the installed surveyframe.
Where that session cannot load it, as after `devtools::load_all()`
alone, the HTML page says so and Word, OpenDocument and PDF stop with a
message that says so.

## Usage

``` r
render_report(
  instrument,
  data = NULL,
  output_file = NULL,
  output_path = NULL,
  format = c("html", "pdf", "docx", "odt", "qmd"),
  include_quality = NULL,
  include_reliability = NULL,
  include_codebook = NULL,
  include_missing = NULL,
  include_descriptives = NULL,
  include_analysis = NULL,
  include_models = NULL,
  include_study = NULL,
  include_distributions = NULL,
  include_references = NULL,
  include_provenance = NULL,
  include_reproducibility = NULL,
  plot_palette = c("web", "print"),
  interpretations = NULL,
  show_code = TRUE,
  references = NULL,
  csl = NULL,
  title = NULL,
  authors = NULL,
  figures = getOption("surveyframe.figures"),
  figure_dir = NULL,
  open = interactive(),
  sections = getOption("surveyframe.report_sections", "standard")
)
```

## Arguments

- instrument:

  An `sframe` object.

- data:

  A `tibble` or `data.frame` of responses, or `NULL` for the
  pre-analysis plan: a document to submit to OSF, Zenodo or an ethics
  committee before collecting data. It holds a title page with the
  instrument's hash and how to verify it, the study, the participant
  information, the questionnaire in order with its branching in words,
  the scales and their scoring, each research question with its
  hypotheses, method in words, reference, variables, significance level
  and decision rule, the models and amendments, and the references. It
  states only what was planned: what a preregistration also asks for and
  the instrument does not hold is named in a message, and listed on
  SurveyStudio's Report screen under Before you register. Quarto writes
  it in every format, and the built-in engine writes a plain HTML
  version.

- output_file:

  Character or NULL. The output file path. When NULL, a temporary file
  is written and its path returned.

- output_path:

  Character or NULL. Alias for `output_file`. When `output_file` is a
  bare file name and `output_path` a folder, the report is written as
  that file in that folder. Otherwise, if both are supplied,
  `output_file` takes precedence.

- format:

  Character. Output format: `"html"` (default), `"pdf"`, `"docx"`
  (Word), `"odt"` (OpenDocument) or `"qmd"` (the Quarto source). Word
  and OpenDocument go through Quarto, styled by bundled APA 7 reference
  documents (Times New Roman 12, double spacing, APA headings), and stop
  with a message when Quarto is not found. In the browser build (webR),
  where Quarto cannot run, Word is written by surveyframe from the
  built-in HTML page. PDF goes through Quarto and LaTeX when a LaTeX
  engine is found (TinyTeX, or xelatex or lualatex on the PATH), through
  the Typst Quarto bundles otherwise, and without Quarto prints the
  built-in HTML page through
  [`pagedown::chrome_print()`](https://rdrr.io/pkg/pagedown/man/chrome_print.html),
  which needs the pagedown package (in Suggests) and a local Chrome or
  Chromium. The returned path's `"converter"` attribute names the route:
  `"quarto-latex"`, `"quarto-typst"`, `"pagedown"` or `"quarto"` for
  Word and OpenDocument, and `"surveyframe-docx"` for Word in the
  browser. Every route renders offline. `"qmd"` writes the Quarto source
  of the report as a folder, named by `output_file` (a trailing `.qmd`
  is dropped), which must be new or empty: `report.qmd`, the `.sframe`,
  `responses.csv`, the bibliography and its style, the results record
  and `manifest.json`, and no `_quarto.yml`. Open `report.qmd` in
  RStudio or Positron and render it. It recomputes every number from the
  folder's files and checks them, through
  [`sframe_report_source()`](https://surveyframe.org/reference/sframe_report_source.md).
  Writing the folder needs no Quarto.

- include_quality:

  Logical or NULL. Whether to include the data quality report. Requires
  `data`. `NULL` (default) follows `sections`: off in standard, on in
  full.

- include_reliability:

  Logical or NULL. Whether to include reliability diagnostics. Requires
  `data`. `NULL` (default): on.

- include_codebook:

  Logical or NULL. Whether to include the instrument codebook. `NULL`
  (default) follows `sections`.

- include_missing:

  Logical or NULL. Whether to include the missing-data report. Requires
  `data`. `NULL` (default) follows `sections`.

- include_descriptives:

  Logical or NULL. Whether to include descriptive statistics. Requires
  `data`. `NULL` (default): on. In standard, the table leaves out the
  items a descriptive or frequency research question already reports,
  and names those research questions. When nothing is left, the section
  is left out.

- include_analysis:

  Logical or NULL. Whether to include analysis-plan results when `data`
  are supplied and the instrument has an `analysis_plan`. `NULL`
  (default): on.

- include_models:

  Logical or NULL. Whether to include saved model JSON and generated
  syntax. `NULL` (default) follows `sections`.

- include_study:

  Logical or NULL. Whether to open the report with the study: its
  problem, the sample, and its objectives with the research questions
  that serve them. `NULL` (default) follows `include_analysis` when that
  is set, and is on otherwise.

- include_distributions:

  Logical or NULL. Whether to include the response distribution charts.
  Requires `data`. `NULL` (default) follows `sections`, and is off when
  `include_descriptives` is `FALSE`.

- include_references:

  Logical or NULL. Whether to list the references cited at the end of
  the main text. Citations in the text stay. `NULL` (default): on.

- include_provenance:

  Logical or NULL. Whether to include the provenance appendix: the
  hashes of the instrument, the responses and the results record. `NULL`
  (default) follows `sections`, except for `format = "qmd"`: a report
  source folder always has it, since it says there whether the numbers
  still match. The top of every report gives the instrument's short hash
  either way.

- include_reproducibility:

  Logical or NULL. Whether to include the reproducibility appendix: the
  instrument version and hash, the engine, the analysis seed and the
  amendments. `NULL` (default) follows `sections`.

- plot_palette:

  One of `"web"` (brand colours, for on-screen reading) or `"print"`
  (black, grey and white, for a journal-ready or print-friendly report).
  Applied to every chart the report embeds. See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

- interpretations:

  Named list or NULL. Written interpretations keyed by research question
  id, added after the results are known. Each research question's
  section prints the hypotheses and planned decision rule it declared
  before its result, with or without an entry. An entry prints after the
  result and its chart, as a paragraph with no label, in place of any
  interpretation the research question holds. Interpretations are report
  content only and are never written into the instrument.

- show_code:

  Logical. Whether each result carries a folded "Show R code" section
  with the statistical call that produced it, built by
  [`sframe_syntax_result()`](https://surveyframe.org/reference/sframe_syntax_result.md)
  from the same resolved specification the analysis ran. Defaults to
  `TRUE`. A method
  [`sframe_syntax_result()`](https://surveyframe.org/reference/sframe_syntax_result.md)
  does not cover shows no such section.

- references:

  Optional further
  [`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md)
  records, for example the works a host cites in the written
  interpretations, which are cited in text as `[@id]`. The instrument's
  own references
  ([`sframe_add_references()`](https://surveyframe.org/reference/sframe_add_references.md))
  and the methods' references are always included.

- csl:

  The citation style of the references: a bundled style name, `"apa"`
  (APA 7, the default), `"chicago-author-date"`, `"harvard"` (Cite Them
  Right), `"ieee"` or `"mla"`, or the path to a Citation Style Language
  (`.csl`) file, such as one saved from https://www.zotero.org/styles.
  Styles are never fetched from the network. The style's name and
  SHA-256 go into the results record and the manifest, and a `.qmd`
  report folder holds a copy named for it, so a rerun uses that copy.
  The built-in engine formats APA 7 only and says so when another style
  is asked for. An unknown name stops with a message listing the 5
  bundled names.

- title:

  Character or `NULL`. The report's title. Defaults to the instrument's
  title.

- authors:

  Character vector or `NULL`. The report's authors, shown under the
  title. Defaults to the instrument's authors, and is left out when
  there are none.

- figures:

  List or `NULL`. Size, resolution and format for every figure in the
  report: any of `width` and `height` in inches, `dpi` and `format`,
  `"png"` or `"svg"` inside the report. For example
  `list(width = 6.5, height = 4, dpi = 300)`. Absent entries keep each
  engine's own default. Defaults to the `surveyframe.figures` option, so
  a host can set it once with
  `options(surveyframe.figures = list(dpi = 300))`.

- figure_dir:

  Character or `NULL`. A directory to write each analysis plan chart
  into as its own file, through
  [`sframe_save_figures()`](https://surveyframe.org/reference/sframe_save_figures.md),
  at the size, resolution and format in `figures`, where `format` may
  also be `"tiff"`, `"jpeg"` or `"pdf"`. Needs `data`. Defaults to 300
  dpi at 6.5 by 4 inches where `figures` names none.

- open:

  Logical. Whether to show the finished report: in the viewer pane of
  RStudio, Positron or VS Code, and in the web browser otherwise.
  Defaults to `TRUE` in an interactive session and `FALSE` in a script.
  Nothing opens during a knitr or Quarto render.

- sections:

  `"standard"` (default) or `"full"`: which sections a report has when
  their `include_*` argument is left `NULL`. Standard is the report a
  student writes: the study, each amendment with its reason and
  deviation from the plan, descriptives, reliability and validity, the
  results and the references. Full adds the quality and missing-data
  reports, the response distributions, the codebook, the saved models,
  and the provenance and reproducibility appendices. An `include_*`
  argument set to `TRUE` or `FALSE` overrides either. The option
  `surveyframe.report_sections` sets the default for a session.

## Value

The output file path, invisibly.

## Which Quarto

The first copy of Quarto that runs `quarto --version` is used, searched
in this order: the executable named by the `QUARTO_PATH` environment
variable, `quarto` on the PATH, `RSTUDIO_QUARTO` (set inside RStudio),
the copy bundled with RStudio, then the copy bundled with Positron.
RStudio and Positron do not put their copies on the PATH, so a report
rendered outside them found none before 0.4.3. `QUARTO_PATH` takes the
path of the executable itself, as in the quarto package. The Quarto
report gives the version used and where it was found, and the returned
path carries the executable as its `"quarto"` attribute.
`options(surveyframe.use_quarto = FALSE)` uses the built-in engine
whatever is installed. Quarto 1.7.0 or later supplies Typst 0.12 or
later, which keeps a long table's number and title together at a page
break. An older Quarto copy continues to render and reports that this
caption may split across pages.

## Markdown in text fields

A research question, H0, H1, decision rule, interpretation, study
problem or deviation report may hold Markdown: bold, italic, bulleted
and numbered lists, links, `[@key]` citations, `~sub~`, `^sup^`,
footnotes `^[...]` and equations, `$...$` inline and `$$...$$` display
(an opening `$` needs a non-space on its right and a closing `$` a
non-space on its left and no digit after it, so "costs \$5 and \$10"
stays prose). The `.sframe` keeps the text as typed. The Quarto report
renders it, with equations as MathML, which needs no script or network.
The built-in page renders it with commonmark and prints each equation's
TeX in monospace. Shortcodes, raw blocks, `:::` fences, heading lines, a
`---` line and HTML tags print as typed, R code in a field is never run,
and `@word` is a citation only when `word` is the key of a reference the
report holds.

## Results record, manifest and provenance

Beside every report `render_report()` writes 2 files named after it. For
`report.html` they are `report_results.json`, the plan results as
canonical JSON (sorted keys, full precision, no timestamp, so the same
instrument and responses give the same file), and
`report_manifest.json`, the SHA-256 of the instrument content, the
responses, the results record and the report as generated, with the
surveyframe and R versions and the time. A report edited later, as a
Word copy is meant to be, no longer matches its recorded hash, while the
results record still does. The Provenance section at the top of the
report gives the instrument hash and whether
[`read_sframe()`](https://surveyframe.org/reference/read_sframe.md)
verified it, the number of amendments, the responses SHA-256 and the
results record's SHA-256. The responses are hashed as JSON by column, so
the same values give the same hash in any file format.

## References

The Quarto report cites in text, author and year, and lists every work
it cites once, in a References section at the end, formatted by pandoc's
citation processor in the chosen style. That covers the methods' own
references, the sources the instrument cites for its items, scales,
research questions and models, and `references`. The built-in HTML
engine, used when Quarto is unavailable, lists the methods' references
the same way.

## See also

[`sframe_codebook()`](https://surveyframe.org/reference/sframe_codebook.md),
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md),
[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md)

Other Report functions:
[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`sframe_analysis_qmd()`](https://surveyframe.org/reference/sframe_analysis_qmd.md),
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
instr <- read_sframe(
  system.file("extdata", "demos", "two_group.sframe",
              package = "surveyframe")
)
responses <- read_responses(
  system.file("extdata", "demos", "two_group_responses.csv",
              package = "surveyframe"),
  instr,
  respondent_id = "respondent_id",
  submitted_at = "submitted_at",
  meta_cols = "started_at"
)
# \donttest{
old <- options(surveyframe.use_quarto = FALSE)
out <- tryCatch(
  render_report(
    instr,
    data = responses,
    output_file = tempfile(fileext = ".html"),
    include_reliability = FALSE,
    include_analysis = FALSE
  ),
  finally = options(old)
)
sframe_show(out)
# }
```
