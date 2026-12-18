<p align="center">
  <img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/wordmark.svg" width="520" alt="surveyframe: From research design to reporting" />
</p>

<h1 align="center">Your analysis starts before the data arrive</h1>

<p align="center">
<strong>One study. One connected plan.</strong><br/>
surveyframe is an R package for questionnaire design, a pre-declared analysis plan, statistical tests chosen before the data, and APA 7 reports.<br/>
Your supervisor can review what was planned, see what changed and reproduce how the results were produced, all from the study's files.<br/>
Design, collect and analyse in SurveyStudio, where you point and click through every step, or script every step in R.
</p>

<h3 align="center"><a href="https://studio.surveyframe.org/">Open SurveyStudio in your browser at studio.surveyframe.org</a></h3>
<p align="center">No install and no account.</p>

<p align="center">
  <a href="https://CRAN.R-project.org/package=surveyframe"><img src="https://www.r-pkg.org/badges/version/surveyframe" alt="CRAN version" /></a>
  <a href="https://CRAN.R-project.org/package=surveyframe"><img src="https://cranlogs.r-pkg.org/badges/grand-total/surveyframe" alt="CRAN downloads" /></a>
  <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-0a6f6d.svg" alt="MIT licence" /></a>
  <a href="https://github.com/MohammedAliSharafuddin/surveyframe"><img src="https://img.shields.io/github/stars/MohammedAliSharafuddin/surveyframe?style=flat&color=0a6f6d" alt="GitHub stars" /></a>
  <a href="https://github.com/MohammedAliSharafuddin/surveyframe/actions/workflows/R-CMD-check.yaml"><img src="https://github.com/MohammedAliSharafuddin/surveyframe/actions/workflows/R-CMD-check.yaml/badge.svg" alt="R-CMD-check" /></a>
</p>

<p align="center">
  Visit the <a href="https://surveyframe.org/">website</a> to
  <a href="https://surveyframe.org/articles/start.html">get started</a>, browse the
  <a href="https://surveyframe.org/articles/templates.html">templates</a> and the
  <a href="https://surveyframe.org/articles/docs.html">documentation</a>,
  <a href="https://surveyframe.org/verify/">verify a file</a> or
  <a href="https://surveyframe.org/articles/cite.html">cite surveyframe</a>.
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/workflow.png" width="900" alt="Two workflows compared. A disconnected workflow copies, renames and rebuilds work across a document, a form, a spreadsheet, statistics software, sources and a report. The connected surveyframe workflow runs build, plan, seal, run and report around one .sframe file that keeps the sources with it." />
</p>

<table>
<tr>
<td width="72%"><img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/studio.png" alt="SurveyStudio's Design screen on a laptop with a rating question open: the question list on the left, the survey as respondents see it in the centre and the question's settings on the right" /></td>
<td width="28%"><img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/studio-phone.png" alt="The same Design screen on a phone: undo, redo, download and Save to Studio above the question list, and the stages in a bar at the bottom" /></td>
</tr>
<tr>
<td>SurveyStudio on a laptop, with a question open.</td>
<td>The same study on a phone.</td>
</tr>
</table>

## What you get

You write your analysis plan with your questions. When the answers arrive, surveyframe runs that plan and writes the report.

