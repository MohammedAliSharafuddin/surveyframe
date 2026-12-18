# Independent t test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Independent t test

**When do I use the independent t test?** Use the independent t test
when your research question and data follow this path on the method
chooser: Difference → Scale → Normal distribution expected? Yes, n ≥ 30
→ Independent samples → Independent t test.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
It extends to [one-way
ANOVA](https://surveyframe.org/articles/tests/one-way-anova.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the independent t test
planned.](../../docs/methods/t_test_ind.png)

SurveyStudio’s Plan dialog with the independent t test planned.

In R, the same plan, after `demo <- sframe_demo("two_group")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

128 respondents in total, 64 per group, for *d* = 0.50, power = .80 and
α = .05. The effect is the conventional medium one, a placeholder: enter
the effect you expect from a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks the assumptions of the independent t test when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, the [Mann-Whitney U
test](https://surveyframe.org/articles/tests/mann-whitney-u-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this independent t test rests on
large-sample assumptions, so check it against the Mann-Whitney U test.

## How do I read and report it?

From the `two_group` demo, in APA 7 style:

> *t*(57.89) = 3.36, *p* = .001, *d* = 0.87, 95% CI
> ``` math
> 0.42, 1.36
> ```
> , higher in the In person group (*M* = 6.80, *SD* = 2.14) than the
> Online group (*M* = 4.90, *SD* = 2.23) (demonstration data)

| Group     | *n* | *M*  | *SD* |
|-----------|-----|------|------|
| In person | 30  | 6.80 | 2.14 |
| Online    | 30  | 4.90 | 2.23 |

## FAQ

### What if the assumptions of the independent t test are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare the Mann-Whitney U test as the alternative before the
data, and it is reported instead, with the planned independent t test
beside it.

### How many respondents does the independent t test need?

128 respondents in total, 64 per group, for *d* = 0.50, power = .80 and
α = .05. The effect is the conventional medium one, a placeholder: enter
the effect you expect from a pilot or prior studies.

### How do I report the independent t test?

In APA 7 style, for example: *t*(57.89) = 3.36, *p* = .001, *d* = 0.87,
95% CI
``` math
0.42, 1.36
```
, higher in the In person group (*M* = 6.80, *SD* = 2.14) than the
Online group (*M* = 4.90, *SD* = 2.23).
