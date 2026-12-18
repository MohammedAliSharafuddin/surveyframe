# LDA topic model

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ LDA topic model

**When do I use an LDA topic model?** Use an LDA topic model when your
research question and data follow this path on the method chooser: Text
analysis → Topic modelling → Document covariates? No → Topic model
(LDA).

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).
Alternatives on the same branch: [structural topic
model](https://surveyframe.org/articles/tests/structural-topic-model.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with an LDA topic model
planned.](../../docs/methods/topic_model_lda.png)

SurveyStudio’s Plan dialog with an LDA topic model planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ9",
  research_question = "What topics are people writing about?",
  method = "topic_model_lda",
  roles = list(item = "what_to_improve"),
  options = list(
    k = 2
  )
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> LDA topic model (*k* = 2, *N* = 60 documents). Topic 1 top terms:
> crowded, rooms, breaks, hard, find. (demonstration data)

| Topic | Term      | Beta | Rank |
|-------|-----------|------|------|
| 1     | crowded   | 0.14 | 1    |
| 1     | rooms     | 0.11 | 2    |
| 1     | breaks    | 0.10 | 3    |
| 1     | hard      | 0.08 | 4    |
| 1     | find      | 0.07 | 5    |
| 1     | confusing | 0.07 | 6    |
| 1     | poor      | 0.06 | 7    |
| 1     | catering  | 0.06 | 8    |

## FAQ

### How do I report an LDA topic model?

In APA 7 style, for example: LDA topic model (*k* = 2, *N* = 60
documents). Topic 1 top terms: crowded, rooms, breaks, hard, find.
