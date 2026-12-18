# Repeated-measures ANOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Repeated-measures ANOVA

**When do I use repeated-measures ANOVA?** Use repeated-measures ANOVA
when your research question and data follow this path on the method
chooser: Difference → Scale → Normal distribution expected? Yes, n ≥ 30
→ Related samples → Paired t test → 3 or more conditions →
Repeated-measures ANOVA.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with repeated-measures ANOVA
planned.](../../docs/methods/repeated_anova.png)

SurveyStudio’s Plan dialog with repeated-measures ANOVA planned.

In R, the same plan, after `demo <- sframe_demo("repeated")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the
repeated-measures ANOVA. Use G\*Power or the pwr package, and enter the
planned size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks the assumptions of repeated-measures ANOVA when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, the [Friedman
test](https://surveyframe.org/articles/tests/friedman-test.md), which is
then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this repeated-measures ANOVA rests
on large-sample assumptions, so check it against the Friedman test.

## How do I read and report it?

From the `repeated` demo, in APA 7 style:

> *F*(2, 98) = 14.51, *p* \< .001, partial η² = .23 (demonstration data)

| Statistic | Correction                | *df*₁ | *df*₂ | *F*   | *p*    | Partial η² |
|-----------|---------------------------|-------|-------|-------|--------|------------|
| F         | None (sphericity assumed) | 2     | 98    | 14.51 | \<.001 | .23        |

## FAQ

### What if the assumptions of repeated-measures ANOVA are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare the Friedman test as the alternative before the data, and
it is reported instead, with the planned repeated-measures ANOVA beside
it.

### How do I report repeated-measures ANOVA?

In APA 7 style, for example: *F*(2, 98) = 14.51, *p* \< .001, partial η²
= .23.
