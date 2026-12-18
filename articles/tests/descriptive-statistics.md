# Descriptive statistics

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Descriptive statistics

**When do I use descriptive statistics?** Use descriptive statistics
when your research question and data follow this path on the method
chooser: Descriptive statistics → Univariate → Scale → Descriptives.

## Is it the right method?

Check the path on the [Descriptive statistics
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-describe-the-data-first).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with descriptive statistics
planned.](../../docs/methods/descriptives.png)

SurveyStudio’s Plan dialog with descriptive statistics planned.

In R, the same plan, after `demo <- sframe_demo("first_survey")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "How old are attendees?",
  method = "descriptives",
  roles = list(variables = "age")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `first_survey` demo, in APA 7 style:

> For “How old are you?”, *M* = 39.35, *SD* = 10.78, *n* = 48.
> (demonstration data)

| Variable | *N* | Valid *n* | Missing | *M* | *SD* | *Mdn* | IQR | Min | Max | Skewness | Kurtosis | *SE* | 95% CI *LL* | 95% CI *UL* |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
| How old are you? | 50 | 48 | 2 | 39.35 | 10.78 | 41.00 | 15.50 | 18.00 | 60.00 | −0.12 | −0.80 | 1.56 | 36.22 | 42.48 |

## FAQ

### How do I report descriptive statistics?

In APA 7 style, for example: For “How old are you?”, *M* = 39.35, *SD* =
10.78, *n* = 48.
