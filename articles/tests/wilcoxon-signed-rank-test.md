# Wilcoxon signed-rank

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Wilcoxon signed-rank

**When do I use the Wilcoxon signed-rank?** Use the Wilcoxon signed-rank
when your research question and data follow this path on the method
chooser: Difference → Ordinal → Related samples → Wilcoxon signed-rank.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to
[Friedman](https://surveyframe.org/articles/tests/friedman-test.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Wilcoxon signed-rank
planned.](../../docs/methods/wilcoxon_pair.png)

SurveyStudio’s Plan dialog with the Wilcoxon signed-rank planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Did confidence change, without assuming normality?",
  method = "wilcoxon_pair",
  roles = list(before = "confidence_before", after = "confidence_after")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

36 pairs if the data are normal, up to 40 otherwise (the paired t test’s
34, divided by the rank test’s efficiency, 0.955 or 0.864). dz = 0.5,
power 0.8, alpha 0.05. The effect is the conventional medium one, a
placeholder: enter the effect you expect from a pilot or prior studies.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): The Wilcoxon signed-rank test suits a sample this
size, and its power is low, so read the effect size and its interval
beside the p value.

## How do I read and report it?

From the `paired` demo, in APA 7 style:

> *V* = 156, *z* = −4.31, *p* \< .001, *r* = −.63, 95% CI
> ``` math
> −.78, −.43
> ```
> , pseudomedian = −7.50, 95% CI
> ``` math
> −12.00, −4.00
> ```
> , higher in confidence after (*Mdn* = 64.50) than confidence before
> (*Mdn* = 56.00) (demonstration data)

| Variable | n | Median |
|----|----|----|
| Before the training, how confident were you applying this skill? (0 to 100) | 50 | 56.0 |
| After the training, how confident are you applying this skill? (0 to 100) | 50 | 64.5 |

## FAQ

### How many respondents does the Wilcoxon signed-rank need?

36 pairs if the data are normal, up to 40 otherwise (the paired t test’s
34, divided by the rank test’s efficiency, 0.955 or 0.864). dz = 0.5,
power 0.8, alpha 0.05. The effect is the conventional medium one, a
placeholder: enter the effect you expect from a pilot or prior studies.

### How do I report the Wilcoxon signed-rank?

In APA 7 style, for example: *V* = 156, *z* = −4.31, *p* \< .001, *r* =
−.63, 95% CI
``` math
−.78, −.43
```
, pseudomedian = −7.50, 95% CI
``` math
−12.00, −4.00
```
, higher in confidence after (*Mdn* = 64.50) than confidence before
(*Mdn* = 56.00).
