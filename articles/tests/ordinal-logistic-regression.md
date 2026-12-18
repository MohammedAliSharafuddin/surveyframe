# Ordinal logistic regression

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Ordinal logistic regression

**When do I use ordinal logistic regression?** Use ordinal logistic
regression when your research question and data follow this path on the
method chooser: Prediction → 1 outcome → Ordinal → Ordinal logistic.

## Is it the right method?

Check the path on the [Predict an outcome
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-model-predicts-an-outcome).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with ordinal logistic regression
planned.](../../docs/methods/regression_logistic_ordinal.png)

SurveyStudio’s Plan dialog with ordinal logistic regression planned.

In R, the same plan, after `demo <- sframe_demo("logistic")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Does using the service more predict a higher satisfaction rating?",
  method = "regression_logistic_ordinal",
  roles = list(predictors = "sessions_attended", dependent = "satisfaction")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for the ordinal
logistic regression. Use G\*Power or the pwr package, and enter the
planned size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the p value of this ordinal logistic regression
rests on large-sample assumptions, so merge sparse outcome categories
and check that the result holds.

## How do I read and report it?

From the `logistic` demo, in APA 7 style:

> Ordinal logistic regression of “I was satisfied with the service.”,
> ordered Strongly disagree \< Disagree \< Neither agree nor disagree \<
> Agree \< Strongly agree, was estimated with 80 complete cases: χ²(1,
> *N* = 80) = 48.76, *p* \< .001, McFadden *R*² = .21. (demonstration
> data)

| Term | *B* | *SE* | *p* | *OR* | 95% CI *LL* | 95% CI *UL* |
|----|----|----|----|----|----|----|
| How many times did you use the service in the last 12 months? | 0.73 | 0.12 | \<.001 | 2.08 | 1.64 | 2.64 |
| 1\|2 | 1.18 | 0.67 | .078 |  |  |  |
| 2\|3 | 2.26 | 0.65 | \<.001 |  |  |  |
| 3\|4 | 4.45 | 0.78 | \<.001 |  |  |  |
| 4\|5 | 6.75 | 0.99 | \<.001 |  |  |  |

## FAQ

### How do I report ordinal logistic regression?

In APA 7 style, for example: Ordinal logistic regression of “I was
satisfied with the service.”, ordered Strongly disagree \< Disagree \<
Neither agree nor disagree \< Agree \< Strongly agree, was estimated
with 80 complete cases: χ²(1, *N* = 80) = 48.76, *p* \< .001, McFadden
*R*² = .21.
