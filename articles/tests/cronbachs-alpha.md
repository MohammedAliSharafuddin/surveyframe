# Cronbach's alpha

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Cronbach’s alpha

**When do I use Cronbach’s alpha?** Use Cronbach’s alpha when your
research question and data follow this path on the method chooser:
Measurement → Internal consistency → Cronbach’s alpha.

## Is it the right method?

Check the path on the [Measure a construct
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-check-a-scale-or-a-measurement-model).
Alternatives on the same branch: [McDonald’s
omega](https://surveyframe.org/articles/tests/mcdonalds-omega.md), [item
analysis](https://surveyframe.org/articles/tests/item-analysis.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with Cronbach’s alpha
planned.](../../docs/methods/reliability_alpha.png)

SurveyStudio’s Plan dialog with Cronbach’s alpha planned.

In R, the same plan, after `demo <- sframe_demo("likert_scale")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Is the scale internally consistent?",
  method = "reliability_alpha",
  roles = list()
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for Cronbach’s
alpha. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> Cronbach’s α = .72, 95% CI
> ``` math
> .56, .84
> ```
> , for Perceived organisation (4 items, *N* = 41). (demonstration data)

| Scale                  | Items | *N* | α   | Standardised α |
|------------------------|-------|-----|-----|----------------|
| Perceived organisation | 4     | 41  | .72 | .74            |

## FAQ

### How do I report Cronbach’s alpha?

In APA 7 style, for example: Cronbach’s α = .72, 95% CI
``` math
.56, .84
```
, for Perceived organisation (4 items, *N* = 41).
