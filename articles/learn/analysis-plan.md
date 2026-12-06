# Plan first, analyse second: the analysis plan in surveyframe

For each research question, record what you expect to find, which
measurements you will use and how you will analyse them, before any
responses arrive. surveyframe keeps this plan in the questionnaire file.
In SurveyStudio, choose **Plan** in the left menu and add each research
question in the Plan dialog. The analyses then run as written.

## What each research question records

Each research question records 7 things.

- The research question itself, written in words.
- The hypotheses. The null hypothesis (H0) states that there is no
  difference or relation, and the alternative hypothesis (H1) states
  what you expect to find.
- The method, such as an independent samples t-test or a binary logistic
  regression.
- The variables, each in its role, such as the outcome you measure, the
  group you compare or the predictors you use.
- The significance level, alpha, for a method that tests a hypothesis.
- The decision rule, which says what result will count as support.
- The objective of the study that the question serves.

Depending on the method, the Plan dialog also records 4 more choices.

- It records the direction of the test, 2-sided, or 1-sided when you
  expect a direction.
- It records the test to report if the assumption checks fail, with the
  planned test beside it.
- It works out how many respondents the test needs for the effect you
  expect.
- It lists the sources to cite for the method.

## Why before the data

A plan written after seeing the data can bend to fit it. A plan declared
first is saved in the questionnaire file. The file carries a hash, a
code calculated from its contents, so any change to the plan gives the
file a new hash. A change can be recorded as an amendment with its
reason, so a reader can tell the planned analyses from any added later.

## The pre-analysis plan

[`render_report()`](https://surveyframe.org/reference/render_report.md)
with no data, or SurveyStudio before any responses are loaded, writes
the plan as a document: the study, the questionnaire, each research
question with its method and decision rule, and what a preregistration
still asks for. See [Register your plan on
OSF](https://surveyframe.org/articles/learn/register-on-osf.md).

## When the plan must change

A change after the answers arrive is recorded as an **amendment**.
Record what changed and why. The amendment record identifies the
affected parts of the study, and the report shows each recorded change.
Each amendment is also either a correction, which fixes data or wording,
or a design amendment, which changes what is measured or analysed. The
amendment log stays in the file, so the change is on the record.
