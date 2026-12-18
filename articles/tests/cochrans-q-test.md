# Cochran's Q test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Cochran’s Q test

**When do I use Cochran’s Q test?** Use Cochran’s Q test when your
research question and data follow this path on the method chooser:
Difference → Nominal → Related samples → McNemar → 3 or more conditions
→ Cochran’s Q.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with Cochran’s Q test
planned.](../../docs/methods/cochran_q.png)

SurveyStudio’s Plan dialog with Cochran’s Q test planned.

In R, the same plan, after `demo <- sframe_demo("multi_response")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Do the sessions differ in how often they were chosen?",
  method = "cochran_q",
  roles = list(measures = list("sessions_chosen__keynote", "sessions_chosen__workshop", "sessions_chosen__panel", "sessions_chosen__poster", "sessions_chosen__social"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for Cochran’s Q
test. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `multi_response` demo, in APA 7 style:

> Cochran’s *Q*(4, *N* = 60) = 37.05, *p* \< .001 (demonstration data)

## FAQ

### How do I report Cochran’s Q test?

In APA 7 style, for example: Cochran’s *Q*(4, *N* = 60) = 37.05, *p* \<
.001.
