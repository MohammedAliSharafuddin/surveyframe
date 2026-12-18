# WASPAS method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ WASPAS method

**When do I use the WASPAS method?** Use the WASPAS method when your
research question and data follow this path on the method chooser: Rank
the alternatives → Compensatory → Weighted scoring → Sum and product →
WASPAS.

## Is it the right method?

Check the path on the [Rank the alternatives
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-rank-alternatives).
Alternatives on the same branch: [SMART
method](https://surveyframe.org/articles/tests/smart-method.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the WASPAS method
planned.](../../docs/methods/waspas.png)

SurveyStudio’s Plan dialog with the WASPAS method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ8",
  research_question = "Which venue ranks highest by weighted aggregated sum product?",
  method = "waspas",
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

The WASPAS method needs a panel of expert judges, and the study design
sets its size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> WASPAS (Zavadskas et al., 2012) ranked 5 alternatives on 4 criteria (λ
> = 0.50, blending the weighted sum and weighted product models).
> Harbour Suite ranked first with a joint criterion *Q* of .823.
> (demonstration data)

| Alternative   | WSM  | WPM  | *Q*  | Rank |
|---------------|------|------|------|------|
| Harbour Suite | .826 | .819 | .823 | 1    |
| Civic Hall    | .800 | .769 | .785 | 2    |
| Old Mill      | .793 | .776 | .784 | 3    |
| Parkview      | .800 | .761 | .781 | 4    |
| Riverside     | .750 | .746 | .748 | 5    |

WASPAS normalises a benefit criterion as x / max and a cost criterion as
min / x, then blends the weighted sum and the weighted product with λ =
0.50 by default (Zavadskas et al., 2012).

## FAQ

### How do I report the WASPAS method?

In APA 7 style, for example: WASPAS (Zavadskas et al., 2012) ranked 5
alternatives on 4 criteria (λ = 0.50, blending the weighted sum and
weighted product models). Harbour Suite ranked first with a joint
criterion *Q* of .823.
