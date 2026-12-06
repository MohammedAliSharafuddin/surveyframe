# Descriptives

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Descriptives

**When do I use the Descriptives?** Use the Descriptives when your
research question and data follow this path on the method chooser:
Descriptive statistics → Univariate → Scale → Descriptives.

## Is it the right test?

Check the path on the [chart for descriptive
statistics](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Descriptives
planned.](../../docs/methods/descriptives.png)

SurveyStudio’s Plan dialog with the Descriptives planned.

In R, the same plan:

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

No sample-size calculation is built in for descriptives. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `first_survey` demo, in APA 7 style:

> For “How old are you?”, *M* = 39.35, *SD* = 10.78, *n* = 48.
> (demonstration data)

| Variable | N | Valid N | Missing | Mean | SD | Median | IQR | Min | Max | Skewness | Kurtosis | SE | 95% CI lower | 95% CI upper |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
| How old are you? | 50 | 48 | 2 | 39.35417 | 10.77722 | 41 | 15.5 | 18 | 60 | -0.122749 | -0.8012876 | 1.555558 | 36.22479 | 42.48355 |

## FAQ

### How do I report the Descriptives?

In APA 7 style, for example: For “How old are you?”, *M* = 39.35, *SD* =
10.78, *n* = 48.
