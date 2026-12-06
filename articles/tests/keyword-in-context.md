# Keyword in context

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Keyword in context

**When do I use the Keyword in context?** Use the Keyword in context
when your research question and data follow this path on the method
chooser: Text analysis → Concordance (KWIC) → Keyword in context.

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Keyword in context
planned.](../../docs/methods/term_context.png)

SurveyStudio’s Plan dialog with the Keyword in context planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "How is a key word actually used?",
  method = "term_context",
  roles = list(item = "what_worked")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for term context. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Keyword-in-context for “sessions” in “What worked well?” (*N* = 60
> responses, 20 matches). (demonstration data)

| respondent | before | match | after |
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

### How do I report the Keyword in context?

In APA 7 style, for example: Keyword-in-context for “sessions” in “What
worked well?” (*N* = 60 responses, 20 matches).
