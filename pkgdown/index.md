# Plan, run and report survey research

Design your questionnaire, plan your analysis and produce a results report in APA 7 style.
Work visually in SurveyStudio or use R.

It serves people who conduct, supervise, review or plan survey research.

<p class="home-actions">
<a class="btn btn-primary" href="articles/templates.html">Explore templates</a>
<a class="btn btn-outline-primary" href="articles/start.html">Get started</a>
</p>

SurveyStudio opens through R. The [setup guide](articles/start.html) explains
installing the required software and opening your first study.

[![CRAN status](https://www.r-pkg.org/badges/version/surveyframe)](https://CRAN.R-project.org/package=surveyframe)
[![CRAN downloads](https://cranlogs.r-pkg.org/badges/grand-total/surveyframe)](https://CRAN.R-project.org/package=surveyframe)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Conducting a survey for your studies?

Plan your research, create your questionnaire, analyse responses and prepare
your report.
[Guidance for survey students](articles/learn/for-students.html)

## Supervising students conducting survey research?

Review each student's analysis plan, compare it with the completed report and
follow recorded amendments and their reasons.
[Guidance for supervisors](articles/learn/for-supervisors.html)

## Reviewing a survey study as an ethics committee?

Examine the proposed study documentation, then review the completed study and
its recorded changes.
[Guidance for ethics committees](articles/learn/for-ethics-committees.html)

## Planning survey research for an NGO or research organisation?

Prepare a pre-analysis plan and keep the questionnaire, analysis decisions and
reporting connected.
[Guidance for NGOs and research organisations](articles/learn/for-research-organisations.html)

## Keep your questionnaire and analysis plan connected

Save your questions, scoring rules, analysis plan and references in a portable
`.sframe` file. Collect responses using your chosen setup, check their quality
and prepare a report that presents the planned analyses alongside the results
and your interpretation.

Record later changes with their reasons so readers can follow the study's
development.

Record your research questions, hypotheses and analysis choices with the
questionnaire before you collect responses.
[How to write the analysis plan](articles/learn/analysis-plan.html).

When the responses arrive, check them, run the planned analyses and prepare
APA 7 tables, figures and references for the supported methods.
[See the report stage](articles/run-a-study-in-surveystudio.html#report).

The design file keeps the questionnaire version, its sources and every
disclosed amendment as a record of your research design.
[Verify a `.sframe` file](https://surveyframe.org/verify/) to check that it
matches the hash recorded when it was saved.

For example, start with the
[course evaluation survey](articles/templates/course-evaluation-survey.html),
plan how you will summarise the ratings, collect responses and prepare a
report for the teaching team. It is an example to adapt to your own course
and questions.

## Start from a template

Each template holds a questionnaire and an example analysis plan to adapt to
your own study.

| Field | Templates |
|---|---|
| Psychology and measurement | [Likert scale questionnaire](articles/templates/likert-scale-questionnaire.html), [Measurement model questionnaire (CFA and SEM)](articles/templates/measurement-model-questionnaire.html) |
| Education | [Course evaluation survey](articles/templates/course-evaluation-survey.html), [Training evaluation before and after](articles/templates/training-evaluation-before-and-after.html) |
| Business | [Customer satisfaction survey](articles/templates/customer-satisfaction-survey.html), [Employee engagement survey](articles/templates/employee-engagement-survey.html), [Supplier and venue selection (decision making)](articles/templates/supplier-and-venue-selection.html) |
| Events and tourism | [Open-ended feedback survey](articles/templates/open-ended-feedback-survey.html) |
| Research methods | [Pilot survey with a small sample](articles/templates/pilot-survey-small-sample.html), [Preparing a survey study for preregistration](articles/templates/pre-registered-survey-sealed-and-amended.html) |

[All questionnaire templates](articles/templates.html)

## How a study runs

| Stage | In SurveyStudio | In R |
|---|---|---|
| **Design** | Write the questions and preview the survey as respondents see it | `sframe_instrument()`, `preview_survey()` |
| **Plan** | Tie each research question to its test, variables, hypotheses and decision rule, before any answer arrives | `sframe_plan()` |
| **Host** | Set up a Google Sheet, yours or your supervisor's, or another survey tool, to receive answers, and pass a test answer | `export_google_sheet()` |
| **Collect** | Download the survey as 1 web page and share its link | `export_survey()` |
| **Responses** | Load the responses, look for failed attention checks, speeding, identical answers across a scale and missing answers, then run the plan as written | `read_responses()`, `sframe_quality_results()`, `run_analysis_plan()` |
| **Report** | Produce a results report in APA 7 style, with the references and every amendment kept in the file | `render_report()`, `sframe_get_references()`, `amend_sframe()`, `sframe_get_amendments()` |

[Run a study in SurveyStudio](articles/run-a-study-in-surveystudio.html) shows
each stage by point and click, and [Run a study in R](articles/run-a-study-in-r.html)
shows the same stages in R.

## Which statistical test should I use?

It depends on what the research question asks, the level of measurement of
the answers (scale, ordinal or nominal) and the design. [Which statistical test
should I use?](articles/docs/methods/choose-a-method.html) walks through 8
charts to the right test, and each of the 58 tests has its own page. In
SurveyStudio, **Help me choose a method** on the Plan screen asks the same
questions and sets the test.

<img src="docs/methods/choose-start.svg" class="img-fluid" alt="Flowchart that starts from what the research question asks and leads to 1 of 8 charts: a difference between groups or conditions, a relationship between variables, predicting an outcome, measuring a construct, descriptive statistics, weighting criteria, ranking alternatives or text analysis.">

<details>
<summary>Show the chart for differences between groups or conditions</summary>

<img src="docs/methods/choose-difference.svg" class="img-fluid" alt="Flowchart for a difference between groups or conditions, by the kind of answer the outcome gives. Scale, such as a score from 2 or more items or age: check the score's reliability first, then, if normality is expected and n is at least 30, the paired t test or the independent t test with Welch's correction, then repeated-measures ANOVA, or one-way ANOVA with Tukey or Games-Howell, two-way ANOVA or ANCOVA, for 3 or more groups or conditions. Otherwise the rank tests. Ordinal, such as 1 Likert item: Wilcoxon signed-rank or Mann-Whitney U, then Friedman or Kruskal-Wallis. Nominal, such as gender: McNemar or chi-squared, then Cochran's Q, or Fisher's exact test when any expected cell count is below 5.">

</details>

## From plan to preregistration

<div class="row">
<div class="col-md-6"><img src="docs/methods/t_test_ind.png" alt="SurveyStudio's Plan dialog for an independent samples t test: the research question, the objective it serves, the grouping variable and the outcome, the hypotheses and the decision rule" class="img-fluid"><p>Each research question is tied to its test and variables in the Plan dialog.</p></div>
<div class="col-md-6"><img src="home/plan-document.png" alt="Page 1 of the pre-analysis plan document written by render_report() before any data: the instrument hash, the study purpose, and a table of objectives and research questions" class="img-fluid"><p>The plan document, with the file's hash, is ready to upload to OSF before data collection.</p></div>
</div>

## The same study in R

Every step in SurveyStudio has an R function, and both write the same
`.sframe` file, so you can switch between them at any point.

```r
install.packages("surveyframe")
library(surveyframe)
demo    <- sframe_demo("first_survey")
results <- run_analysis_plan(demo$responses, demo$instrument)
render_report(demo$instrument, data = demo$responses)
```

Already have data from Google Forms, Qualtrics or REDCap? Describe the
questions, then load the CSV with `read_responses()`. The
[R reference](reference/index.html), the
[worked examples](articles/learn-by-example.html) and the
[changelog](news/index.html) go further.

## FAQ

**Do I need to know R?** You can work without R. SurveyStudio covers every
stage, and each stage also has an R function for when you want to script it.

**Which statistical test should I use?** It depends on what your question
asks, the level of measurement of your answers and the design. The
[method chooser](articles/docs/methods/choose-a-method.html) walks through it,
and **Help me choose a method** on the Plan screen does the same.

**Can I use data I have already collected?** Collected data works too:
describe the questions, then load the CSV with `read_responses()`.

**What is a pre-declared analysis plan?** It is your research questions, each
tied to a test and its variables, written before data collection begins.

**Can I preregister the plan on OSF?** `render_report()` without data writes
the pre-analysis plan with the file's hash, ready to upload to OSF, and
`sframe_registration_answers()` fills AsPredicted's 8 questions.
[Register on OSF](articles/learn/register-on-osf.html) shows
each step.

**How long will it be available?** The GitHub repository is the canonical
source. CRAN archives every release, and the package has its own DOI,
[10.32614/CRAN.package.surveyframe](https://doi.org/10.32614/CRAN.package.surveyframe).
