# Moderation analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Moderation analysis

**When do I use moderation analysis?** Use moderation analysis when your
research question and data follow this path on the method chooser:
Prediction → Third variable → Moderator → Moderation.

## Is it the right method?

Check the path on the [Predict an outcome
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-model-predicts-an-outcome).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with moderation analysis
planned.](../../docs/methods/moderation.png)

SurveyStudio’s Plan dialog with moderation analysis planned.

In R, the same plan, after `demo <- sframe_demo("sem_pls")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ5",
  research_question = "Does satisfaction change how much content quality matters to intention?",
  method = "moderation",
  roles = list(predictor = "content_quality", moderator = "satisfaction", outcome = "intention")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for the moderation
model. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `sem_pls` demo, in APA 7 style:

> The interaction of “Content quality” and “Satisfaction” on “Intention
> to return” was *b* = 0.19, 95% CI
> ``` math
> −0.04, 0.41
> ```
> , *t*(146) = 1.65, *p* = .101. (demonstration data)

| Term                           | *B*   | *SE* | 95% CI *LL* | 95% CI *UL* | *t*   | *p*  |
|--------------------------------|-------|------|-------------|-------------|-------|------|
| (Intercept)                    | 4.27  | 1.69 | 0.94        | 7.61        | 2.53  | .012 |
| Content quality                | −0.61 | 0.44 | −1.47       | 0.26        | −1.39 | .166 |
| Satisfaction                   | −0.32 | 0.47 | −1.24       | 0.60        | −0.68 | .495 |
| Content quality × Satisfaction | 0.19  | 0.11 | −0.04       | 0.41        | 1.65  | .101 |

## FAQ

### How do I report moderation analysis?

In APA 7 style, for example: The interaction of “Content quality” and
“Satisfaction” on “Intention to return” was *b* = 0.19, 95% CI
``` math
−0.04, 0.41
```
, *t*(146) = 1.65, *p* = .101.
