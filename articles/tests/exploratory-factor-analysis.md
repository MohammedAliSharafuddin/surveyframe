# Exploratory factor analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Exploratory factor analysis

**When do I use the Exploratory factor analysis?** Use the Exploratory
factor analysis when your research question and data follow this path on
the method chooser: Measurement → Exploratory → Sampling adequacy (KMO,
Bartlett) → then → Exploratory factor analysis.

## Is it the right test?

Check the path on the [chart for measure a
construct](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Exploratory factor analysis
planned.](../../docs/methods/efa_solution.png)

SurveyStudio’s Plan dialog with the Exploratory factor analysis planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "What factor structure do the items form?",
  method = "efa_solution",
  roles = list(items = list("org_1", "org_2", "org_3", "org_4", "con_1", "con_2", "con_3",     "con_4"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for exploratory factor analysis.
Use G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `factor_structure` demo, in APA 7 style:

> An exploratory factor analysis (minimum residual extraction, oblimin
> rotation) retained 2 factors, the number suggested by parallel
> analysis, which together explained 43.2% of the variance.
> (demonstration data)

| Item                                           | MR1    | MR2    |
|------------------------------------------------|--------|--------|
| My work is planned well in advance.            | 0.495  | 0.072  |
| I know where to find what I need to do my job. | 0.809  | -0.086 |
| My tasks are shared out fairly in my team.     | 0.537  | -0.063 |
| My workplace suits the work I do.              | 0.514  | 0.154  |
| My work is relevant to my goals.               | 0.222  | 0.432  |
| My work challenges me enough.                  | 0.019  | 0.788  |
| My work makes good use of my skills.           | 0.480  | 0.348  |
| My work is interesting.                        | -0.068 | 0.773  |

## FAQ

### How do I report the Exploratory factor analysis?

In APA 7 style, for example: An exploratory factor analysis (minimum
residual extraction, oblimin rotation) retained 2 factors, the number
suggested by parallel analysis, which together explained 43.2% of the
variance.
