# McNemar

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ McNemar

**When do I use the McNemar?** Use the McNemar when your research
question and data follow this path on the method chooser: Difference →
Nominal → Related samples → McNemar.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to [Cochran’s
Q](https://surveyframe.org/articles/tests/cochrans-q-test.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the McNemar
planned.](../../docs/methods/mcnemar.png)

SurveyStudio’s Plan dialog with the McNemar planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Did willingness to recommend change?",
  method = "mcnemar",
  roles = list(before = "recommend_before", after = "recommend_after")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for McNemar’s test. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): McNemar’s test suits a sample this size, and its
power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `paired` demo, in APA 7 style:

> McNemar’s χ²(1) = 13.00, *p* \< .001 (exact), OR = ∞, 95% CI
> ``` math
> 3.05, ∞
> ```
> (demonstration data)

| No  | Yes |
|-----|-----|
| 14  | 13  |
| 0   | 23  |

## FAQ

### How do I report the McNemar?

In APA 7 style, for example: McNemar’s χ²(1) = 13.00, *p* \< .001
(exact), OR = ∞, 95% CI
``` math
3.05, ∞
```
.
