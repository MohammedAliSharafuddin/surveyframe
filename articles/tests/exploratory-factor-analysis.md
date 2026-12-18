# Exploratory factor analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Exploratory factor analysis

**When do I use exploratory factor analysis?** Use exploratory factor
analysis when your research question and data follow this path on the
method chooser: Measurement → Exploratory → Sampling adequacy (KMO,
Bartlett) → Then → Exploratory factor analysis.

## Is it the right method?

Check the path on the [Measure a construct
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-check-a-scale-or-a-measurement-model).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with exploratory factor analysis
planned.](../../docs/methods/efa_solution.png)

SurveyStudio’s Plan dialog with exploratory factor analysis planned.

In R, the same plan, after `demo <- sframe_demo("factor_structure")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "What factor structure do the items form?",
  method = "efa_solution",
  roles = list(items = list("org_1", "org_2", "org_3", "org_4", "con_1", "con_2", "con_3", "con_4"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for the exploratory
factor analysis. Use G\*Power or the pwr package, and enter the planned
size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `factor_structure` demo, in APA 7 style:

> An exploratory factor analysis (minimum residual extraction, oblimin
> rotation) retained 2 factors, the number suggested by parallel
> analysis, which together explained 43.2% of the variance.
> (demonstration data)

| Item                                           | MR1   | MR2   |
|------------------------------------------------|-------|-------|
| My work is planned well in advance.            | 0.49  | 0.07  |
| I know where to find what I need to do my job. | 0.81  | −0.09 |
| My tasks are shared out fairly in my team.     | 0.54  | −0.06 |
| My workplace suits the work I do.              | 0.51  | 0.15  |
| My work is relevant to my goals.               | 0.22  | 0.43  |
| My work challenges me enough.                  | 0.02  | 0.79  |
| My work makes good use of my skills.           | 0.48  | 0.35  |
| My work is interesting.                        | −0.07 | 0.77  |

## FAQ

### How do I report exploratory factor analysis?

In APA 7 style, for example: An exploratory factor analysis (minimum
residual extraction, oblimin rotation) retained 2 factors, the number
suggested by parallel analysis, which together explained 43.2% of the
variance.
