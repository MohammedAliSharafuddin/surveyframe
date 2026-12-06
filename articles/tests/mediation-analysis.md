# Mediation

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Mediation

**When do I use the Mediation?** Use the Mediation when your research
question and data follow this path on the method chooser: Prediction →
Third variable → Mediator → Mediation.

## Is it the right test?

Check the path on the [chart for predict an
outcome](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Mediation
planned.](../../docs/methods/mediation.png)

SurveyStudio’s Plan dialog with the Mediation planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Does satisfaction carry content quality through to intention?",
  method = "mediation",
  roles = list(predictor = "content_quality", mediator = "satisfaction", outcome = "intention")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for mediation model. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `sem_pls` demo, in APA 7 style:

> Indirect effect = 0.253, 95% bootstrap CI
> ``` math
> 0.074, 0.444
> ```
> , from 5000 of 5000 resamples. (demonstration data)

| Effect | B | 95% CI LL | 95% CI UL |
|----|----|----|----|
| a (Content quality → Satisfaction) | 0.59448584 | NA | NA |
| b (Satisfaction → Intention to return) | 0.42525803 | NA | NA |
| Direct (c’, Content quality → Intention to return) | 0.08953511 | NA | NA |
| Indirect (a×b, Content quality → Satisfaction → Intention to return) | 0.25280988 | 0.07357421 | 0.4441322 |
| Total (c, Content quality → Intention to return) | 0.34234498 | NA | NA |

## FAQ

### How do I report the Mediation?

In APA 7 style, for example: Indirect effect = 0.253, 95% bootstrap CI
``` math
0.074, 0.444
```
, from 5000 of 5000 resamples.
