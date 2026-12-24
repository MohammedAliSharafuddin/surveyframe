<p align="center">
  <img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/wordmark.svg" width="520" alt="surveyframe: From research design to reporting" />
</p>

<h1 align="center">Plan the analysis before data collection. Run it as planned.</h1>

<p align="center">
<strong>surveyframe takes a questionnaire study from design to report in R, with the questions and the analysis plan in one file.</strong><br/>
In most survey projects the questionnaire, the analysis plan and the results live in separate tools, and the link between what was planned and what was run is easy to lose.
surveyframe keeps them together in one <code>.sframe</code> file. You write the questions, tie each research question to its test before data collection begins, and surveyframe runs that plan and produces a results report, with its tables, figures and references in APA 7 style. The interpretation and discussion are yours to write.
Date the plan with an outside time stamp service, and a supervisor or reviewer can check when it was fixed and which changes were logged after it.
</p>

**Work the way that suits you:**

- **SurveyStudio** in your browser, point and click, with no installation
- **R**, with a function for every step
- **[surveyframe skills](https://github.com/MohammedAliSharafuddin/surveyframe-skills)** in your AI assistant. Start from a topic and find your next step. Turn a published scale into items, with each item traced to its source paper. Check a survey export or the numbers in your draft results.

<h3 align="center"><a href="https://studio.surveyframe.org/">Open SurveyStudio in your browser</a></h3>
<p align="center">No installation or account required.</p>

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
  <img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/workflow.png" width="900" alt="Two workflows compared. A disconnected workflow copies, renames and rebuilds work across a document, a form, a spreadsheet, statistics software, sources and a report. The connected surveyframe workflow runs design, plan, seal, responses and report around one .sframe file that keeps the sources with it." />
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

## Features

You write the analysis plan alongside the questionnaire. When responses arrive, surveyframe executes the plan and generates the report.

- SurveyStudio allows you to build, preview and run a complete study using a point-and-click interface. Access it in any browser at [studio.surveyframe.org](https://studio.surveyframe.org/), via a single line of R code or through the RStudio Addins menu.
- Each research question links to its statistical test and variables during the design phase, making the plan ready for preregistration before data collection.
- Reports adhere to APA 7 guidelines, generating tables, figures, effect sizes and references in HTML, Word, PDF, OpenDocument or Quarto source formats.
- Psychometric tools perform reliability checks, item analysis and exploratory factor analysis (EFA). A single model declaration generates confirmatory factor analysis (CFA), structural equation modelling (SEM) and partial least squares SEM (PLS-SEM) syntax.
- For small samples, surveyframe offers exact tests and Firth regression, while decision-making incorporates 10 multi-criteria methods.
- Every questionnaire file includes a content hash and an amendment log. `sframe_date_plan()` or **Date the plan** on Host obtains a dated receipt from an outside service, and the report states whether the plan or the first response came first.
- Send a questionnaire to REDCap or LimeSurvey, and read responses back from REDCap, LimeSurvey, Kobo and Qualtrics.

surveyframe is free and open source under the MIT licence, requiring no user account.
The analysis runs on your own computer. surveyframe stores no responses itself: they go to your own Google Sheet, your own PostgreSQL database or the survey platform you choose.

## How it works

| Stage | In SurveyStudio | In R |
|---|---|---|
| **Design** | Write the questions and preview the survey as respondents will see it | `sframe_instrument()`, `preview_survey()` |
| **Plan** | Link each research question to its test, variables, hypotheses and decision rule before any data collection | `sframe_plan()` |
| **Host** | Set up a Google Sheet or a PostgreSQL database to receive responses, or use another survey tool. Submit a test response, then date the plan | `export_google_sheet()`, `sframe_postgres_setup()`, `sframe_date_plan()` |
| **Collect** | Download the survey as a single web page or, for PostgreSQL, as an app to deploy, and share its link | `export_survey()`, `export_survey_app()` |
| **Responses** | Load the responses, identify failed attention checks, response speeding, identical answers across a scale and missing data, then execute the analysis plan | `read_responses()`, `read_sheet_responses()`, `read_postgres_responses()`, `read_platform_responses()`, `sframe_quality_results()`, `run_analysis_plan()` |
| **Report** | Produce a results report in APA 7 style, with the references and every amendment kept in the file | `render_report()`, `sframe_get_references()`, `amend_sframe()`, `sframe_get_amendments()` |

The "[Run a study in SurveyStudio](https://surveyframe.org/articles/run-a-study-in-surveystudio.html)" guide demonstrates each stage via the point-and-click interface, while the "[Run a study in R](https://surveyframe.org/articles/run-a-study-in-r.html)" guide illustrates the same stages using code.

## Get started

Choose any of 3 routes. SurveyStudio and R write the same `.sframe` file, so you can move between them at any stage, and the skills work alongside both.

### In your browser

Open [studio.surveyframe.org](https://studio.surveyframe.org/) in your browser. No installation is required.

### In R

```r
install.packages("surveyframe")
surveyframe::launch_studio()
```

Alternatively, open the RStudio **Addins** menu, select **surveyframe: Try a demo** and choose a study. This opens the study in SurveyStudio, complete with its questionnaire, analysis plan and demonstration responses.

To get the newest features before they reach CRAN, install the development version:

```r
# install.packages("remotes")
remotes::install_github("MohammedAliSharafuddin/surveyframe")
```

### With an AI assistant

The [surveyframe skills](https://github.com/MohammedAliSharafuddin/surveyframe-skills) take you through a survey study in 5 steps. Each step stops for you to review and approve its result before the next one starts.

1. **Start** (`surveyframe-start`): from a topic to research questions, a method check and the constructs to measure.
2. **Design** (`surveyframe-design`): turn the paper that published a scale into items, each traced to its source, and build the questionnaire.
3. **Bring in data** (`surveyframe-bridge`): map responses exported from another survey platform onto your questionnaire, with a column map you approve.
4. **Analyse** (`surveyframe-analyse`): run the declared plan and keep a dated record of the evidence.
5. **Report** (`surveyframe-report`): write the report and check every number in it against the results.

In a browser chat, upload the browser skill to review a questionnaire, check item sources, inspect an export or check the numbers in a draft. It computes no statistics. In an AI coding assistant on your computer, install the full skills, which run surveyframe in R. The skills repository gives the install steps for each assistant.

> **Use AI output with care:** AI assistants make mistakes, even with these skills. They can misread a source, cite a paper that does not exist or report a number wrongly. You are responsible for every item, decision and result in your study, so check each one against its source and against surveyframe's own output before you use it. The skills cannot establish permission to reuse a scale, ethics approval or the validity of your measures.

## The same study in R

Every step in SurveyStudio corresponds to an R function. Both interfaces write to the same `.sframe` file, allowing you to switch between them at any stage.

```r
library(surveyframe)
demo    <- sframe_demo("first_survey")
results <- run_analysis_plan(demo$responses, demo$instrument)
render_report(demo$instrument, data = demo$responses)
```

If you already have data, describe the questions and load the file. `read_responses()` reads a CSV file, including one from Google Forms or Qualtrics, and `read_platform_responses()` reads an export from REDCap, LimeSurvey or Kobo. The [guides](https://surveyframe.org/articles/guides.html) detail each analysis step.

## Selecting a statistical test

Begin by identifying what your research question asks, such as a difference, relationship, prediction or measurement. Next, consider the level of measurement of your variables (scale, ordinal or nominal) and the study design. In SurveyStudio, the **Help me choose a method** option on the Plan screen guides you through these considerations and configures the test.

Each test has a dedicated page detailing the plan in both SurveyStudio and R, the required sample size, assumption checks and an APA formatted report. Refer to the [statistical test selection guide](https://surveyframe.org/articles/docs/methods/choose-a-method.html) for charts covering relationships, predictions, measurement, descriptive statistics, decision analysis and text analysis.

## From plan to preregistration

<table>
<tr>
<td width="50%"><img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/plan.png" alt="SurveyStudio's Plan dialog for an independent samples t test: the research question, the objective it serves, the grouping variable and the outcome, the hypotheses and the decision rule" /></td>
<td width="50%"><img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/plan-document.png" alt="Page 1 of the pre-analysis plan document written by render_report() before any data: the instrument hash, the study purpose, and a table of objectives and research questions" /></td>
</tr>
<tr>
<td>Each research question is linked to its test and variables in the Plan dialog.</td>
<td>The plan document, with the file's hash, is ready to upload to OSF before data collection.</td>
</tr>
</table>

You can also date the plan yourself. On Host, **Date the plan** sends a hash of the plan note, which holds the plan's fingerprint and nothing else about the study, to a time stamp service and saves the dated receipt it returns. `sframe_check_plan_date()` checks that receipt offline. In the browser version, register the plan on OSF, or date the plan note on a time stamp website and add the receipt it returns. A dated receipt shows that this plan existed by that time. It cannot show that no other plan was written.

The Reproduce and register tab on the Report screen generates the answers required by each registry from the same file, supporting OSF Preregistration, AsPredicted or a generic form. Each answer includes the corresponding registry question number. The questionnaire, indices and tests are presented as tables, and questions requiring selection from registry-specific lists are grouped in a single section.

<p align="center">
  <img src="https://raw.githubusercontent.com/MohammedAliSharafuddin/surveyframe/main/.github/readme/registration-answers.png" width="700" alt="The first page of the OSF Preregistration answers: a cover table with the study, the author with ORCID and CRediT roles, the questionnaire version, its SHA-256 hash, the registry and the date, then a box listing the questions to choose on the OSF form" />
</p>

## Is this the right tool?

Use surveyframe when:

- You want to keep the questionnaire and analysis plan together, either planned before data collection or applied to existing data.
- you are validating a scale or fitting a measurement model
- You need a dated record of your analysis plan, and a list of the changes logged after that date.

Consider alternative tools when:

- You only need to collect responses without an upfront analysis plan (such as Google Forms, Qualtrics, REDCap, [surveydown](https://github.com/surveydown-dev/surveydown)). Note that surveyframe can import their exported data later.
- You need weighted tests or complex-sample variance estimation (such as [survey](https://CRAN.R-project.org/package=survey), [srvyr](https://CRAN.R-project.org/package=srvyr)). surveyframe weights frequencies, means and cross-tabulations only.

## FAQ

**Do I need to know R?**  
No. SurveyStudio covers every stage of the process. Each stage also has a corresponding R function for users who prefer scripting.

**Which statistical test should I use?**  
The choice depends on the research question, the level of measurement of the variables and the study design. The [method chooser](https://surveyframe.org/articles/docs/methods/choose-a-method.html) guides you through this process, as does the **Help me choose a method** feature on the Plan screen.

**Can I use data I have already collected?**  
Yes. Describe the questions and load the existing CSV file using `read_responses()`.

**What is a pre-declared analysis plan?**  
It is a document outlining your research questions, each linked to a specific statistical test and its variables, written before data collection begins.

**Can I preregister the plan on OSF?**  
Yes. Running `render_report()` without data generates the pre-analysis plan, including the file hash, ready for upload to OSF or AsPredicted. The [Register on OSF](https://surveyframe.org/articles/learn/register-on-osf.html) guide details each step.

**How long will it be available?**  
The GitHub repository serves as the canonical source. CRAN archives every release, and the package has its own DOI, [10.32614/CRAN.package.surveyframe](https://doi.org/10.32614/CRAN.package.surveyframe).

<h2 id="cite">Cite</h2>

```r
citation("surveyframe")
```

## Learn more

- [Quantitative Analysis with Small Samples](https://doi.org/10.5281/zenodo.20221929), a companion textbook on the small-sample methods in surveyframe.
- The official [website](https://surveyframe.org/), which hosts [questionnaire templates](https://surveyframe.org/articles/templates.html), [guides](https://surveyframe.org/articles/guides.html) and the [changelog](https://surveyframe.org/news/index.html).

## Contributing

Questions and bug reports are welcome in the [GitHub issues](https://github.com/MohammedAliSharafuddin/surveyframe/issues) section.

## Licence

MIT licence. Copyright 2026 Mohammed Ali Sharafuddin. See the [LICENSE](LICENSE) file.
