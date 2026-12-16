# ANCOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ ANCOVA

**When do I use the ANCOVA?** Use the ANCOVA when your research question
and data follow this path on the method chooser: Difference → Scale →
Yes, n ≥ 30 → Independent samples → Independent t test → 3 or more
groups → One-way ANOVA → covariate → ANCOVA.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Two-way
ANOVA](https://surveyframe.org/articles/tests/two-way-anova.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the ANCOVA
planned.](../../docs/methods/ancova.png)

SurveyStudio’s Plan dialog with the ANCOVA planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ4",
  research_question = "Does the role difference survive adjusting for age?",
  method = "ancova",
  roles = list(group = "attendee_role", covariates = "age", outcome = "sessions_attended")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for ANCOVA. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): the p value of this ANCOVA rests on large-sample
assumptions, so check it against bootstrap confidence intervals, after
checking the residuals.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> Adjusted for “How old are you?”, the group effect was *F*(2, 71) =
> 8.21, *p* \< .001, partial η² = .19. (demonstration data)

| effect | df | sum_sq | mean_sq | F | p | partial_eta_sq |
|----|----|----|----|----|----|----|
| Which best describes you? | 2 | 43.43057 | 21.715286 | 8.209882 | 0.0006201966 | 0.18782669 |
| How old are you? | 1 | 12.36373 | 12.363727 | 4.674345 | 0.0339878509 | 0.06176922 |
| Residuals | 71 | 187.79627 | 2.645018 | NA | NA | NA |

## FAQ

### How do I report the ANCOVA?

In APA 7 style, for example: Adjusted for “How old are you?”, the group
effect was *F*(2, 71) = 8.21, *p* \< .001, partial η² = .19.
