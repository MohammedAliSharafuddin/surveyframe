# Repeated-measures ANOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Repeated-measures ANOVA

**When do I use the Repeated-measures ANOVA?** Use the Repeated-measures
ANOVA when your research question and data follow this path on the
method chooser: Difference → Scale → Yes, n ≥ 30 → Related samples →
Paired t test → 3 or more conditions → Repeated-measures ANOVA.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Repeated-measures ANOVA
planned.](../../docs/methods/repeated_anova.png)

SurveyStudio’s Plan dialog with the Repeated-measures ANOVA planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Did ratings change across the 3 days?",
  method = "repeated_anova",
  roles = list(measures = list("day1_rating", "day2_rating", "day3_rating"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for repeated-measures ANOVA. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe checks the Repeated-measures ANOVA’s assumptions when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data,
[Friedman](https://surveyframe.org/articles/tests/friedman-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this repeated-measures ANOVA rests
on large-sample assumptions, so check it against the Friedman test.

## How do I read and report it?

From the `repeated` demo, in APA 7 style:

> *F*(2, 98) = 14.51, *p* \< .001, partial η² = .228 (demonstration
> data)

| Statistic | Correction                | df1 | df2 | F        | p            | partial_eta2 |
|-----------|---------------------------|-----|-----|----------|--------------|--------------|
| F         | None (sphericity assumed) | 2   | 98  | 14.50858 | 3.025661e-06 | 0.2284507    |

## FAQ

### What if the assumptions of the Repeated-measures ANOVA are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Friedman as the alternative before the data, and it is
reported instead, with the planned Repeated-measures ANOVA beside it.

### How do I report the Repeated-measures ANOVA?

In APA 7 style, for example: *F*(2, 98) = 14.51, *p* \< .001, partial η²
= .228.
