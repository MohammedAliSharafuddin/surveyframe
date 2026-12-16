# Cochran's Q

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Cochran’s Q

**When do I use the Cochran’s Q?** Use the Cochran’s Q when your
research question and data follow this path on the method chooser:
Difference → Nominal → Related samples → McNemar → 3 or more conditions
→ Cochran’s Q.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Cochran’s Q
planned.](../../docs/methods/cochran_q.png)

SurveyStudio’s Plan dialog with the Cochran’s Q planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Do the sessions differ in how often they were chosen?",
  method = "cochran_q",
  roles = list(measures = list("sessions_chosen__keynote", "sessions_chosen__workshop",     "sessions_chosen__panel", "sessions_chosen__poster", "sessions_chosen__social"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for Cochran’s Q test. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `multi_response` demo, in APA 7 style:

> Cochran’s *Q*(4, *N* = 60) = 37.05, *p* \< .001 (demonstration data)

## FAQ

### How do I report the Cochran’s Q?

In APA 7 style, for example: Cochran’s *Q*(4, *N* = 60) = 37.05, *p* \<
.001.
