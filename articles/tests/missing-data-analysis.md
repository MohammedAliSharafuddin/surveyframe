# Missing-data analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Missing-data analysis

**When do I use missing-data analysis?** Use missing-data analysis when
your research question and data follow this path on the method chooser:
Descriptive statistics → Data screening → Missing values.

## Is it the right method?

Check the path on the [Descriptive statistics
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-describe-the-data-first).
Alternatives on the same branch: [data quality
checks](https://surveyframe.org/articles/tests/data-quality-checks.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with missing-data analysis
planned.](../../docs/methods/missing_data.png)

SurveyStudio’s Plan dialog with missing-data analysis planned.

In R, the same plan, after `demo <- sframe_demo("branching")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `branching` demo, in APA 7 style:

> Missing-data diagnostics were computed for 2 variables. (demonstration
> data)

| Variable | Missing *n* | Missing proportion | Valid *n* | Not shown *n* |
|----|----|----|----|----|
| How many sessions did you attend? | 0 | .00 | 38 | 12 |
| Anything you would change about the programme? | 13 | .34 | 25 | 12 |

## FAQ

### How do I report missing-data analysis?

In APA 7 style, for example: Missing-data diagnostics were computed for
2 variables.