- SurveyStudio lets you build, preview and run a whole study by point and click. Open it in any browser at [studio.surveyframe.org](https://studio.surveyframe.org/), or from 1 line of R or the RStudio Addins menu.
- Each research question is tied to its test and its variables at design time, so the plan is ready to preregister before the data arrive.
- Reports follow APA 7, with tables, figures, effect sizes and references as HTML, Word, PDF or OpenDocument, or as a Quarto source file.
- Psychometric tools run reliability, item analysis and EFA, and a single model declaration writes the CFA, SEM and PLS-SEM syntax.
- Small samples get exact tests and Firth regression, and decisions get 10 multi-criteria methods.
- Every questionnaire file carries a hash of its contents and an amendment log that anyone can verify.

surveyframe is free and open source under the MIT licence, and it needs no account.
The analysis runs on your computer, and you choose where responses are collected and stored.

## How it works

| Stage | In SurveyStudio | In R |
|---|---|---|
| **Design** | Write the questions and preview the survey as respondents see it | `sframe_instrument()`, `preview_survey()` |
| **Plan** | Tie each research question to its test, variables, hypotheses and decision rule, before any answer arrives | `sframe_plan()` |
| **Host** | Set up your own Google Sheet, or another survey tool, to receive answers, and pass a test answer | `export_google_sheet()` |
| **Collect** | Download the survey as 1 web page and share its link | `export_survey()` |
| **Responses** | Load the responses, look for failed attention checks, speeding, identical answers across a scale and missing answers, then run the plan as written | `read_responses()`, `sframe_quality_results()`, `run_analysis_plan()` |
| **Report** | Write the APA 7 report, with the references and every amendment kept in the file | `render_report()`, `sframe_get_references()`, `amend_sframe()`, `sframe_get_amendments()` |

[Run a study in SurveyStudio](https://surveyframe.org/articles/run-a-study-in-surveystudio.html) shows each stage by point and click, and [Run a study in R](https://surveyframe.org/articles/run-a-study-in-r.html) shows the same stages in code.

## Get started

In your browser, open [studio.surveyframe.org](https://studio.surveyframe.org/). Nothing to install.

In R:

```r
install.packages("surveyframe")
surveyframe::launch_studio()
```

Or open RStudio's **Addins** menu, choose **surveyframe: Try a demo** and pick a study. It opens in SurveyStudio with its questionnaire, plan and demonstration responses.

To get the newest features before they reach CRAN, install the development version:

```r
# install.packages("remotes")
remotes::install_github("MohammedAliSharafuddin/surveyframe")
```

## The same study in R

Every step in SurveyStudio has an R function, and both write the same `.sframe` file, so you can switch between them at any point.

```r
library(surveyframe)
demo    <- sframe_demo("first_survey")
results <- run_analysis_plan(demo$responses, demo$instrument)
render_report(demo$instrument, data = demo$responses)
```

Already have data from Google Forms, Qualtrics or REDCap? Describe the questions, then load the CSV with `read_responses()`. The [how-to guides](https://surveyframe.org/articles/guides.html) show each analysis step by step.

## Which statistical test should I use?

Start from what your research question asks: a difference, a relationship, a prediction or a measurement. Then follow the level of measurement of your answers (scale, ordinal or nominal) and the design. In SurveyStudio, **Help me choose a method** on the Plan screen asks these questions and sets the test.

Every test has its own page with the plan in SurveyStudio and in R, the sample size, the assumption check and an APA report: see [Which statistical test should I use?](https://surveyframe.org/articles/docs/methods/choose-a-method.html), with charts for relationships, predictions, measurement, descriptive statistics, decision analysis and text analysis.

## From plan to preregistration

<table>
<tr>
<td width="50%"><img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/plan.png" alt="SurveyStudio's Plan dialog for an independent samples t test: the research question, the objective it serves, the grouping variable and the outcome, the hypotheses and the decision rule" /></td>
<td width="50%"><img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/plan-document.png" alt="Page 1 of the pre-analysis plan document written by render_report() before any data: the instrument hash, the study purpose, and a table of objectives and research questions" /></td>
</tr>
<tr>
<td>Each research question is tied to its test and variables in the Plan dialog.</td>
<td>The plan document, with the file's hash, is ready to upload to OSF before data collection.</td>
</tr>
</table>

The Reproduce and register tab on the Report screen writes the answers each registry asks for, from the same file: the OSF Preregistration, AsPredicted or a generic form. Each answer carries the registry's question number. The questionnaire, the indices and the tests are set out as tables, and the questions that the registry answers from its own lists are gathered in one box.

<p align="center">
  <img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/registration-answers.png" width="700" alt="The first page of the OSF Preregistration answers: a cover table with the study, the author with ORCID and CRediT roles, the questionnaire version, its SHA-256 hash, the registry and the date, then a box listing the questions to choose on the OSF form" />
</p>

## Is it the right tool?

Use surveyframe when:

- you want the questionnaire and its analysis plan kept together, planned before collection or added to data you already have
- you are validating a scale or fitting a measurement model
- you need an audit trail showing the plan did not change after the results

Another tool fits better when:

- you only need to collect responses, with no plan up front (Google Forms, Qualtrics, REDCap, [surveydown](https://github.com/surveydown-dev/surveydown)). surveyframe can read their exported data later.
- you need weighting or complex-sample variance ([survey](https://CRAN.R-project.org/package=survey), [srvyr](https://CRAN.R-project.org/package=srvyr)). surveyframe works alongside them.

## FAQ

**Do I need to know R?** You can work without R. SurveyStudio covers every stage, and each stage also has an R function for when you want to script it.

**Which statistical test should I use?** It depends on what your question asks, the level of measurement of your answers and the design. The [method chooser](https://surveyframe.org/articles/docs/methods/choose-a-method.html) walks through it, and **Help me choose a method** on the Plan screen does the same.

**Can I use data I have already collected?** Collected data works too: describe the questions, then load the CSV with `read_responses()`.

**What is a pre-declared analysis plan?** It is your research questions, each tied to a test and its variables, written before any response arrives.

**Can I preregister the plan on OSF?** `render_report()` without data writes the pre-analysis plan with the file's hash, ready to upload to OSF or AsPredicted, and [Register on OSF](https://surveyframe.org/articles/learn/register-on-osf.html) shows each step.

**How long will it be available?** The GitHub repository is the canonical source, and every CRAN release is deposited on Zenodo with its own DOI.

<h2 id="cite">Cite</h2>

```r
citation("surveyframe")
```

## Learn more

- [Quantitative Analysis with Small Samples](https://doi.org/10.5281/zenodo.20221929), a companion textbook on the small-sample methods in surveyframe.
- [Website](https://surveyframe.org/), [questionnaire templates](https://surveyframe.org/articles/templates.html), [how-to guides](https://surveyframe.org/articles/guides.html) and [changelog](https://surveyframe.org/news/index.html).

## Contributing

Questions and bug reports are welcome in [issues](https://github.com/MohammedAliSharafuddin/surveyframe/issues).

## Licence

MIT, copyright 2026 Mohammed Ali Sharafuddin. See [LICENSE](LICENSE).
