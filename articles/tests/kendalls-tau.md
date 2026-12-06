# Kendall's tau

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Kendall’s tau

**When do I use the Kendall’s tau?** Use the Kendall’s tau when your
research question and data follow this path on the method chooser:
Relationship → Ordinal → Spearman correlation → small n, ties →
Kendall’s tau.

## Is it the right test?

Check the path on the [chart for relationship between
variables](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Kendall’s tau
planned.](../../docs/methods/correlation_kendall.png)

SurveyStudio’s Plan dialog with the Kendall’s tau planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Do use and perceived value go together, by Kendall's tau?",
  method = "correlation_kendall",
  roles = list(x = "sessions_attended", y = "overall_value")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

85 respondents. r = 0.3, power 0.8, alpha 0.05. The effect is the
conventional medium one, a placeholder: enter the effect you expect from
a pilot or prior studies.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): Kendall’s tau suits a sample this size, and its
power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> τ = .39, 95% CI
> ``` math
> .25, .52
> ```
> , *p* \< .001, *N* = 60 (demonstration data)

| Statistic   | n   | tau       | p            | ci_low    | ci_high   | Effect size |
|-------------|-----|-----------|--------------|-----------|-----------|-------------|
| Kendall tau | 60  | 0.3936908 | 2.472359e-05 | 0.2495887 | 0.5229313 | medium      |

## FAQ

### How many respondents does the Kendall’s tau need?

85 respondents. r = 0.3, power 0.8, alpha 0.05. The effect is the
conventional medium one, a placeholder: enter the effect you expect from
a pilot or prior studies.

### How do I report the Kendall’s tau?

In APA 7 style, for example: τ = .39, 95% CI
``` math
.25, .52
```
, *p* \< .001, *N* = 60.
