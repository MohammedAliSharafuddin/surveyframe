# Wilcoxon signed-rank test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Wilcoxon signed-rank test

**When do I use the Wilcoxon signed-rank test?** Use the Wilcoxon
signed-rank test when your research question and data follow this path
on the method chooser: Difference → Ordinal → Related samples → Wilcoxon
signed-rank.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
It extends to [Friedman
test](https://surveyframe.org/articles/tests/friedman-test.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Wilcoxon signed-rank test
planned.](../../docs/methods/wilcoxon_pair.png)

SurveyStudio’s Plan dialog with the Wilcoxon signed-rank test planned.

In R, the same plan, after `demo <- sframe_demo("paired")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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
34, divided by the rank test’s efficiency, 0.955 or 0.864), for *d*_(z)
= 0.50, power = .80 and α = .05. The effect is the conventional medium
one, a placeholder: enter the effect you expect from a pilot or prior
studies.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the Wilcoxon signed-rank test suits a sample this
size, and its power is low, so read the effect size and its interval
beside the p value.

## How do I read and report it?

From the `paired` demo, in APA 7 style:

> *T* = 156, *z* = −4.31 (confidence before minus confidence after), *p*
> \< .001, *r* = −.63, 95% CI
> ``` math
> −.78, −.43
> ```
> , pseudomedian = −7.50, 95% CI
> ``` math
> −12.00, −4.00
> ```
> , with confidence after (*Mdn* = 64.50) higher than confidence before
> (*Mdn* = 56.00) (demonstration data)

| Variable | *n* | *Mdn* |
|----|----|----|
| Before the training, how confident were you applying this skill? (0 to 100) | 50 | 56.00 |
| After the training, how confident are you applying this skill? (0 to 100) | 50 | 64.50 |

## FAQ

### How many respondents does the Wilcoxon signed-rank test need?

36 pairs if the data are normal, up to 40 otherwise (the paired t test’s
34, divided by the rank test’s efficiency, 0.955 or 0.864), for *d*_(z)
= 0.50, power = .80 and α = .05. The effect is the conventional medium
one, a placeholder: enter the effect you expect from a pilot or prior
studies.

### How do I report the Wilcoxon signed-rank test?

In APA 7 style, for example: *T* = 156, *z* = −4.31 (confidence before
minus confidence after), *p* \< .001, *r* = −.63, 95% CI
``` math
−.78, −.43
```
, pseudomedian = −7.50, 95% CI
``` math
−12.00, −4.00
```
, with confidence after (*Mdn* = 64.50) higher than confidence before
(*Mdn* = 56.00).
