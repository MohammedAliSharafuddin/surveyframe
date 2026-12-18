# Paired t test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Paired t test

**When do I use the paired t test?** Use the paired t test when your
research question and data follow this path on the method chooser:
Difference → Scale → Normal distribution expected? Yes, n ≥ 30 → Related
samples → Paired t test.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
It extends to [repeated-measures
ANOVA](https://surveyframe.org/articles/tests/repeated-measures-anova.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the paired t test
planned.](../../docs/methods/t_test_pair.png)

SurveyStudio’s Plan dialog with the paired t test planned.

In R, the same plan, after `demo <- sframe_demo("paired")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Did confidence change from before to after the training?",
  method = "t_test_pair",
  roles = list(before = "confidence_before", after = "confidence_after")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

34 pairs, for *d*_(z) = 0.50, power = .80 and α = .05. The effect is the
conventional medium one, a placeholder: enter the effect you expect from
a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks the assumptions of the paired t test when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, the [Wilcoxon signed-rank
test](https://surveyframe.org/articles/tests/wilcoxon-signed-rank-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this paired t test rests on
large-sample assumptions, so check it against the Wilcoxon signed-rank
test.

## How do I read and report it?

From the `paired` demo, in APA 7 style:

> *t*(49) = −5.11 (confidence before minus confidence after), *p* \<
> .001, *d*_(z) = −0.72, 95% CI
> ``` math
> −0.99, −0.49
> ```
> , with confidence after (*M* = 65.08, *SD* = 18.17) higher than
> confidence before (*M* = 56.42, *SD* = 13.64) (demonstration data)

| Variable | *n* | *M* | *SD* |
|----|----|----|----|
| Before the training, how confident were you applying this skill? (0 to 100) | 50 | 56.42 | 13.64 |
| After the training, how confident are you applying this skill? (0 to 100) | 50 | 65.08 | 18.17 |

## FAQ

### What if the assumptions of the paired t test are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare the Wilcoxon signed-rank test as the alternative before
the data, and it is reported instead, with the planned paired t test
beside it.

### How many respondents does the paired t test need?

34 pairs, for *d*_(z) = 0.50, power = .80 and α = .05. The effect is the
conventional medium one, a placeholder: enter the effect you expect from
a pilot or prior studies.

### How do I report the paired t test?

In APA 7 style, for example: *t*(49) = −5.11 (confidence before minus
confidence after), *p* \< .001, *d*_(z) = −0.72, 95% CI
``` math
−0.99, −0.49
```
, with confidence after (*M* = 65.08, *SD* = 18.17) higher than
confidence before (*M* = 56.42, *SD* = 13.64).
