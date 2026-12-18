# McNemar's test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ McNemar’s test

**When do I use McNemar’s test?** Use McNemar’s test when your research
question and data follow this path on the method chooser: Difference →
Nominal → Related samples → McNemar.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
It extends to [Cochran’s Q
test](https://surveyframe.org/articles/tests/cochrans-q-test.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with McNemar’s test
planned.](../../docs/methods/mcnemar.png)

SurveyStudio’s Plan dialog with McNemar’s test planned.

In R, the same plan, after `demo <- sframe_demo("paired")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for McNemar’s test.
Use G\*Power or the pwr package, and enter the planned size in Survey
settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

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
> . The odds ratio has no finite value, since no respondent changed from
> Yes to No. (demonstration data)

| Before the training, would you have recommended it to a colleague? | No  | Yes |
|--------------------------------------------------------------------|-----|-----|
| No                                                                 | 14  | 13  |
| Yes                                                                | 0   | 23  |

## FAQ

### How do I report McNemar’s test?

In APA 7 style, for example: McNemar’s χ²(1) = 13.00, *p* \< .001
(exact), OR = ∞, 95% CI
``` math
3.05, ∞
```
. The odds ratio has no finite value, since no respondent changed from
Yes to No.
