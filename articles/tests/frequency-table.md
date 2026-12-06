# Frequency table

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Frequency table

**When do I use the Frequency table?** Use the Frequency table when your
research question and data follow this path on the method chooser:
Descriptive statistics → Univariate → Nominal or ordinal → Frequency
table.

## Is it the right test?

Check the path on the [chart for descriptive
statistics](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Frequency table
planned.](../../docs/methods/frequency.png)

SurveyStudio’s Plan dialog with the Frequency table planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "What share of attendees came for the first time?",
  method = "frequency",
  roles = list(variables = "attendee_type")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for frequency. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `first_survey` demo, in APA 7 style:

> Frequency distribution for “Have you attended this event before?” (*N*
> = 50). (demonstration data)

| Value                  | Code       | Frequency | Percent | Cumulative percent |
|------------------------|------------|-----------|---------|--------------------|
| This is my first time  | first_time | 28        | 56      | 56                 |
| I have attended before | returning  | 22        | 44      | 100                |

## FAQ

### How do I report the Frequency table?

In APA 7 style, for example: Frequency distribution for “Have you
attended this event before?” (*N* = 50).
