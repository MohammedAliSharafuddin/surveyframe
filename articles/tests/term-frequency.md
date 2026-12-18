# Term frequency

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Term frequency

**When do I use term frequency?** Use term frequency when your research
question and data follow this path on the method chooser: Text analysis
→ Word frequency → Term frequency.

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).
Alternatives on the same branch: [n-gram
frequency](https://surveyframe.org/articles/tests/n-gram-frequency.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with term frequency
planned.](../../docs/methods/term_freq.png)

SurveyStudio’s Plan dialog with term frequency planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Term frequency for “What worked well?” (*N* = 60 responses, top term
> “sessions”). (demonstration data)

| Term       | *n* | %     |
|------------|-----|-------|
| sessions   | 28  | 10.60 |
| excellent  | 22  | 8.30  |
| well       | 21  | 8.00  |
| good       | 19  | 7.20  |
| useful     | 19  | 7.20  |
| easy       | 18  | 6.80  |
| organised  | 15  | 5.70  |
| networking | 14  | 5.30  |

## FAQ

### How do I report term frequency?

In APA 7 style, for example: Term frequency for “What worked well?” (*N*
= 60 responses, top term “sessions”).
