# Quality report

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Quality report

**When do I use the Quality report?** Use the Quality report when your
research question and data follow this path on the method chooser:
Descriptive statistics → Data screening → Quality report.

## Is it the right test?

Check the path on the [chart for descriptive
statistics](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Missing
values](https://surveyframe.org/articles/tests/missing-data-analysis.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Quality report
planned.](../../docs/methods/quality.png)

SurveyStudio’s Plan dialog with the Quality report planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ6",
  research_question = "Do respondents meet attention check and data quality thresholds?",
  method = "quality",
  roles = list()
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for quality. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `input_types` demo, in APA 7 style:

> Data quality checks flagged 10 of 120 respondents (8.3%).
> (demonstration data)

| Check | Type | Result |
|----|----|----|
| Instructional attention check | Attention check | 95.8% pass (5 fail) |
| Digital experience | Straight-lining | not checked, 3 items, minimum 4 (straightline_min_items) |
| Behavioural intention | Straight-lining | not checked, 2 items, minimum 4 (straightline_min_items) |
| How far do you agree that each part of the service was good? | Straight-lining | 4.2% flagged |
| All answers | Duplicate rows | 0 flagged |
| Within 60 minutes | Repeated answers | 0 flagged |
| 2 questions with limits | Outside the accepted range | 0 flagged |
| Every coded answer | Outside the codebook | none |

## FAQ

### How do I report the Quality report?

In APA 7 style, for example: Data quality checks flagged 10 of 120
respondents (8.3%).
