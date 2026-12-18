# VIKOR method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ VIKOR method

**When do I use the VIKOR method?** Use the VIKOR method when your
research question and data follow this path on the method chooser: Rank
the alternatives → Compensatory → Distance to reference → Compromise →
VIKOR.

## Is it the right method?

Check the path on the [Rank the alternatives
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-rank-alternatives).
Alternatives on the same branch: [TOPSIS
method](https://surveyframe.org/articles/tests/topsis.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the VIKOR method
planned.](../../docs/methods/vikor.png)

SurveyStudio’s Plan dialog with the VIKOR method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ5",
  research_question = "Which venue ranks highest by compromise ranking?",
  method = "vikor",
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

The VIKOR method needs a panel of expert judges, and the study design
sets its size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> VIKOR (Opricovic & Tzeng, 2004) ranked 5 alternatives on 4 criteria
> (*v* = 0.50). Harbour Suite ranked first with the lowest *Q* of .000.
> Both acceptance conditions held, so it is the compromise solution.
> (demonstration data)

| Alternative   | *S*  | *R*  | *Q*  | Rank |
|---------------|------|------|------|------|
| Harbour Suite | .390 | .153 | .000 | 1    |
| Civic Hall    | .459 | .249 | .396 | 2    |
| Parkview      | .505 | .295 | .618 | 3    |
| Riverside     | .568 | .229 | .659 | 4    |
| Old Mill      | .524 | .393 | .878 | 5    |

VIKOR ranks by Q, which blends group utility S and individual regret R
with *v* = 0.50 by default, and checks Opricovic and Tzeng’s (2004) 2
acceptance conditions: acceptable advantage and acceptable stability. A
lower Q ranks higher.

## FAQ

### How do I report the VIKOR method?

In APA 7 style, for example: VIKOR (Opricovic & Tzeng, 2004) ranked 5
alternatives on 4 criteria (*v* = 0.50). Harbour Suite ranked first with
the lowest *Q* of .000. Both acceptance conditions held, so it is the
compromise solution.
