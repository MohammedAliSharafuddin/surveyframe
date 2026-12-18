# McDonald's omega

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ McDonald’s omega

**When do I use McDonald’s omega?** Use McDonald’s omega when your
research question and data follow this path on the method chooser:
Measurement → Internal consistency → McDonald’s omega.

## Is it the right method?

Check the path on the [Measure a construct
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-check-a-scale-or-a-measurement-model).
Alternatives on the same branch: [Cronbach’s
alpha](https://surveyframe.org/articles/tests/cronbachs-alpha.md), [item
analysis](https://surveyframe.org/articles/tests/item-analysis.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with McDonald’s omega
planned.](../../docs/methods/reliability_omega.png)

SurveyStudio’s Plan dialog with McDonald’s omega planned.

In R, the same plan, after `demo <- sframe_demo("likert_scale")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Is the scale internally consistent according to omega?",
  method = "reliability_omega",
  roles = list()
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for McDonald’s
omega. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> McDonald’s ω = .75 for Perceived organisation (4 items, *N* = 41),
> against α = .72. (demonstration data)

| Scale                  | Items | *N* | α   | ω   |
|------------------------|-------|-----|-----|-----|
| Perceived organisation | 4     | 41  | .72 | .75 |

## FAQ

### How do I report McDonald’s omega?

In APA 7 style, for example: McDonald’s ω = .75 for Perceived
organisation (4 items, *N* = 41), against α = .72.
