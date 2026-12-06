# Partial correlation

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Partial correlation

**When do I use the Partial correlation?** Use the Partial correlation
when your research question and data follow this path on the method
chooser: Relationship → Scale → Yes, n ≥ 30 → Pearson correlation →
controlling → Partial correlation.

## Is it the right test?

Check the path on the [chart for relationship between
variables](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Partial correlation
planned.](../../docs/methods/partial_correlation.png)

SurveyStudio’s Plan dialog with the Partial correlation planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ4",
  research_question = "Does the relationship hold once age is held constant?",
  method = "partial_correlation",
  roles = list(x = "sessions_attended", y = "overall_value", controls = "age")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for partial correlation. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> partial *r*(57) = .54, 95% CI
> ``` math
> .33, .70
> ```
> , *p* \< .001 (demonstration data)

| Statistic | n   | r         | p            | ci_low    | ci_high   | Controls         |
|-----------|-----|-----------|--------------|-----------|-----------|------------------|
| Partial r | 60  | 0.5418775 | 9.318831e-06 | 0.3318436 | 0.7007237 | How old are you? |

## FAQ

### How do I report the Partial correlation?

In APA 7 style, for example: partial *r*(57) = .54, 95% CI
``` math
.33, .70
```
, *p* \< .001.
