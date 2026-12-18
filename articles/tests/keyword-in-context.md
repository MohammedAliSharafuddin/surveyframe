# Keyword in context

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Keyword in context

**When do I use keyword in context?** Use keyword in context when your
research question and data follow this path on the method chooser: Text
analysis → Concordance (KWIC) → Keyword in context.

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with keyword in context
planned.](../../docs/methods/term_context.png)

SurveyStudio’s Plan dialog with keyword in context planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "How is a key word actually used?",
  method = "term_context",
  roles = list(item = "what_worked"),
  options = list(
    term = "sessions"
  )
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Keyword-in-context for “sessions” in “What worked well?” (*N* = 60
> responses, 20 matches). (demonstration data)

| Respondent | Before | Match | After |
|----|----|----|----|
| DEMO-001 | excellent speakers and useful practical | sessions |  |
| DEMO-003 | well organised | sessions | with useful handouts |
| DEMO-008 | the | sessions | were excellent and well organised |
| DEMO-010 | excellent speakers and useful practical | sessions |  |
| DEMO-011 | excellent speakers and useful practical | sessions |  |
| DEMO-013 | well organised | sessions | with useful handouts |
| DEMO-017 | well organised | sessions | with useful handouts |
| DEMO-019 | well organised | sessions | with useful handouts |

## FAQ

### How do I report keyword in context?

In APA 7 style, for example: Keyword-in-context for “sessions” in “What
worked well?” (*N* = 60 responses, 20 matches).
