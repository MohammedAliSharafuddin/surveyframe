# Sentiment analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Sentiment analysis

**When do I use the Sentiment analysis?** Use the Sentiment analysis
when your research question and data follow this path on the method
chooser: Text analysis → Sentiment → Sentiment analysis.

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Sentiment analysis
planned.](../../docs/methods/tidy_sentiment.png)

SurveyStudio’s Plan dialog with the Sentiment analysis planned.

In R, the same plan:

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

No sample-size calculation is built in for tidy sentiment. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Sentiment for “What should we change?” (*N* = 60 responses, 10.0%
> positive). (demonstration data)

| sentiment | n   | prop |
|-----------|-----|------|
| positive  | 6   | 0.1  |
| negative  | 54  | 0.9  |
| neutral   | 0   | 0.0  |

## FAQ

### How do I report the Sentiment analysis?

In APA 7 style, for example: Sentiment for “What should we change?” (*N*
= 60 responses, 10.0% positive).
