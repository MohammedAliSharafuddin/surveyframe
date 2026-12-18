# SMART method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ SMART method

**When do I use the SMART method?** Use the SMART method when your
research question and data follow this path on the method chooser: Rank
the alternatives → Compensatory → Weighted scoring → Additive → SMART.

## Is it the right method?

Check the path on the [Rank the alternatives
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-rank-alternatives).
Alternatives on the same branch: [WASPAS
method](https://surveyframe.org/articles/tests/waspas.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the SMART method
planned.](../../docs/methods/smart.png)

SurveyStudio’s Plan dialog with the SMART method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ7",
  research_question = "Which venue ranks highest by simple multi-attribute rating?",
  method = "smart",
  roles = list(weights_item = "crit_points"),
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

The SMART method needs a panel of expert judges, and the study design
sets its size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> SMART (Edwards, 1977) ranked 5 alternatives on 4 criteria. Harbour
> Suite ranked first with a weighted utility value of .618.
> (demonstration data)

| Alternative   | Weighted utility | Rank |
|---------------|------------------|------|
| Harbour Suite | .618             | 1    |
| Civic Hall    | .562             | 2    |
| Parkview      | .479             | 3    |
| Old Mill      | .460             | 4    |
| Riverside     | .433             | 5    |

SMART scores each criterion with a linear min-max value function, 0 for
the worst and 1 for the best alternative (a criterion on which all
alternatives are equal scores 1), and sums the weighted values (Edwards,
1977).

## FAQ

### How do I report the SMART method?

In APA 7 style, for example: SMART (Edwards, 1977) ranked 5 alternatives
on 4 criteria. Harbour Suite ranked first with a weighted utility value
of .618.
