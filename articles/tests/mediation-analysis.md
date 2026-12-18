# Mediation analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Mediation analysis

**When do I use mediation analysis?** Use mediation analysis when your
research question and data follow this path on the method chooser:
Prediction → Third variable → Mediator → Mediation.

## Is it the right method?

Check the path on the [Predict an outcome
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-model-predicts-an-outcome).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with mediation analysis
planned.](../../docs/methods/mediation.png)

SurveyStudio’s Plan dialog with mediation analysis planned.

In R, the same plan, after `demo <- sframe_demo("sem_pls")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the mediation
model. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `sem_pls` demo, in APA 7 style:

> Indirect effect = 0.253, 95% bootstrap CI
> ``` math
> 0.074, 0.444
> ```
> , from 5,000 of 5,000 resamples. (demonstration data)

| Effect | *B* | 95% CI *LL* | 95% CI *UL* |
|----|----|----|----|
| a (Content quality → Satisfaction) | 0.59 |  |  |
| b (Satisfaction → Intention to return) | 0.43 |  |  |
| Direct (c’, Content quality → Intention to return) | 0.09 |  |  |
| Indirect (a×b, Content quality → Satisfaction → Intention to return) | 0.25 | 0.07 | 0.44 |
| Total (c, Content quality → Intention to return) | 0.34 |  |  |

## FAQ

### How do I report mediation analysis?

In APA 7 style, for example: Indirect effect = 0.253, 95% bootstrap CI
``` math
0.074, 0.444
```
, from 5,000 of 5,000 resamples.
