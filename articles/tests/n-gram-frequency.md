# N-gram frequency

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ N-gram frequency

**When do I use n-gram frequency?** Use n-gram frequency when your
research question and data follow this path on the method chooser: Text
analysis → Word frequency → N-gram frequency.

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).
Alternatives on the same branch: [term
frequency](https://surveyframe.org/articles/tests/term-frequency.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with n-gram frequency
planned.](../../docs/methods/ngram_freq.png)

SurveyStudio’s Plan dialog with n-gram frequency planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> 2-gram frequency for “What worked well?” (*N* = 60 responses, top
> n-gram “well organised”). (demonstration data)

| Term               | *n* | %     |
|--------------------|-----|-------|
| well organised     | 15  | 18.30 |
| excellent speakers | 7   | 8.50  |
| practical sessions | 7   | 8.50  |
| useful practical   | 7   | 8.50  |
| online platform    | 6   | 7.30  |
| organised sessions | 6   | 7.30  |
| platform worked    | 6   | 7.30  |
| useful handouts    | 6   | 7.30  |

## FAQ

### How do I report n-gram frequency?

In APA 7 style, for example: 2-gram frequency for “What worked well?”
(*N* = 60 responses, top n-gram “well organised”).
