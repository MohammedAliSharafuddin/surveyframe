# Launch the SurveyStudio interface

Opens the SurveyStudio Shiny application, the visual interface for
working with an instrument. It follows the study in 6 stages: Design
(open or build the questionnaire, and try it), Plan (declare its
analyses), Host (connect the Google Sheet), Collect (share the survey),
Responses (load the responses, check their quality, explore them, check
reliability and validity, and run the plan) and Report (the report, its
references and the amendment log). On a phone a tab bar shows the 6
stages. On a wider screen the sidebar groups them under Design and Plan,
Host and Collect, Responses, and Report.

## Usage

``` r
launch_studio(
  instrument = NULL,
  responses = NULL,
  respondent_id = NULL,
  submitted_at = NULL,
  meta_cols = NULL,
  strict = TRUE,
  screen = "auto",
  port = NULL,
  host = "127.0.0.1",
  launch.browser = interactive(),
  demo = NULL,
  path = getwd()
)
```

## Arguments

- instrument:

  An `sframe` object or NULL.

- responses:

  A data.frame, tibble, CSV file path or NULL.

- respondent_id:

  Character or NULL. Response ID column when `responses` is a CSV path.

- submitted_at:

  Character or NULL. Submission time column when `responses` is a CSV
  path.

- meta_cols:

  Character vector or NULL. Metadata columns when `responses` is a CSV
  path.

- strict:

  Logical. Passed to
  [`read_responses()`](https://surveyframe.org/reference/read_responses.md)
  when `responses` is a CSV path.

- screen:

  The screen to open on. One of `"auto"`, which picks by what you
  supply, or a screen name, given here with its sidebar label: `"open"`
  (Open Questionnaire), `"design"` (Design), `"preview"` (Design with
  its canvas in Try it, the whole survey working), `"host"` (Host),
  `"collect"` (Collect), `"responses"` (Responses), `"codebook"`
  (Codebook), `"quality"` (Quality), `"missing"` (Missing data),
  `"dashboard"` (Explore), `"reliability"` (Reliability and validity),
  `"analysis"` (Analyse), `"export"` (Report), `"references"`
  (References) or `"amendments"` (Amendments). `"data"` is accepted for
  `"responses"`. Plan has no screen value of its own: open `"design"`
  and switch the builder to Plan.

- port:

  TCP port for the Shiny server.

- host:

  Host address passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html).

- launch.browser:

  Logical. Whether to open the browser automatically. Defaults to
  [`interactive()`](https://rdrr.io/r/base/interactive.html).

- demo:

  Optional. A demo name from
  [`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md).
  Studio then opens with that demo's instrument and responses loaded, in
  place of `instrument` and `responses`, which must be left out.
  `"input_types"` uses every input type Studio supports. A banner names
  it as a demo, and Save to Studio keeps its changes in the session.
  Download the `.sframe` to keep a copy.

- path:

  The folder Save to Studio writes the questionnaire to, as
  `<title>.sframe`. Defaults to the working directory when SurveyStudio
  starts. A save replaces the file it wrote earlier in the same session
  for the same questionnaire. Any other file of that name keeps its
  content, and the save takes the next numbered name, such as
  `<title> (2).sframe`. When Studio cannot write to the folder, or under
  webR, the save stays in the session and Download .sframe writes the
  file.

## Value

Called for its side effect of running the app. When the app closes, the
value [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html)
returns, invisibly.

## Details

The Design screen holds the SurveyBuilder. Save to Studio makes the
survey the questionnaire Studio has open and writes it to `path` as
`<title>.sframe`.
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md)
opens the builder on its own.

## See also

[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md),
[`read_sframe()`](https://surveyframe.org/reference/read_sframe.md),
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)

Other Entry points:
[`surveyframe-package`](https://surveyframe.org/reference/surveyframe-package.md)

## Examples

``` r
if (interactive()) {
launch_studio()

# A demo, opened on its Design screen
launch_studio(demo = "two_group", screen = "design")

demo <- sframe_demo("two_group")
launch_studio(instrument = demo$instrument, launch.browser = FALSE)

launch_studio(
  instrument    = demo$instrument,
  responses     = demo$responses,
  respondent_id = "respondent_id",
  submitted_at  = "submitted_at"
)
}
```
