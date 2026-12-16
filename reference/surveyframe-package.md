# surveyframe: Design, Plan, Seal and Report Questionnaire Studies

Design a questionnaire, declare its analysis plan and seal both in 1
verifiable file, then check the responses and report from that plan. The
instrument, an analysis plan declared before data collection and a
measurement or structural model are held in 1 typed, integrity-checked
object (the 'sframe'), so a study's confirmatory tests are fixed before
any response arrives. Includes visual instrument design in a
browser-based builder or a 'Shiny' studio, export to a self-contained
static HTML survey, an embeddable 'Shiny' module, SHA-256
integrity-checked serialisation to the '.sframe' format, multi-page
survey rendering with branching logic, response quality checks, scale
scoring, psychometric diagnostics, analysis-plan execution, model syntax
for EFA, CFA, CB-SEM and PLS-SEM, an interactive response dashboard,
codebooks and reproducible reports. Also supports multi-criteria
decision analysis (AHP, ANP, DEMATEL, TOPSIS, VIKOR, MOORA, SMART,
WASPAS, PROMETHEE II and ELECTRE I) and small-sample methods
(Hodges-Lehmann estimates, exact odds ratios and Firth logistic
regression). Open-ended responses are analysed by term and n-gram
frequency, keyword in context, co-occurrence networks, sentiment,
document-feature matrices and topic models (LDA or structural topic
models).

## Details

### Start here

