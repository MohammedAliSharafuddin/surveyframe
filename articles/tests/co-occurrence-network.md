# Co-occurrence network

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Co-occurrence network

**When do I use a co-occurrence network?** Use a co-occurrence network
when your research question and data follow this path on the method
chooser: Text analysis → Collocation → Co-occurrence → As a network →
Co-occurrence network.

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with a co-occurrence network
planned.](../../docs/methods/co_occurrence_network.png)

SurveyStudio’s Plan dialog with a co-occurrence network planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ6",
  research_question = "Which words cluster together?",
  method = "co_occurrence_network",
  roles = list(item = "what_worked")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Term co-occurrence network for “What worked well?” (*N* = 60
> responses, 22 terms, 56 edges, 3 clusters, modularity = 0.48).
> (demonstration data)

| Term      | Frequency | Cluster | X     | Y     |
|-----------|-----------|---------|-------|-------|
| access    | 5         | 1       | −0.81 | −1.26 |
| clear     | 7         | 2       | 0.54  | −0.17 |
| content   | 5         | 1       | −0.49 | −1.43 |
| easy      | 18        | 2       | −0.40 | −0.30 |
| excellent | 22        | 3       | 0.24  | 1.71  |
| good      | 19        | 1       | −0.92 | −2.04 |
| handouts  | 6         | 3       | 0.95  | 1.26  |
| join      | 7         | 2       | 0.24  | −0.05 |

## FAQ

### How do I report a co-occurrence network?

In APA 7 style, for example: Term co-occurrence network for “What worked
well?” (*N* = 60 responses, 22 terms, 56 edges, 3 clusters, modularity =
0.48).
