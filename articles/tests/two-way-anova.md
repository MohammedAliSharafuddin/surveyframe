# Two-way ANOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Two-way ANOVA

**When do I use the Two-way ANOVA?** Use the Two-way ANOVA when your
research question and data follow this path on the method chooser:
Difference → Scale → Yes, n ≥ 30 → Independent samples → Independent t
test → 3 or more groups → One-way ANOVA → 2 factors → Two-way ANOVA.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch:
[ANCOVA](https://surveyframe.org/articles/tests/ancova.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Two-way ANOVA
planned.](../../docs/methods/anova_two.png)

SurveyStudio’s Plan dialog with the Two-way ANOVA planned.

In R, the same plan:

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

No sample-size calculation is built in for two-way ANOVA. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): the p value of this two-way ANOVA rests on
large-sample assumptions, so check it against bootstrap confidence
intervals, after checking the residuals.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> “Which best describes you?”, *F*(2, 69) = 8.87, *p* \< .001, partial
> η² = .20; “How did you attend?”, *F*(1, 69) = 0.00, *p* = .959,
> partial η² = .000; “Which best describes you?” × “How did you
> attend?”, *F*(2, 69) = 2.49, *p* = .090, partial η² = .07. Sums of
> squares are Type III, with sum-to-zero contrasts, so each effect is
> tested after the others. (demonstration data)

| effect | df | sum_sq | mean_sq | F | p | partial_eta_sq |
|----|----|----|----|----|----|----|
| Which best describes you? | 2 | 4.800947e+01 | 24.004736444 | 8.87400054 | 0.0003718277 | 2.045926e-01 |
| How did you attend? | 1 | 7.148347e-03 | 0.007148347 | 0.00264258 | 0.9591505104 | 3.829679e-05 |
| Which best describes you? × How did you attend? | 2 | 1.347339e+01 | 6.736695207 | 2.49040172 | 0.0902997672 | 6.732562e-02 |
| Residuals | 69 | 1.866494e+02 | 2.705063668 | NA | NA | NA |

## FAQ

### How do I report the Two-way ANOVA?

In APA 7 style, for example: “Which best describes you?”, *F*(2, 69) =
8.87, *p* \< .001, partial η² = .20; “How did you attend?”, *F*(1, 69) =
0.00, *p* = .959, partial η² = .000; “Which best describes you?” × “How
did you attend?”, *F*(2, 69) = 2.49, *p* = .090, partial η² = .07. Sums
of squares are Type III, with sum-to-zero contrasts, so each effect is
tested after the others.
