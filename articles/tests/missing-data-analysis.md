# Missing values

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Missing values

**When do I use the Missing values?** Use the Missing values when your
research question and data follow this path on the method chooser:
Descriptive statistics → Data screening → Missing values.

## Is it the right test?

Check the path on the [chart for descriptive
statistics](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Quality
report](https://surveyframe.org/articles/tests/data-quality-checks.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Missing values
planned.](../../docs/methods/missing_data.png)

SurveyStudio’s Plan dialog with the Missing values planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "How many of those asked left a question unanswered?",
  method = "missing_data",
  roles = list(variables = list("sessions_attended", "comment"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for missing data. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `branching` demo, in APA 7 style:

> Missing-data diagnostics were computed for 2 variables. (demonstration
> data)

| variable | missing_n | missing_prop | valid_n | not_shown_n | missing_pct |
|----|----|----|----|----|----|
| How many sessions did you attend? | 0 | 0.0000000 | 38 | 12 | 0.00000 |
| Anything you would change about the programme? | 13 | 0.3421053 | 25 | 12 | 34.21053 |

## FAQ

### How do I report the Missing values?

In APA 7 style, for example: Missing-data diagnostics were computed for
2 variables.
