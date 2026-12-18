# Run a study in R

A study in surveyframe passes through the same 6 stages as SurveyStudio.
Design and Plan write the questionnaire and its analysis plan, Host and
Collect publish the survey and gather the answers, Responses checks them
and runs the plan, and Report writes the APA 7 report and keeps the
references and every amendment. This page runs each stage in R, in
sections that follow the 5 groups of SurveyStudio’s side menu: Build,
Collect, Analyse, Report and Record. The `.sframe` file it writes opens
in SurveyStudio too, so a study can move between the 2. This page is for
readers who keep their analysis in R scripts.

The examples use the `paired` demo, a training evaluation measured
before and after. Its data are demonstration data, made up for teaching,
and every output made from them says so.

For a guided tour at the R console, run
`demo("tour", package = "surveyframe")`. The `verify` guided tour saves
an instrument with its hash, changes a copy and shows the integrity
check with `demo("verify", package = "surveyframe")`.

## Open a study

``` r

library(surveyframe)
d <- sframe_demo("paired")
d
```

To open a study of your own, read its file:

``` r

ins <- read_sframe("my_study.sframe")
```

## 1. Build

### Design the questionnaire

The parts are built with
[`sframe_item()`](https://surveyframe.org/reference/sframe_item.md),
[`sframe_choice_set()`](https://surveyframe.org/reference/sframe_choice_set.md),
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md)
and
[`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md).
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)
saves the file with its integrity hash.

``` r

write_sframe(d$instrument, "paired.sframe")
```

### Plan the analysis

The plan is a list of research questions, each a plain list, passed to
`sframe_instrument(analysis_plan = )` or set later with
`sframe_plan(ins) <- plan`. Each records the question, the objective it
serves, the variables in their roles, the method, the hypotheses and the
decision rule.

``` r

d$instrument$analysis_plan[[1]]
```

Before collecting, write the plan down.
[`render_report()`](https://surveyframe.org/reference/render_report.md)
given the instrument alone writes the pre-analysis plan, a document to
submit to OSF, Zenodo or an ethics committee.

``` r

render_report(d$instrument, output_file = "paired-plan.pdf", format = "pdf")
```

## 2. Collect

``` r

export_survey(d$instrument, "paired-survey.html",
              endpoint_url = "https://script.google.com/macros/s/.../exec")
export_google_sheet(d$instrument, sheet_url = "https://docs.google.com/spreadsheets/d/...",
                    output_dir = ".")
```

## 3. Analyse

### Check the answers

``` r

responses <- read_responses("paired-responses.csv", d$instrument,
                            respondent_id = "respondent_id")
sframe_quality_results(responses, d$instrument)
```

[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md)
reports how well each scale holds together.

### Run the plan

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)
runs the declared plan, as declared.

``` r

results <- run_analysis_plan(d$responses, d$instrument)
results
```

## 4. Report

``` r

render_report(d$instrument, d$responses, output_file = "paired-report.docx",
              format = "docx")
```

The report names the instrument’s hash, so a reader can check that the
questionnaire analysed is the one planned.

## 5. Record

[`sframe_get_references()`](https://surveyframe.org/reference/sframe_get_references.md)
lists the sources the questionnaire and plan cite. A change after
collection starts goes through
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
with its reason, and
[`sframe_get_amendments()`](https://surveyframe.org/reference/sframe_get_amendments.md)
lists every recorded change.

``` r

sframe_get_references(d$instrument)
sframe_get_amendments(d$instrument)
```

## Prefer to point and click?

The same 6 stages run in SurveyStudio. See [Run a study in
SurveyStudio](https://surveyframe.org/articles/run-a-study-in-surveystudio.md).

To practise on a study close to yours, [Learn by
example](https://surveyframe.org/articles/learn-by-example.md) walks
through 25 teaching demos, from a first survey to models and provenance.
