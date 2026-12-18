# TOPSIS method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ TOPSIS method

**When do I use the TOPSIS method?** Use the TOPSIS method when your
research question and data follow this path on the method chooser: Rank
the alternatives → Compensatory → Distance to reference → Ideal point →
TOPSIS.

## Is it the right method?

Check the path on the [Rank the alternatives
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-rank-alternatives).
Alternatives on the same branch: [VIKOR
method](https://surveyframe.org/articles/tests/vikor.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the TOPSIS method
planned.](../../docs/methods/topsis.png)

SurveyStudio’s Plan dialog with the TOPSIS method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ4",
  research_question = "Which venue ranks best overall?",
  method = "topsis",
  roles = list(weights_item = "crit_pairs"),
  options = list(
    matrix = list(list(4.1, 3, 210, 36), list(3.6, 4.5, 180, 48), list(4.8, 2.5, 260, 24), list(3.9, 4, 150, 72), list(4.4, 3.8, 230, 30)),
    alternatives = list("Riverside", "Old Mill", "Civic Hall", "Parkview", "Harbour Suite"),
    criteria = list("cost", "capacity", "transport", "catering"),
    criteria_types = list("benefit", "benefit", "cost", "cost")
  )
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

The TOPSIS method needs a panel of expert judges, and the study design
sets its size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> TOPSIS (Hwang & Yoon, 1981) ranked 5 alternatives on 4 criteria.
> Harbour Suite ranked first with a closeness coefficient of .640.
> (demonstration data)

| Alternative   | *D*⁺ | *D*⁻ | Closeness coefficient | Rank |
|---------------|------|------|-----------------------|------|
| Harbour Suite | .046 | .082 | .640                  | 1    |
| Old Mill      | .063 | .079 | .558                  | 2    |
| Civic Hall    | .079 | .086 | .523                  | 3    |
| Riverside     | .063 | .063 | .497                  | 4    |
| Parkview      | .081 | .069 | .459                  | 5    |

TOPSIS normalises each criterion by its vector (Euclidean) norm, weights
it, and ranks the alternatives by their relative closeness to the ideal
point (Hwang & Yoon, 1981).

## FAQ

### How do I report the TOPSIS method?

In APA 7 style, for example: TOPSIS (Hwang & Yoon, 1981) ranked 5
alternatives on 4 criteria. Harbour Suite ranked first with a closeness
coefficient of .640.
