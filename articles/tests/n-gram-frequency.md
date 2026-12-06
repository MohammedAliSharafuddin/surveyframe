# N-gram frequency

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ N-gram frequency

**When do I use the N-gram frequency?** Use the N-gram frequency when
your research question and data follow this path on the method chooser:
Text analysis → Word frequency → N-gram frequency.

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Term
frequency](https://surveyframe.org/articles/tests/term-frequency.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the N-gram frequency
planned.](../../docs/methods/ngram_freq.png)

SurveyStudio’s Plan dialog with the N-gram frequency planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Which pairs of words appear most often?",
  method = "ngram_freq",
  roles = list(item = "what_worked")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for ngram freq. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> 2-gram frequency for “What worked well?” (*N* = 60 responses, top
> n-gram “well organised”). (demonstration data)

| term               | n   | pct  |
|--------------------|-----|------|
| well organised     | 15  | 18.3 |
| excellent speakers | 7   | 8.5  |
| practical sessions | 7   | 8.5  |
| useful practical   | 7   | 8.5  |
| online platform    | 6   | 7.3  |
| organised sessions | 6   | 7.3  |
| platform worked    | 6   | 7.3  |
| useful handouts    | 6   | 7.3  |

## FAQ

### How do I report the N-gram frequency?

In APA 7 style, for example: 2-gram frequency for “What worked well?”
(*N* = 60 responses, top n-gram “well organised”).
