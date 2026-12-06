# PLS-SEM syntax

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ PLS-SEM syntax

**When do I use the PLS-SEM syntax?** Use the PLS-SEM syntax when your
research question and data follow this path on the method chooser:
Measurement → Confirmatory → Yes, predictive → PLS-SEM syntax.

## Is it the right test?

Check the path on the [chart for measure a
construct](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [CFA
syntax](https://surveyframe.org/articles/tests/confirmatory-factor-analysis.md),
[CB-SEM
syntax](https://surveyframe.org/articles/tests/structural-equation-modelling.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the PLS-SEM syntax
planned.](../../docs/methods/seminr_syntax.png)

SurveyStudio’s Plan dialog with the PLS-SEM syntax planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "What seminr syntax would estimate the model by PLS?",
  method = "seminr_syntax",
  roles = list(model = "m2")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for seminr syntax. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `sem_pls` demo, in APA 7 style:

> PLS-SEM seminr syntax generated. (demonstration data)

## FAQ

### How do I report the PLS-SEM syntax?

In APA 7 style, for example: PLS-SEM seminr syntax generated.
