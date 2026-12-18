# Frequency table

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Frequency table

**When do I use a frequency table?** Use a frequency table when your
research question and data follow this path on the method chooser:
Descriptive statistics → Univariate → Nominal or ordinal → Frequency
table.

## Is it the right method?

Check the path on the [Descriptive statistics
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-describe-the-data-first).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with a frequency table
planned.](../../docs/methods/frequency.png)

SurveyStudio’s Plan dialog with a frequency table planned.

In R, the same plan, after `demo <- sframe_demo("first_survey")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `first_survey` demo, in APA 7 style:

> Frequency distribution for “Have you attended this event before?” (*N*
> = 50). (demonstration data)

| Value                  | Code       | Frequency | Percent | Cumulative percent |
|------------------------|------------|-----------|---------|--------------------|
| This is my first time  | first_time | 28        | 56      | 56                 |
| I have attended before | returning  | 22        | 44      | 100                |

## FAQ

### How do I report a frequency table?

In APA 7 style, for example: Frequency distribution for “Have you
attended this event before?” (*N* = 50).
