# Two-way ANOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Two-way ANOVA

**When do I use two-way ANOVA?** Use two-way ANOVA when your research
question and data follow this path on the method chooser: Difference →
Scale → Normal distribution expected? Yes, n ≥ 30 → Independent samples
→ Independent t test → 3 or more groups → One-way ANOVA → 2 factors →
Two-way ANOVA.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
Alternatives on the same branch:
[ANCOVA](https://surveyframe.org/articles/tests/ancova.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with two-way ANOVA
planned.](../../docs/methods/anova_two.png)

SurveyStudio’s Plan dialog with two-way ANOVA planned.

In R, the same plan, after `demo <- sframe_demo("multi_group")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Do role and format both matter?",
  method = "anova_two",
  roles = list(factor1 = "attendee_role", factor2 = "format", outcome = "sessions_attended")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for the two-way
ANOVA. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the p value of this two-way ANOVA rests on
large-sample assumptions, so check it against bootstrap confidence
intervals, after checking the residuals.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> For “Which best describes you?”, *F*(2, 69) = 8.87, *p* \< .001,
> partial η² = .20. For “How did you attend?”, *F*(1, 69) = 0.00, *p* =
> .959, partial η² \< .01. For “Which best describes you?” × “How did
> you attend?”, *F*(2, 69) = 2.49, *p* = .090, partial η² = .07. Sums of
> squares are Type III, with sum-to-zero contrasts, so each effect is
> tested after the others. (demonstration data)

| Source | *df* | *SS* | *MS* | *F* | *p* | Partial η² |
|----|----|----|----|----|----|----|
| Which best describes you? | 2 | 48.01 | 24.00 | 8.874 | \<.001 | .20 |
| How did you attend? | 1 | 0.01 | 0.01 | 0.003 | .959 | .00 |
| Which best describes you? × How did you attend? | 2 | 13.47 | 6.74 | 2.490 | .090 | .07 |
| Residuals | 69 | 186.65 | 2.71 |  |  |  |

## FAQ

### How do I report two-way ANOVA?

In APA 7 style, for example: For “Which best describes you?”, *F*(2, 69)
= 8.87, *p* \< .001, partial η² = .20. For “How did you attend?”, *F*(1,
69) = 0.00, *p* = .959, partial η² \< .01. For “Which best describes
you?” × “How did you attend?”, *F*(2, 69) = 2.49, *p* = .090, partial η²
= .07. Sums of squares are Type III, with sum-to-zero contrasts, so each
effect is tested after the others.
