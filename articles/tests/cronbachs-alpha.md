# Cronbach's alpha

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Cronbach’s alpha

**When do I use the Cronbach’s alpha?** Use the Cronbach’s alpha when
your research question and data follow this path on the method chooser:
Measurement → Internal consistency → Cronbach’s alpha.

## Is it the right test?

Check the path on the [chart for measure a
construct](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [McDonald’s
omega](https://surveyframe.org/articles/tests/mcdonalds-omega.md), [Item
diagnostics](https://surveyframe.org/articles/tests/item-analysis.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Cronbach’s alpha
planned.](../../docs/methods/reliability_alpha.png)

SurveyStudio’s Plan dialog with the Cronbach’s alpha planned.

In R, the same plan:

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

No sample-size calculation is built in for reliability alpha. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> Cronbach’s α = .72, 95% CI
> ``` math
> .56, .84
> ```
> , for Perceived organisation (4 items, *N* = 41). (demonstration data)

| Scale                  | N items | N   | Alpha     | Alpha (std.) |
|------------------------|---------|-----|-----------|--------------|
| Perceived organisation | 4       | 41  | 0.7249523 | 0.7355499    |

## FAQ

### How do I report the Cronbach’s alpha?

In APA 7 style, for example: Cronbach’s α = .72, 95% CI
``` math
.56, .84
```
, for Perceived organisation (4 items, *N* = 41).
