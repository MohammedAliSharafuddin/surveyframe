# One-way ANOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ One-way ANOVA

**When do I use one-way ANOVA?** Use one-way ANOVA when your research
question and data follow this path on the method chooser: Difference →
Scale → Normal distribution expected? Yes, n ≥ 30 → Independent samples
→ Independent t test → 3 or more groups → One-way ANOVA.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
It extends to [two-way
ANOVA](https://surveyframe.org/articles/tests/two-way-anova.md),
[ANCOVA](https://surveyframe.org/articles/tests/ancova.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with one-way ANOVA
planned.](../../docs/methods/anova_one.png)

SurveyStudio’s Plan dialog with one-way ANOVA planned.

In R, the same plan, after `demo <- sframe_demo("multi_group")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

128 respondents in total, 64 per group, for *f* = 0.25, power = .80 and
α = .05. The effect is the conventional medium one, a placeholder: enter
the effect you expect from a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks the assumptions of one-way ANOVA when the responses
arrive and names any that fail in the result. A plan can declare the
alternative before the data, the [Kruskal-Wallis
test](https://surveyframe.org/articles/tests/kruskal-wallis-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this one-way ANOVA rests on
large-sample assumptions, so check it against the Kruskal-Wallis test.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> *F*(2, 72) = 7.27, *p* = .001, η² = .17, 95% CI
> ``` math
> .03, .31
> ```
> (demonstration data)

| Statistic | *df*₁ | *df*₂ | *F*  | *p*  | η²  |
|-----------|-------|-------|------|------|-----|
| F         | 2     | 72    | 7.27 | .001 | .17 |

## FAQ

### What if the assumptions of one-way ANOVA are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare the Kruskal-Wallis test as the alternative before the
data, and it is reported instead, with the planned one-way ANOVA beside
it.

### How many respondents does one-way ANOVA need?

128 respondents in total, 64 per group, for *f* = 0.25, power = .80 and
α = .05. The effect is the conventional medium one, a placeholder: enter
the effect you expect from a pilot or prior studies.

### How do I report one-way ANOVA?

In APA 7 style, for example: *F*(2, 72) = 7.27, *p* = .001, η² = .17,
95% CI
``` math
.03, .31
```
.
