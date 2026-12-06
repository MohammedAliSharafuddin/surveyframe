# Co-occurrence

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Co-occurrence

**When do I use the Co-occurrence?** Use the Co-occurrence when your
research question and data follow this path on the method chooser: Text
analysis → Collocation → Co-occurrence.

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to [Co-occurrence
network](https://surveyframe.org/articles/tests/co-occurrence-network.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Co-occurrence
planned.](../../docs/methods/co_occurrence.png)

SurveyStudio’s Plan dialog with the Co-occurrence planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ4",
  research_question = "Which words appear together?",
  method = "co_occurrence",
  roles = list(item = "what_worked")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for co occurrence. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Term co-occurrence for “What worked well?” (*N* = 60 responses, 56
> co-occurring pairs). (demonstration data)

| term_a    | term_b     | n   |
|-----------|------------|-----|
| excellent | sessions   | 22  |
| sessions  | useful     | 19  |
| organised | sessions   | 15  |
| organised | well       | 15  |
| sessions  | well       | 15  |
| good      | networking | 14  |
| good      | valuable   | 14  |
| good      | venue      | 14  |

## FAQ

### How do I report the Co-occurrence?

In APA 7 style, for example: Term co-occurrence for “What worked well?”
(*N* = 60 responses, 56 co-occurring pairs).
