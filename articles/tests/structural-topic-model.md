# Topic model (STM)

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Topic model (STM)

**When do I use the Topic model (STM)?** Use the Topic model (STM) when
your research question and data follow this path on the method chooser:
Text analysis → Topic modelling → Yes → Topic model (STM).

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Topic model
(LDA)](https://surveyframe.org/articles/tests/lda-topic-model.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Topic model (STM)
planned.](../../docs/methods/stm_topics.png)

SurveyStudio’s Plan dialog with the Topic model (STM) planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ10",
  research_question = "What topics appear according to a structural topic model?",
  method = "stm_topics",
  roles = list(item = "what_to_improve")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for stm topics. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> STM topic model (*k* = 2, *N* = 60 documents). (demonstration data)

| topic | proportion | term      | beta       | rank |
|-------|------------|-----------|------------|------|
| 1     | 0.4629     | poor      | 0.12515088 | 1    |
| 1     | 0.4629     | audio     | 0.09386316 | 2    |
| 1     | 0.4629     | please    | 0.09386316 | 3    |
| 1     | 0.4629     | catering  | 0.07821930 | 4    |
| 1     | 0.4629     | confusing | 0.07821930 | 5    |
| 1     | 0.4629     | signage   | 0.07821930 | 6    |
| 1     | 0.4629     | ask       | 0.04693158 | 7    |
| 1     | 0.4629     | better    | 0.04693158 | 8    |

## FAQ

### How do I report the Topic model (STM)?

In APA 7 style, for example: STM topic model (*k* = 2, *N* = 60
documents).
