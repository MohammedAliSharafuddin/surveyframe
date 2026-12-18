# ANCOVA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ ANCOVA

**When do I use ANCOVA?** Use ANCOVA when your research question and
data follow this path on the method chooser: Difference → Scale → Normal
distribution expected? Yes, n ≥ 30 → Independent samples → Independent t
test → 3 or more groups → One-way ANOVA → Covariate → ANCOVA.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
Alternatives on the same branch: [two-way
ANOVA](https://surveyframe.org/articles/tests/two-way-anova.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with ANCOVA
planned.](../../docs/methods/ancova.png)

SurveyStudio’s Plan dialog with ANCOVA planned.

In R, the same plan, after `demo <- sframe_demo("multi_group")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the ANCOVA. Use
G\*Power or the pwr package, and enter the planned size in Survey
settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the p value of this ANCOVA rests on large-sample
assumptions, so check it against bootstrap confidence intervals, after
checking the residuals.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> Adjusted for “How old are you?”, the group effect was *F*(2, 71) =
> 8.21, *p* \< .001, partial η² = .19. (demonstration data)

| Source                    | *df* | *SS*   | *MS*  | *F*  | *p*    | Partial η² |
|---------------------------|------|--------|-------|------|--------|------------|
| Which best describes you? | 2    | 43.43  | 21.72 | 8.21 | \<.001 | .19        |
| How old are you?          | 1    | 12.36  | 12.36 | 4.67 | .034   | .06        |
| Residuals                 | 71   | 187.80 | 2.65  |      |        |            |

## FAQ

### How do I report ANCOVA?

In APA 7 style, for example: Adjusted for “How old are you?”, the group
effect was *F*(2, 71) = 8.21, *p* \< .001, partial η² = .19.
