# Structural topic model

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Structural topic model

**When do I use a structural topic model?** Use a structural topic model
when your research question and data follow this path on the method
chooser: Text analysis → Topic modelling → Document covariates? Yes →
Topic model (STM).

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).
Alternatives on the same branch: [LDA topic
model](https://surveyframe.org/articles/tests/lda-topic-model.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with a structural topic model
planned.](../../docs/methods/stm_topics.png)

SurveyStudio’s Plan dialog with a structural topic model planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ10",
  research_question = "What topics appear according to a structural topic model?",
  method = "stm_topics",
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

> STM topic model (*k* = 2, *N* = 60 documents). (demonstration data)

| Topic | Proportion | Term      | Beta | Rank |
|-------|------------|-----------|------|------|
| 1     | 0.46       | poor      | 0.13 | 1    |
| 1     | 0.46       | audio     | 0.09 | 2    |
| 1     | 0.46       | please    | 0.09 | 3    |
| 1     | 0.46       | catering  | 0.08 | 4    |
| 1     | 0.46       | confusing | 0.08 | 5    |
| 1     | 0.46       | signage   | 0.08 | 6    |
| 1     | 0.46       | ask       | 0.05 | 7    |
| 1     | 0.46       | better    | 0.05 | 8    |

## FAQ

### How do I report a structural topic model?

In APA 7 style, for example: STM topic model (*k* = 2, *N* = 60
documents).
