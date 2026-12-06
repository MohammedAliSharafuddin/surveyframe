# Term frequency

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Term frequency

**When do I use the Term frequency?** Use the Term frequency when your
research question and data follow this path on the method chooser: Text
analysis → Word frequency → Term frequency.

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [N-gram
frequency](https://surveyframe.org/articles/tests/n-gram-frequency.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Term frequency
planned.](../../docs/methods/term_freq.png)

SurveyStudio’s Plan dialog with the Term frequency planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Which words come up most often?",
  method = "term_freq",
  roles = list(item = "what_worked")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for term freq. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Term frequency for “What worked well?” (*N* = 60 responses, top term
> “sessions”). (demonstration data)

| term       | n   | pct  |
|------------|-----|------|
| sessions   | 28  | 10.6 |
| excellent  | 22  | 8.3  |
| well       | 21  | 8.0  |
| good       | 19  | 7.2  |
| useful     | 19  | 7.2  |
| easy       | 18  | 6.8  |
| organised  | 15  | 5.7  |
| networking | 14  | 5.3  |

## FAQ

### How do I report the Term frequency?

In APA 7 style, for example: Term frequency for “What worked well?” (*N*
= 60 responses, top term “sessions”).
