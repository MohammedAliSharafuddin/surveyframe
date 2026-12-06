# McDonald's omega

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ McDonald’s omega

**When do I use the McDonald’s omega?** Use the McDonald’s omega when
your research question and data follow this path on the method chooser:
Measurement → Internal consistency → McDonald’s omega.

## Is it the right test?

Check the path on the [chart for measure a
construct](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Cronbach’s
alpha](https://surveyframe.org/articles/tests/cronbachs-alpha.md), [Item
diagnostics](https://surveyframe.org/articles/tests/item-analysis.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the McDonald’s omega
planned.](../../docs/methods/reliability_omega.png)

SurveyStudio’s Plan dialog with the McDonald’s omega planned.

In R, the same plan:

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

No sample-size calculation is built in for reliability omega. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> McDonald’s ω = .75 for Perceived organisation (4 items, *N* = 41),
> against α = .72. (demonstration data)

| Scale                  | N items | N   | Alpha     | Omega     |
|------------------------|---------|-----|-----------|-----------|
| Perceived organisation | 4       | 41  | 0.7249523 | 0.7473858 |

## FAQ

### How do I report the McDonald’s omega?

In APA 7 style, for example: McDonald’s ω = .75 for Perceived
organisation (4 items, *N* = 41), against α = .72.
