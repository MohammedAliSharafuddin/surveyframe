# One-way ANOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ One-way ANOVA

**When do I use the One-way ANOVA?** Use the One-way ANOVA when your
research question and data follow this path on the method chooser:
Difference → Scale → Yes, n ≥ 30 → Independent samples → Independent t
test → 3 or more groups → One-way ANOVA.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to [Two-way
ANOVA](https://surveyframe.org/articles/tests/two-way-anova.md),
[ANCOVA](https://surveyframe.org/articles/tests/ancova.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the One-way ANOVA
planned.](../../docs/methods/anova_one.png)

SurveyStudio’s Plan dialog with the One-way ANOVA planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Do the 3 attendee roles differ in sessions attended?",
  method = "anova_one",
  roles = list(group = "attendee_role", outcome = "sessions_attended")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

128 respondents in total, 64 per group. f = 0.25, power 0.8, alpha 0.05.
The effect is the conventional medium one, a placeholder: enter the
effect you expect from a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks the One-way ANOVA’s assumptions when the responses
arrive and names any that fail in the result. A plan can declare the
alternative before the data,
[Kruskal-Wallis](https://surveyframe.org/articles/tests/kruskal-wallis-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this one-way ANOVA rests on
large-sample assumptions, so check it against the Kruskal-Wallis test.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> *F*(2, 72) = 7.27, *p* = .001, η² = .168, 95% CI
> ``` math
> .03, .31
> ```
> (demonstration data)

| Statistic | df1 | df2 | F        | p           | eta2      |
|-----------|-----|-----|----------|-------------|-----------|
| F         | 2   | 72  | 7.270983 | 0.001329862 | 0.1680337 |

## FAQ

### What if the assumptions of the One-way ANOVA are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Kruskal-Wallis as the alternative before the data, and it
is reported instead, with the planned One-way ANOVA beside it.

### How many respondents does the One-way ANOVA need?

128 respondents in total, 64 per group. f = 0.25, power 0.8, alpha 0.05.
The effect is the conventional medium one, a placeholder: enter the
effect you expect from a pilot or prior studies.

### How do I report the One-way ANOVA?

In APA 7 style, for example: *F*(2, 72) = 7.27, *p* = .001, η² = .168,
95% CI
``` math
.03, .31
```
.
