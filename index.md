# Plan, run and report survey research

Design your questionnaire, plan your analysis and prepare an APA 7
report. Work visually in SurveyStudio or use R.

It serves people who conduct, supervise, review or plan survey research.

[Explore templates](https://surveyframe.org/articles/templates.md) [Get
started](https://surveyframe.org/articles/start.md)

SurveyStudio opens through R. The [setup
guide](https://surveyframe.org/articles/start.md) explains installing
the required software and opening your first study.

[![CRAN
status](https://www.r-pkg.org/badges/version/surveyframe)](https://CRAN.R-project.org/package=surveyframe)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/grand-total/surveyframe)](https://CRAN.R-project.org/package=surveyframe)
[![License:
MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Conducting a survey for your studies?

Plan your research, create your questionnaire, analyse responses and
prepare your report. [Guidance for survey
students](https://surveyframe.org/articles/learn/for-students.md)

## Supervising students conducting survey research?

Review each student’s analysis plan, compare it with the completed
report and follow recorded amendments and their reasons. [Guidance for
supervisors](https://surveyframe.org/articles/learn/for-supervisors.md)

## Reviewing a survey study as an ethics committee?

Examine the proposed study documentation, then review the completed
study and its recorded changes. [Guidance for ethics
committees](https://surveyframe.org/articles/learn/for-ethics-committees.md)

## Planning survey research for an NGO or research organisation?

Prepare a pre-analysis plan and keep the questionnaire, analysis
decisions and reporting connected. [Guidance for NGOs and research
organisations](https://surveyframe.org/articles/learn/for-research-organisations.md)

## Keep your questionnaire and analysis plan connected

Save your questions, scoring rules, analysis plan and references in a
portable `.sframe` file. Collect responses using your chosen setup,
check their quality and prepare a report that presents the planned
analyses alongside the results and your interpretation.

Record later changes with their reasons so readers can follow the
study’s development.

Record your research questions, hypotheses and analysis choices with the
questionnaire before you collect responses. [How to write the analysis
plan](https://surveyframe.org/articles/learn/analysis-plan.md).

When the responses arrive, check them, run the planned analyses and
prepare APA 7 tables, figures and references for the supported methods.
[See the report
stage](https://surveyframe.org/articles/run-a-study-in-surveystudio.html#report).

The design file keeps the questionnaire version, its sources and every
disclosed amendment as a record of your research design. [Verify a
`.sframe` file](https://surveyframe.org/verify/) to check that it
matches the hash recorded when it was saved.

For example, start with the [course evaluation
survey](https://surveyframe.org/articles/templates/course-evaluation-survey.md),
plan how you will summarise the ratings, collect responses and prepare a
report for the teaching team. It is an example to adapt to your own
course and questions.

## Start from a template

Each template holds a questionnaire and an example analysis plan to
adapt to your own study.

| Field | Templates |
|----|----|
| Psychology and measurement | [Likert scale questionnaire](https://surveyframe.org/articles/templates/likert-scale-questionnaire.md), [Measurement model questionnaire (CFA and SEM)](https://surveyframe.org/articles/templates/measurement-model-questionnaire.md) |
| Education | [Course evaluation survey](https://surveyframe.org/articles/templates/course-evaluation-survey.md), [Training evaluation before and after](https://surveyframe.org/articles/templates/training-evaluation-before-and-after.md) |
| Business | [Customer satisfaction survey](https://surveyframe.org/articles/templates/customer-satisfaction-survey.md), [Employee engagement survey](https://surveyframe.org/articles/templates/employee-engagement-survey.md), [Supplier and venue selection (decision making)](https://surveyframe.org/articles/templates/supplier-and-venue-selection.md) |
| Events and tourism | [Open-ended feedback survey](https://surveyframe.org/articles/templates/open-ended-feedback-survey.md) |
| Research methods | [Pilot survey with a small sample](https://surveyframe.org/articles/templates/pilot-survey-small-sample.md), [Preparing a survey study for preregistration](https://surveyframe.org/articles/templates/pre-registered-survey-sealed-and-amended.md) |

[All questionnaire
templates](https://surveyframe.org/articles/templates.md)

## How a study runs

| Stage | In SurveyStudio | In R |
|----|----|----|
| **Design** | Write the questions and preview the survey as respondents see it | [`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md), [`preview_survey()`](https://surveyframe.org/reference/preview_survey.md) |
| **Plan** | Tie each research question to its test, variables, hypotheses and decision rule, before any answer arrives | [`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md) |
| **Host** | Set up your own Google Sheet, or another survey tool, to receive answers, and pass a test answer | [`export_google_sheet()`](https://surveyframe.org/reference/export_google_sheet.md) |
| **Collect** | Download the survey as 1 web page and share its link | [`export_survey()`](https://surveyframe.org/reference/export_survey.md) |
| **Responses** | Load the responses, look for failed attention checks, speeding, identical answers across a scale and missing answers, then run the plan as written | [`read_responses()`](https://surveyframe.org/reference/read_responses.md), [`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md), [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md) |
| **Report** | Write the APA 7 report, with the references and every amendment kept in the file | [`render_report()`](https://surveyframe.org/reference/render_report.md), [`sframe_get_references()`](https://surveyframe.org/reference/sframe_get_references.md), [`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md), [`sframe_get_amendments()`](https://surveyframe.org/reference/sframe_get_amendments.md) |

[Run a study in
SurveyStudio](https://surveyframe.org/articles/run-a-study-in-surveystudio.md)
shows each stage by point and click, and [Run a study in
R](https://surveyframe.org/articles/run-a-study-in-r.md) shows the same
stages in R.

## Which statistical test should I use?

It depends on what the research question asks, the level of measurement
of the answers (scale, ordinal or nominal) and the design. [Which
statistical test should I
use?](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
walks through 8 charts to the right test, and each of the 58 tests has
its own page. In SurveyStudio, **Help me choose a method** on the Plan
screen asks the same questions and sets the test.

![Flowchart that starts from what the research question asks and leads
to 1 of 8 charts: a difference between groups or conditions, a
relationship between variables, predicting an outcome, measuring a
construct, descriptive statistics, weighting criteria, ranking
alternatives or text analysis.](docs/methods/choose-start.svg)

Show the chart for differences between groups or conditions

![Flowchart for a difference between groups or conditions, by the kind
of answer the outcome gives. Scale, such as a score from 2 or more items
or age: check the score's reliability first, then, if normality is
expected and n is at least 30, the paired t test or the independent t
test with Welch's correction, then repeated-measures ANOVA, or one-way
ANOVA with Tukey or Games-Howell, two-way ANOVA or ANCOVA, for 3 or more
groups or conditions. Otherwise the rank tests. Ordinal, such as 1
Likert item: Wilcoxon signed-rank or Mann-Whitney U, then Friedman or
Kruskal-Wallis. Nominal, such as gender: McNemar or chi-squared, then
Cochran's Q, or Fisher's exact test when any expected cell count is
below 5.](docs/methods/choose-difference.svg)

## From plan to preregistration

![SurveyStudio's Plan dialog for an independent samples t test: the
research question, the objective it serves, the grouping variable and
the outcome, the hypotheses and the decision
rule](docs/methods/t_test_ind.png)

Each research question is tied to its test and variables in the Plan
dialog.

![Page 1 of the pre-analysis plan document written by render_report()
before any data: the instrument hash, the study purpose, and a table of
objectives and research questions](home/plan-document.png)

The plan document, with the file’s hash, is ready to upload to OSF
before data collection.

## The same study in R

Every step in SurveyStudio has an R function, and both write the same
`.sframe` file, so you can switch between them at any point.

``` r

install.packages("surveyframe")
library(surveyframe)
demo    <- sframe_demo("first_survey")
results <- run_analysis_plan(demo$responses, demo$instrument)
render_report(demo$instrument, data = demo$responses)
```

Already have data from Google Forms, Qualtrics or REDCap? Describe the
questions, then load the CSV with
[`read_responses()`](https://surveyframe.org/reference/read_responses.md).
The [R reference](https://surveyframe.org/reference/index.md), the
[worked examples](https://surveyframe.org/articles/learn-by-example.md)
and the [changelog](https://surveyframe.org/news/index.md) go further.

## FAQ

**Do I need to know R?** You can work without R. SurveyStudio covers
every stage, and each stage also has an R function for when you want to
script it.

**Which statistical test should I use?** It depends on what your
question asks, the level of measurement of your answers and the design.
The [method
chooser](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
walks through it, and **Help me choose a method** on the Plan screen
does the same.

**Can I use data I have already collected?** Collected data works too:
describe the questions, then load the CSV with
[`read_responses()`](https://surveyframe.org/reference/read_responses.md).

**What is a pre-declared analysis plan?** It is your research questions,
each tied to a test and its variables, written before any response
arrives.

**Can I preregister the plan on OSF?**
[`render_report()`](https://surveyframe.org/reference/render_report.md)
without data writes the pre-analysis plan with the file’s hash, ready to
upload to OSF, and
[`sframe_registration_answers()`](https://surveyframe.org/reference/sframe_registration_answers.md)
fills AsPredicted’s 8 questions. [Register on
OSF](https://surveyframe.org/articles/learn/register-on-osf.md) shows
each step.

**How long will it be available?** The GitHub repository is the
canonical source, and every CRAN release is deposited on Zenodo with its
own DOI.
