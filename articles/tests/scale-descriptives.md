# Scale descriptives

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Scale descriptives

**When do I use the Scale descriptives?** Use the Scale descriptives
when your research question and data follow this path on the method
chooser: Descriptive statistics → Multi-item scale → Scale descriptives.

## Is it the right test?

Check the path on the [chart for descriptive
statistics](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Scale descriptives
planned.](../../docs/methods/scale_descriptives.png)

SurveyStudio’s Plan dialog with the Scale descriptives planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "How does the scale score overall?",
  method = "scale_descriptives",
  roles = list()
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for scale descriptives. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> For “Perceived organisation”, *M* = 3.98, *SD* = 0.71, *n* = 41.
> (demonstration data)

| Variable | N | Valid N | Missing | Mean | SD | Median | IQR | Min | Max | Skewness | Kurtosis | SE | 95% CI lower | 95% CI upper |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
| Perceived organisation | 49 | 41 | 8 | 3.97561 | 0.7110839 | 4 | 1 | 1.75 | 5 | -0.7559857 | 0.3549697 | 0.1110526 | 3.751164 | 4.200056 |

## FAQ

### How do I report the Scale descriptives?

In APA 7 style, for example: For “Perceived organisation”, *M* = 3.98,
*SD* = 0.71, *n* = 41.
