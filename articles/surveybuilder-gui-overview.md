# The visual workflow: SurveyBuilder, SurveyStudio, and the Explore screen

`surveyframe` has 3 graphical entry points, kept separate on purpose,
each mapping onto a part of the research-design workflow.

- [`launch_builder()`](https://surveyframe.org/reference/launch_builder.md)
  opens SurveyBuilder, a standalone questionnaire builder. It runs in
  the browser, saves `.sframe` files, and authors the analysis plan and
  the model. Its statistics run in SurveyStudio or R.
- [`launch_studio()`](https://surveyframe.org/reference/launch_studio.md)
  opens SurveyStudio, the workflow hub. With R behind it, it opens a
  designed instrument, previews it exactly as deployed, uploads
  responses, runs quality and reliability checks, runs the analysis
  plan, and exports the report, the deployable survey, and the Sheets
  collector. SurveyStudio designs the survey through SurveyBuilder,
  which its Design screen holds.
- `launch_studio(screen = "dashboard")` opens the Explore screen, a
  response explorer with filters, for an instrument and response data
  that already exist.

## Input-types demo

The input-types demo covers the main controls available in SurveyBuilder
and SurveyStudio. The 2 decision item types, `pairwise_comparison` and
`criteria_weight`, sit outside this demo. They get their own worked
example in the [multi-criteria decision
analysis](https://surveyframe.org/articles/mcdm-analysis.md) vignette,
because they only make sense alongside a declared decision method and a
set of alternatives.

``` r

demo      <- sframe_demo("input_types")
instr     <- demo$instrument
responses <- demo$responses

table(vapply(instr$items, function(x) x$type, character(1)))
dim(responses)
```

## SurveyBuilder: the Plan mode

SurveyBuilder runs entirely in the browser, with no R behind it, so it
authors the design and leaves the computing to R or SurveyStudio. Its
Plan mode has 3 tabs, Plan, Declared analyses and Expected outputs, with
a 3-panel layout underneath: a list of variables and constructs on the
left, the research questions in the middle, and an output preview with
the model builder on the right.

The Plan tab is where the research design is written. The “+ Add
research question” button opens a form that records the research
question, the family and method, the significance level, the variables
that fill each role, and the decision rule. The form offers only the
role set a method needs and reads the measurement level of each
variable, so a saved plan is coherent.

![SurveyBuilder in Plan mode with the Edit Analysis Plan dialog open.
The dialog shows the research question, Variable X and Variable Y role
dropdowns, Pearson correlation as the method, a significance level of
0.05, the null and alternative hypotheses, the reporting references, the
planned output and assumptions, and the decision
rule.](figures/gui-builder-analyse-plan.png)

The Declared analyses tab lists the plans that need data, and Expected
outputs sketches the report they will fill. Neither computes anything.
SurveyBuilder stores each plan with an empty result, because the browser
cannot run R. The statistics are produced later, either in an R session
with
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
or in SurveyStudio. The output preview on the right shows counts, such
as the number of plans, the number of data-dependent run items, and the
number of saved models.

The model builder, also on the right, creates constructs from the scales
and adds structural paths. The `.sframe` stores that model
specification, and surveyframe can generate lavaan or seminr syntax from
it. The Google Sheets tab of Survey settings does not collect data on
its own. It downloads the Apps Script collector with **Generate
collector (.gs)** and lists the steps to deploy it. In R,
`export_google_sheet(instr, sheet_url = "...", output_dir = ".")` writes
the same collector.

## SurveyStudio: the screens

SurveyStudio is a Shiny application, so it can run R. Its left
navigation follows the study in 4 groups: Design and Plan (Open
Questionnaire, Design and Plan), Host and Collect (Host and Collect),
Responses (Responses, Codebook, Quality, Missing data, Explore,
Reliability and validity, and Analyse) and Report (Report, References
and Amendments). Below 900 px the same screens sit under a bar of 6
stages: Design, Plan, Host, Collect, Responses and Report. Design holds
SurveyBuilder, and Plan opens it in its Plan mode.

![SurveyStudio's Responses screen. The left navigation lists the screens
in their groups. The main panel reads responses from a deployed Google
Sheet, with fields for the sheet's ID or URL, its tab and the response
ID and time columns, and below it loads a CSV file, with fields for the
respondent ID and submitted-at columns and a strict column
check.](figures/gui-studio-responses.png)

Every change Studio records as an amendment goes through 1 dialog. It
shows the scales, models and research questions the change touches,
suggests the next version and says why (a design amendment moves the
minor number, a correction the patch number), then records it with
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md) or
cancels. Studio opens it from 5 places: a save from Design of an
instrument with a history, a revised `.sframe` imported on the
Amendments screen, “Drop from scale” under a result that flags an item,
“Put back” for an item dropped in the session, and “Record as amendment”
on Quality and Responses after removing bots or correcting data. Put
back is a second amendment, so the history keeps both. The Amendments
screen lists that history oldest first, with the date, kind, reason,
what changed and the content hashes before and after, and the status
line gives the version and the count, such as “1.1.0, 2 amendments”.
Exporting the amended instrument keeps the log inside the `.sframe`
file, readable later with
[`sframe_get_amendments()`](https://surveyframe.org/reference/sframe_get_amendments.md).

### The same amendment in a script

The script route takes the same steps: read the instrument, find the
flagged items, drop one, record the drop, write the file, run the plan
again and report.

``` r

d <- sframe_demo("likert_scale")
results <- run_analysis_plan(d$responses, d$instrument)
flags <- sframe_item_flags(results[[2]])
flags[, c("item", "reason")]

revised <- sframe_drop_items(d$instrument, "org_4", from = "organisation")
#> Dropped org_4 from scale organisation. The questions and their answers stay.
#> Record it with amend_sframe().
amended <- amend_sframe(d$instrument, revised,
  reason_code = "model_respecification",
  reason_text = flags$reason[1], tier = "design",
  deviation_report = "org_4 dropped from organisation after the reliability check flagged it.",
  version = "1.1.0")
sframe_get_amendments(amended)[, c("tier", "reason_text", "changed_fields")]

path <- tempfile(fileext = ".sframe")
write_sframe(amended, path)
rerun <- run_analysis_plan(d$responses, read_sframe(path))
```

`render_report(read_sframe(path), d$responses, sections = "full")` then
writes the full report, whose Reproducibility section gives the version
and the amendment list.

The References screen lists the works the instrument cites and adds more
from pasted BibTeX, each with where the instrument cites it. Citing a
source needs no amendment, and the references travel in the exported
`.sframe` file. It is the only place a source is added: on the Report
screen, type @ in an interpretation to cite one of them, and “Manage
references” leads back here, so a report never cites a source the
`.sframe` file does not record. A reference can be cited by a research
question’s hypotheses or by the study once they are written.

Design’s canvas has 2 modes. Edit draws the selected question as
respondents see it, beside its editor. Try it runs the whole survey,
working, from the edits made so far, saved or not, with collection
switched off: the page is the exported HTML, so limits, skip logic and
pages behave as they will for respondents. Share this survey, in
Design’s head, goes on to Collect.

The Analyse screen runs the declared plan. It shows the plan read-only,
with each research question’s method, variables, declared hypotheses
and, for a cross-tab, the percentages, and “Change plan” opens Plan, the
only plan editor. When response data have been loaded, it calls
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
and shows a card for each research question: the APA result, the effect
size, a formatted table and the chart, across the width of the screen. A
plan changed once responses are loaded is a design amendment, so the
save opens the amendment dialog with the changed research questions in
the deviation report.

The Report screen produces the written report through
[`render_report()`](https://surveyframe.org/reference/render_report.md),
in 5 tabs: Interpret (read each result and write what it means),
Configure (the report’s options, including the reference style), Report
preview, Export report, and Reproduce and register. A choice made in one
tab stays when you switch to another, and “Download .sframe” beside the
title saves the `.sframe` file. Its options include the codebook,
quality, missing data, descriptives, reliability, the saved
analysis-plan results, and the model appendices. The per-question report
produced by
[`render_results()`](https://surveyframe.org/reference/render_results.md)
in an R session is a separate route to a written report and is covered
in [Survey design and live
results](https://surveyframe.org/articles/surveyframe.md). The screen
makes 2 products. Export report writes the finished report, in HTML or
PDF, and in Word or OpenDocument when Quarto is found. Reproduce and
register writes the reproducible source: a zipped folder holding
`report.qmd`, the `.sframe` file, the responses, the references and a
manifest, from `render_report(format = "qmd")`. Open `report.qmd` in
RStudio or Positron and render it, and it recomputes every number and
checks it.

## Recommended workflow

1.  Use
    [`launch_builder()`](https://surveyframe.org/reference/launch_builder.md)
    to create or revise the questionnaire, the plan, and the model.
2.  Save the instrument as a `.sframe` file.
3.  Use
    [`read_sframe()`](https://surveyframe.org/reference/read_sframe.md)
    to load the saved instrument in R.
4.  Use
    [`read_responses()`](https://surveyframe.org/reference/read_responses.md)
    to import collected data.
5.  Use
    [`launch_studio()`](https://surveyframe.org/reference/launch_studio.md)
    to inspect the instrument and responses together, to run the plan on
    the Analyse screen, and to write the report on Report.
6.  Use `launch_studio(screen = "dashboard")` for response exploration
    with filters.

## RStudio Addins

In RStudio, the same tools open from the **Addins** menu in the toolbar.
The 5 commands are listed under **surveyframe:** and are searchable by
that prefix in the command palette. Each one needs the rstudioapi
package.

![The RStudio Addins menu, searched for sur, listing 5 commands under
SURVEYFRAME: Try a demo, Build a new questionnaire, Open a
questionnaire, Analyse a saved questionnaire, and Insert starter
questionnaire.](figures/gui-rstudio-addins.png)

| Command | What opens | What it needs |
|----|----|----|
| surveyframe: Try a demo | SurveyStudio, on Design, with a demo’s questionnaire, plan and responses loaded | RStudio alone, the demo chosen in a dialog |
| surveyframe: Build a new questionnaire | SurveyStudio, on Design, with an empty questionnaire | RStudio alone |
| surveyframe: Open a questionnaire | SurveyStudio, on Open Questionnaire | RStudio alone, open a `.sframe` there |
| surveyframe: Analyse a saved questionnaire | SurveyStudio, on Responses, with the questionnaire loaded | a `.sframe` file, chosen in a dialog |
| surveyframe: Insert starter questionnaire | a template in the active R script, at the cursor | an open R script |

The commands follow the groups of SurveyStudio’s side menu, from Design
and Plan to Responses and Report:

``` text
Build a new questionnaire -> design and plan -> save .sframe ->
Analyse a saved questionnaire -> upload responses -> run the plan ->
export the report
```

SurveyBuilder, the standalone builder, opens from the console with
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md).

The starter questionnaire holds the study (a problem statement, 2
objectives and the sampling plan), a 5-point set of answer options, a
group question, 3 items, 1 scale, and 2 research questions, each naming
the objective it serves: a reliability check and a comparison of the 2
groups. It validates as inserted. It ends with a commented
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)
line for saving it. When a command has to stop, because RStudio is
closed, the console has focus, or a file fails to load, it prints one
message saying why and what to do next.

## Demo launchers

This vignette leaves the demo launchers unevaluated, because CRAN
examples and vignettes leave browsers closed.

``` r

launch_builder(demo = "input_types")
launch_studio(demo = "first_survey", screen = "preview")
launch_studio(demo = "first_survey", screen = "dashboard")
```

`launch_builder(demo = "input_types")` injects the demo state into a
temporary copy of `survey_builder.html` and opens it, so the demo
questions, scales, and analysis plan are visible at once.
`launch_studio(demo = "first_survey", screen = "preview")` opens
SurveyStudio with a short instrument and its response data already
loaded. Any name from
[`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md)
works as `demo`. Setting `screen = "dashboard"` opens the Explore screen
with the same demo data.

## Standalone builder

``` r

builder_file <- launch_builder(open = FALSE)
builder_file
```

Use SurveyBuilder for questionnaire, plan, and model authoring. Response
exploration and plan execution belong in SurveyStudio.

## Studio workflow hub

``` r

launch_studio(
  instrument     = instr,
  responses      = responses,
  screen         = "analysis",
  launch.browser = FALSE
)
```

SurveyStudio reads the objects passed by
[`launch_studio()`](https://surveyframe.org/reference/launch_studio.md).
With response data present, `screen = "auto"` opens Explore. With an
instrument alone it opens Design in Try it, and with neither it opens
Open Questionnaire. `screen = "analysis"` opens the Analyse screen
explicitly.

## Explore

``` r

launch_studio(
  instrument     = instr,
  responses      = responses,
  screen         = "dashboard",
  launch.browser = FALSE
)
```

Use the Explore screen after data collection to explore responses. Each
filter takes the question’s label and choice labels, and the date range
follows `submitted_at`.

![SurveyStudio's Explore screen on its Overview tab: 3 filters named by
their questions and a date range on submitted_at, tiles for 120
responses, 120 filtered responses, 22 items, 2 scales, 1 check and the
date range, and the questionnaire summary.](figures/gui-dashboard.png)

## Known limitations

SurveyBuilder stores short autosave recovery data in browser
`localStorage`. Browsers can clear that storage when site data are
cleared, when private browsing is used, or when a storage quota is
reached. Save a `.sframe` file before closing the browser when the work
matters.

SurveyBuilder first tries the browser `crypto.subtle` API for SHA-256
hashing and then uses the bundled JavaScript fallback. This supports
browsers that restrict `crypto.subtle` on local `file://` pages.

## Moving files between tools

The `.sframe` file is the shared object between the visual tools and the
R workflow. It carries the questions, the analysis plan, and the model
in one file.

1.  Build or edit the questionnaire, plan, and model in SurveyBuilder.
2.  Save the `.sframe` file.
3.  Load it in R with
    [`read_sframe()`](https://surveyframe.org/reference/read_sframe.md).
4.  Import responses with
    [`read_responses()`](https://surveyframe.org/reference/read_responses.md).
5.  Use SurveyStudio’s Explore and Quality screens for response checking
    and reporting.