[`launch_studio()`](https://surveyframe.org/reference/launch_studio.md)
opens SurveyStudio, which takes a study through 5 stages in the order
its left menu lists them: Build, Collect, Analyse, Report and Record.
`launch_studio(demo = "first_survey")` opens it on a whole survey to
try, and in RStudio the Addins menu opens the same screens. In code,
`sframe_demo("first_survey")` loads the same survey, and
[`sframe_list_demos()`](https://surveyframe.org/reference/sframe_list_demos.md)
lists 25 teaching demos.

The functions fall into the 5 stage groups below, in the order of the
stages: Design, Plan, Collect, Analyse and Report. Design covers
previews and amendments, Plan covers references, and Collect covers
reading the responses back. Each group names its SurveyStudio screen and
the functions that do it in code.

### Design

In SurveyStudio, the Design screen, under Build. In SurveyBuilder,
[`launch_builder()`](https://surveyframe.org/reference/launch_builder.md),
the Build mode. In code,
[`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md)
and its makers:
[`sframe_item()`](https://surveyframe.org/reference/sframe_item.md),
[`sframe_choice_set()`](https://surveyframe.org/reference/sframe_choice_set.md),
[`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
[`sframe_branch()`](https://surveyframe.org/reference/sframe_branch.md)
and
[`sframe_attention_check()`](https://surveyframe.org/reference/sframe_attention_check.md).
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
checks the questionnaire and
[`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)
saves it as a `.sframe` file.
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
returns an `sframe_validation` diagnostic, and
[`as_sframe()`](https://surveyframe.org/reference/as_sframe.md) recovers
the validated instrument.

Try it on the Design screen shows the survey as a respondent meets it.
In code,
[`preview_survey()`](https://surveyframe.org/reference/preview_survey.md)
does the same and collects nothing, and
[`run_survey()`](https://surveyframe.org/reference/run_survey.md) runs a
local Shiny survey. A change made after collection starts is an
amendment, logged with its reason and the hash it replaced. In
SurveyStudio, the Amendments screen, under Record. In code,
[`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
read back with
[`sframe_get_amendments()`](https://surveyframe.org/reference/sframe_get_amendments.md).

### Plan

In SurveyStudio, Plan, under Build. In SurveyBuilder, the Plan mode. In
code, `sframe_plan(x) <- plan`, read back with
[`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md).
[`sframe_sample_size_plan()`](https://surveyframe.org/reference/sframe_sample_size_plan.md)
says how many responses the plan needs.

The works a study draws on travel in the `.sframe` file, and the report
lists each one once, at the end. In SurveyStudio, the References screen,
under Record. In code,
[`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md)
and
[`sframe_add_references()`](https://surveyframe.org/reference/sframe_add_references.md).

### Collect

In SurveyStudio, the Host and Collect stages. In SurveyBuilder, Export
survey. In code,
[`export_survey()`](https://surveyframe.org/reference/export_survey.md)
writes a standalone page, optionally saving answers to a Google Sheet
through
[`export_google_sheet()`](https://surveyframe.org/reference/export_google_sheet.md).
[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md)
and
[`sframe_survey_server()`](https://surveyframe.org/reference/sframe_survey_server.md)
put the survey inside your own Shiny app.

The answers come back on the Responses screen, under Collect, and the
Quality screen, under Analyse. In code,
[`read_responses()`](https://surveyframe.org/reference/read_responses.md)
or
[`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md),
then
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md).
[`export_responses()`](https://surveyframe.org/reference/export_responses.md)
writes them with labels for SPSS or Stata.

### Analyse

In SurveyStudio, the Explore, Reliability and validity, and Analyse
screens. In code,
[`score_scales()`](https://surveyframe.org/reference/score_scales.md)
and
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
which runs every research question of the plan, decision analyses
included. The `_results` functions, such as
[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md),
run one analysis on its own.

### Report

In SurveyStudio, the Report screen. In code,
[`render_report()`](https://surveyframe.org/reference/render_report.md),
[`render_results()`](https://surveyframe.org/reference/render_results.md)
and
[`sframe_codebook()`](https://surveyframe.org/reference/sframe_codebook.md).

### The instrument object

The workflow runs on an `sframe` object. It is the single source of
truth for item definitions, scale structure, reverse-coding keys,
branching rules, check specifications, analysis plans and optional model
specifications. Accessors such as
[`sframe_meta()`](https://surveyframe.org/reference/sframe_meta.md),
[`sframe_get_items()`](https://surveyframe.org/reference/sframe_get_items.md),
[`sframe_get_scales()`](https://surveyframe.org/reference/sframe_get_scales.md),
[`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md), and
[`sframe_get_models()`](https://surveyframe.org/reference/sframe_get_models.md)
read its parts without reaching into the object directly.

Some helpers work on plain vectors, for use beside that workflow or on
their own: the text helpers such as
[`sframe_term_frequency()`](https://surveyframe.org/reference/sframe_term_frequency.md),
and the interval helpers
[`sframe_bootstrap_ci()`](https://surveyframe.org/reference/sframe_bootstrap_ci.md),
[`sframe_cohens_d_ci()`](https://surveyframe.org/reference/sframe_cohens_d_ci.md),
[`sframe_cramers_v_ci()`](https://surveyframe.org/reference/sframe_cramers_v_ci.md)
and
[`sframe_eta_sq_ci()`](https://surveyframe.org/reference/sframe_eta_sq_ci.md).

### How functions are named

Names come in 2 kinds, so a function says which stage it belongs to.

- The stage verbs name the step a researcher is taking and carry no
  prefix:
  [`read_sframe()`](https://surveyframe.org/reference/read_sframe.md),
  [`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
  [`write_sframe()`](https://surveyframe.org/reference/write_sframe.md),
  [`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md),
  [`preview_survey()`](https://surveyframe.org/reference/preview_survey.md),
  [`run_survey()`](https://surveyframe.org/reference/run_survey.md),
  [`export_survey()`](https://surveyframe.org/reference/export_survey.md),
  [`read_responses()`](https://surveyframe.org/reference/read_responses.md),
  [`export_responses()`](https://surveyframe.org/reference/export_responses.md),
  [`score_scales()`](https://surveyframe.org/reference/score_scales.md),
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
  [`render_report()`](https://surveyframe.org/reference/render_report.md),
  [`launch_builder()`](https://surveyframe.org/reference/launch_builder.md)
  and
  [`launch_studio()`](https://surveyframe.org/reference/launch_studio.md).

- Everything else takes `sframe_`: the makers such as
  [`sframe_item()`](https://surveyframe.org/reference/sframe_item.md)
  and
  [`sframe_scale()`](https://surveyframe.org/reference/sframe_scale.md),
  the listers such as
  [`sframe_get_items()`](https://surveyframe.org/reference/sframe_get_items.md),
  the accessors such as
  [`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md),
  the `_results` functions such as
  [`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md),
  which return results and write no file, the `sframe_syntax_`
  generators, the plots and the demo library.

Lister names use the `sframe_get_` prefix, such as
[`sframe_get_items()`](https://surveyframe.org/reference/sframe_get_items.md).
The names used before 0.4.3 still work, silently. The help page
[`?superseded`](https://surveyframe.org/reference/superseded.md) lists
each old name with its replacement.

### File format

Instruments are stored as UTF-8 JSON files with the `.sframe` extension.
Each file includes a SHA-256 integrity hash for reproducibility
auditing.

## See also

Useful links:

- <https://surveyframe.org>

- <https://github.com/MohammedAliSharafuddin/surveyframe>

- Report bugs at
  <https://github.com/MohammedAliSharafuddin/surveyframe/issues>

Other Entry points:
[`launch_studio()`](https://surveyframe.org/reference/launch_studio.md)

## Author

**Maintainer**: Mohammed Ali Sharafuddin <mohammedali.page@gmail.com>
([ORCID](https://orcid.org/0000-0001-5247-2964))

Authors:

- Mohammed Ali Sharafuddin <mohammedali.page@gmail.com>
  ([ORCID](https://orcid.org/0000-0001-5247-2964))
