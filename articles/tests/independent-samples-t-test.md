# Independent t test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Independent t test

**When do I use the Independent t test?** Use the Independent t test
when your research question and data follow this path on the method
chooser: Difference → Scale → Yes, n ≥ 30 → Independent samples →
Independent t test.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to [One-way
ANOVA](https://surveyframe.org/articles/tests/one-way-anova.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Independent t test
planned.](../../docs/methods/t_test_ind.png)

SurveyStudio’s Plan dialog with the Independent t test planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Do in-person and online attendees reach a different number of sessions?",
  method = "t_test_ind",
  roles = list(group = "format", outcome = "sessions_attended")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

128 respondents in total, 64 per group. d = 0.5, power 0.8, alpha 0.05.
The effect is the conventional medium one, a placeholder: enter the
effect you expect from a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks the Independent t test’s assumptions when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, [Mann-Whitney
U](https://surveyframe.org/articles/tests/mann-whitney-u-test.md), which
is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this independent t test rests on
large-sample assumptions, so check it against the Mann-Whitney U test.

## How do I read and report it?

From the `two_group` demo, in APA 7 style:

> *t*(57.89) = 3.36, *p* = .001, *d* = 0.87, 95% CI
> ``` math
> 0.42, 1.36
> ```
> , higher in In person (*M* = 6.80, *SD* = 2.14) than Online (*M* =
> 4.90, *SD* = 2.23) (demonstration data)

| Group     | n   | Mean | SD       |
|-----------|-----|------|----------|
| In person | 30  | 6.8  | 2.139932 |
| Online    | 30  | 4.9  | 2.233754 |

## FAQ

### What if the assumptions of the Independent t test are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Mann-Whitney U as the alternative before the data, and it
is reported instead, with the planned Independent t test beside it.

### How many respondents does the Independent t test need?

128 respondents in total, 64 per group. d = 0.5, power 0.8, alpha 0.05.
The effect is the conventional medium one, a placeholder: enter the
effect you expect from a pilot or prior studies.

### How do I report the Independent t test?

In APA 7 style, for example: *t*(57.89) = 3.36, *p* = .001, *d* = 0.87,
95% CI
``` math
0.42, 1.36
```
, higher in In person (*M* = 6.80, *SD* = 2.14) than Online (*M* = 4.90,
*SD* = 2.23).
