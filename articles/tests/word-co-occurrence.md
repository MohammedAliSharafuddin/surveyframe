# Word co-occurrence

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Word co-occurrence

**When do I use word co-occurrence?** Use word co-occurrence when your
research question and data follow this path on the method chooser: Text
analysis → Collocation → Co-occurrence.

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).
It extends to [co-occurrence
network](https://surveyframe.org/articles/tests/co-occurrence-network.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with word co-occurrence
planned.](../../docs/methods/co_occurrence.png)

SurveyStudio’s Plan dialog with word co-occurrence planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Term co-occurrence for “What worked well?” (*N* = 60 responses, 56
> co-occurring pairs). (demonstration data)

| Term a    | Term b     | *n* |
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

### How do I report word co-occurrence?

In APA 7 style, for example: Term co-occurrence for “What worked well?”
(*N* = 60 responses, 56 co-occurring pairs).
