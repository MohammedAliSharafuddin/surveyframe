# MOORA method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ MOORA method

**When do I use the MOORA method?** Use the MOORA method when your
research question and data follow this path on the method chooser: Rank
the alternatives → Compensatory → Ratio system → MOORA.

## Is it the right method?

Check the path on the [Rank the alternatives
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-rank-alternatives).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the MOORA method
planned.](../../docs/methods/moora.png)

SurveyStudio’s Plan dialog with the MOORA method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ6",
  research_question = "Which venue ranks highest by ratio analysis?",
  method = "moora",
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

The MOORA method needs a panel of expert judges, and the study design
sets its size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> MOORA (ratio system) ranked 5 alternatives on 4 criteria (Brauers &
> Zavadskas, 2006). Harbour Suite ranked first with a ratio-system score
> of .154. (demonstration data)

| Alternative   | Ratio system | Rank | Reference point | Reference-point rank |
|---------------|--------------|------|-----------------|----------------------|
| Harbour Suite | .154         | 1    | .036            | 1                    |
| Old Mill      | .139         | 2    | .050            | 3                    |
| Civic Hall    | .127         | 3    | .061            | 4                    |
| Riverside     | .118         | 4    | .046            | 2                    |
| Parkview      | .114         | 5    | .070            | 5                    |

MOORA’s ranking is the ratio system: each criterion divided by its
vector norm and weighted, benefit criteria summed and cost criteria
subtracted (Brauers & Zavadskas, 2006). The reference point method, on
the same weighted matrix, is reported beside it as a check.

## FAQ

### How do I report the MOORA method?

In APA 7 style, for example: MOORA (ratio system) ranked 5 alternatives
on 4 criteria (Brauers & Zavadskas, 2006). Harbour Suite ranked first
with a ratio-system score of .154.
