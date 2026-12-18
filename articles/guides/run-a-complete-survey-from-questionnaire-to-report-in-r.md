# How to run a complete survey, from questionnaire to report, in R

Run a whole survey study in R: write the questionnaire and its plan,
collect responses, check them, analyse them as planned and write the
report.

The example in this guide is *Event feedback*: a short feedback survey
for a 3-day professional event, run to find what share of attendees came
for the first time and whether first-time attendees are a different age
from returning ones, before the programme is planned again.

## In SurveyStudio

1.  In RStudio, open the **Addins** menu, choose **surveyframe: Try a
    demo** and pick `first_survey`.
2.  Read the questionnaire on the **Design** screen, then open **Plan**
    to see the 4 research questions and their methods. RQ4, the data
    quality question, says which respondents the plan excludes.
3.  Open **Quality** and read **Who was flagged, and why**: 3
    respondents rushed through in under a third of the median time, 1
    sent another respondent’s answers again 4 minutes later, and 1
    answered only the first question. The plan excludes all 5. Leave
    **Apply the plan’s exclusions** ticked to apply them, so **Analyse**
    and **Report** use the other 50 respondents.
4.  On **Analyse**, run the plan, then export the report from
    **Report**.

## In R

``` r

library(surveyframe)
d <- sframe_demo("first_survey")
d$instrument                          # the questionnaire and its plan
sframe_plan_quality(d$responses, d$instrument)   # who was flagged, and whom the plan excludes
export_survey(d$instrument, "survey.html")   # the survey web page
results <- run_analysis_plan(d$responses, d$instrument)
render_report(d$instrument, d$responses, output_file = "report.html")
```

## The research questions and what the report gives

| Research question | Method | What the report gives |
|----|----|----|
| What share of attendees came for the first time? | Frequencies and percentages | The APA 7 sentence and a table, with a chart where the method has one |
| How old are attendees? | Descriptive statistics | The APA 7 sentence and a table, with a chart where the method has one |
| Do first-time and returning attendees differ in age? | Welch’s t test (independent samples) | The APA 7 sentence and a table, with a chart where the method has one |
| Which respondents does the plan exclude, and why? | Response quality checks | The APA 7 sentence and a table, with a chart where the method has one |

Run the example in SurveyStudio or R to see the results, each marked as
demonstration data.

## Related

- [Questionnaire
  templates](https://surveyframe.org/articles/templates.md)
- [All how-to guides](https://surveyframe.org/articles/guides.md)
