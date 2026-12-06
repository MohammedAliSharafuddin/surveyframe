# TOPSIS

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ TOPSIS

**When do I use the TOPSIS?** Use the TOPSIS when your research question
and data follow this path on the method chooser: Rank the alternatives →
Compensatory → Distance to reference → ideal → TOPSIS.

## Is it the right test?

Check the path on the [chart for rank the
alternatives](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch:
[VIKOR](https://surveyframe.org/articles/tests/vikor.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the TOPSIS
planned.](../../docs/methods/topsis.png)

SurveyStudio’s Plan dialog with the TOPSIS planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ4",
  research_question = "Which venue ranks best overall?",
  method = "topsis",
  roles = list(weights_item = "crit_pairs")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for topsis. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> TOPSIS ranked 5 alternatives on 4 criteria. Harbour Suite ranked first
> with a closeness coefficient of .640. (demonstration data)

| Alternative   | D+         | D−         | Closeness coefficient | Rank |
|---------------|------------|------------|-----------------------|------|
| Harbour Suite | 0.04594835 | 0.08151066 | 0.6395049             | 1    |
| Old Mill      | 0.06284591 | 0.07920245 | 0.5575738             | 2    |
| Civic Hall    | 0.07874774 | 0.08622083 | 0.5226500             | 3    |
| Riverside     | 0.06334859 | 0.06269751 | 0.4974173             | 4    |
| Parkview      | 0.08096378 | 0.06866961 | 0.4589190             | 5    |

TOPSIS normalises each criterion by its vector (Euclidean) norm, weights
it, and ranks the alternatives by their relative closeness to the ideal
point (Hwang & Yoon, 1981).

## FAQ

### How do I report the TOPSIS?

In APA 7 style, for example: TOPSIS ranked 5 alternatives on 4 criteria.
Harbour Suite ranked first with a closeness coefficient of .640.
