# Moderation

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Moderation

**When do I use the Moderation?** Use the Moderation when your research
question and data follow this path on the method chooser: Prediction →
Third variable → Moderator → Moderation.

## Is it the right test?

Check the path on the [chart for predict an
outcome](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Moderation
planned.](../../docs/methods/moderation.png)

SurveyStudio’s Plan dialog with the Moderation planned.

In R, the same plan:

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

No sample-size calculation is built in for moderation model. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `sem_pls` demo, in APA 7 style:

> The interaction of “Content quality” and “Satisfaction” on “Intention
> to return” was *b* = 0.19, 95% CI
> ``` math
> −0.04, 0.41
> ```
> , *t*(146) = 1.65, *p* = .101. (demonstration data)

| Term | B | SE | 95% CI LL | 95% CI UL | t | p |
|----|----|----|----|----|----|----|
| (Intercept) | 4.2727141 | 1.6868460 | 0.93892332 | 7.6065050 | 2.5329604 | 0.01236668 |
| Content quality | -0.6091163 | 0.4378227 | -1.47440531 | 0.2561727 | -1.3912397 | 0.16626914 |
| Satisfaction | -0.3193871 | 0.4663950 | -1.24114481 | 0.6023705 | -0.6847997 | 0.49455600 |
| Content quality × Satisfaction | 0.1880172 | 0.1138486 | -0.03698703 | 0.4130215 | 1.6514667 | 0.10079260 |

## FAQ

### How do I report the Moderation?

In APA 7 style, for example: The interaction of “Content quality” and
“Satisfaction” on “Intention to return” was *b* = 0.19, 95% CI
``` math
−0.04, 0.41
```
, *t*(146) = 1.65, *p* = .101.
