# Co-occurrence network

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Co-occurrence network

**When do I use the Co-occurrence network?** Use the Co-occurrence
network when your research question and data follow this path on the
method chooser: Text analysis → Collocation → Co-occurrence → as a
network → Co-occurrence network.

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Co-occurrence network
planned.](../../docs/methods/co_occurrence_network.png)

SurveyStudio’s Plan dialog with the Co-occurrence network planned.

In R, the same plan:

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

No sample-size calculation is built in for co occurrence network. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Term co-occurrence network for “What worked well?” (*N* = 60
> responses, 22 terms, 56 edges, 3 clusters, modularity = 0.48).
> (demonstration data)

| term      | frequency | cluster | x          | y           |
|-----------|-----------|---------|------------|-------------|
| access    | 5         | 1       | -0.8110855 | -1.26023405 |
| clear     | 7         | 2       | 0.5447646  | -0.16610121 |
| content   | 5         | 1       | -0.4899091 | -1.43006777 |
| easy      | 18        | 2       | -0.4026285 | -0.30093997 |
| excellent | 22        | 3       | 0.2352157  | 1.70951445  |
| good      | 19        | 1       | -0.9200614 | -2.03572649 |
| handouts  | 6         | 3       | 0.9549392  | 1.26410770  |
| join      | 7         | 2       | 0.2375610  | -0.05426395 |

## FAQ

### How do I report the Co-occurrence network?

In APA 7 style, for example: Term co-occurrence network for “What worked
well?” (*N* = 60 responses, 22 terms, 56 edges, 3 clusters, modularity =
0.48).
