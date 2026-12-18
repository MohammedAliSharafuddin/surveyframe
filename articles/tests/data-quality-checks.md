# Data quality checks

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Data quality checks

**When do I use data quality checks?** Use data quality checks when your
research question and data follow this path on the method chooser:
Descriptive statistics → Data screening → Quality report.

## Is it the right method?

Check the path on the [Descriptive statistics
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-describe-the-data-first).
Alternatives on the same branch: [missing-data
analysis](https://surveyframe.org/articles/tests/missing-data-analysis.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with data quality checks
planned.](../../docs/methods/quality.png)

SurveyStudio’s Plan dialog with data quality checks planned.

In R, the same plan, after `demo <- sframe_demo("input_types")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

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

### How do I report data quality checks?

In APA 7 style, for example: Data quality checks flagged 10 of 120
respondents (8.3%).
