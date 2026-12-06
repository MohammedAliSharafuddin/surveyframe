# Topic model (LDA)

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Topic model (LDA)

**When do I use the Topic model (LDA)?** Use the Topic model (LDA) when
your research question and data follow this path on the method chooser:
Text analysis → Topic modelling → No → Topic model (LDA).

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Topic model
(STM)](https://surveyframe.org/articles/tests/structural-topic-model.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Topic model (LDA)
planned.](../../docs/methods/topic_model_lda.png)

SurveyStudio’s Plan dialog with the Topic model (LDA) planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ9",
  research_question = "What topics are people writing about?",
  method = "topic_model_lda",
  roles = list(item = "what_to_improve")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for topic model lda. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> LDA topic model (*k* = 2, *N* = 60 documents). Topic 1 top terms:
> crowded, rooms, breaks, hard, find. (demonstration data)

| topic | term      | beta       | rank |
|-------|-----------|------------|------|
| 1     | crowded   | 0.13591071 | 1    |
| 1     | rooms     | 0.11414546 | 2    |
| 1     | breaks    | 0.09905491 | 3    |
| 1     | hard      | 0.08482715 | 4    |
| 1     | find      | 0.07040409 | 5    |
| 1     | confusing | 0.06576114 | 6    |
| 1     | poor      | 0.05655013 | 7    |
| 1     | catering  | 0.05532200 | 8    |

## FAQ

### How do I report the Topic model (LDA)?

In APA 7 style, for example: LDA topic model (*k* = 2, *N* = 60
documents). Topic 1 top terms: crowded, rooms, breaks, hard, find.
