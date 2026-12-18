# Sentiment analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Sentiment analysis

**When do I use sentiment analysis?** Use sentiment analysis when your
research question and data follow this path on the method chooser: Text
analysis → Sentiment → Sentiment analysis.

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with sentiment analysis
planned.](../../docs/methods/tidy_sentiment.png)

SurveyStudio’s Plan dialog with sentiment analysis planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ7",
  research_question = "Is the tone positive or negative?",
  method = "tidy_sentiment",
  roles = list(item = "what_to_improve")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Sentiment for “What should we change?” (*N* = 60 responses, 10.0%
> positive). (demonstration data)

| Sentiment | *n* | Proportion |
|-----------|-----|------------|
| positive  | 6   | 0.10       |
| negative  | 54  | 0.90       |
| neutral   | 0   | 0.00       |

## FAQ

### How do I report sentiment analysis?

In APA 7 style, for example: Sentiment for “What should we change?” (*N*
= 60 responses, 10.0% positive).
