# DEMATEL method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ DEMATEL method

**When do I use the DEMATEL method?** Use the DEMATEL method when your
research question and data follow this path on the method chooser:
Weight the criteria → Causal relations among criteria → DEMATEL.

## Is it the right method?

Check the path on the [Weight the criteria
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-weight-decision-criteria).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the DEMATEL method
planned.](../../docs/methods/dematel.png)

SurveyStudio’s Plan dialog with the DEMATEL method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Which criteria drive the others?",
  method = "dematel",
  roles = list(pairwise = "crit_influence")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

The DEMATEL method needs a panel of expert judges, and the study design
sets its size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> DEMATEL (Gabus & Fontela, 1972) classified 4 criteria by total
> relation. Of these, cost had the strongest net causal role (D − R =
> 0.893), and 2 of 4 criteria were net causes overall. Of the 12
> relations between criteria, 5 were at or above the threshold of 0.373,
> the mean of the total-relation matrix. (demonstration data)

| Criterion | *D*   | *R*   | *D* + *R* | *D* − *R* | Role   |
|-----------|-------|-------|-----------|-----------|--------|
| cost      | 2.232 | 1.339 | 3.570     | 0.893     | cause  |
| catering  | 1.260 | 1.777 | 3.037     | −0.516    | effect |
| transport | 1.152 | 1.536 | 2.688     | −0.384    | effect |
| capacity  | 1.316 | 1.309 | 2.625     | 0.007     | cause  |

## FAQ

### How do I report the DEMATEL method?

In APA 7 style, for example: DEMATEL (Gabus & Fontela, 1972) classified
4 criteria by total relation. Of these, cost had the strongest net
causal role (D − R = 0.893), and 2 of 4 criteria were net causes
overall. Of the 12 relations between criteria, 5 were at or above the
threshold of 0.373, the mean of the total-relation matrix.
