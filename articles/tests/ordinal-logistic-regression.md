# Ordinal logistic

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Ordinal logistic

**When do I use the Ordinal logistic?** Use the Ordinal logistic when
your research question and data follow this path on the method chooser:
Prediction → 1 outcome → Ordinal → Ordinal logistic.

## Is it the right test?

Check the path on the [chart for predict an
outcome](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Ordinal logistic
planned.](../../docs/methods/regression_logistic_ordinal.png)

SurveyStudio’s Plan dialog with the Ordinal logistic planned.

In R, the same plan:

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

No sample-size calculation is built in for ordinal logistic regression.
Use G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): the p value of this ordinal logistic regression
rests on large-sample assumptions, so check it against merging sparse
outcome categories.

## How do I read and report it?

From the `logistic` demo, in APA 7 style:

> Ordinal logistic regression of “I was satisfied with the service.”,
> ordered Strongly disagree \< Disagree \< Neither agree nor disagree \<
> Agree \< Strongly agree, was estimated with 80 complete cases: χ²(1,
> *N* = 80) = 48.76, *p* \< .001, McFadden *R*² = .21. (demonstration
> data)

| Term | B | SE | p | OR | 95% CI LL | 95% CI UL |
|----|----|----|----|----|----|----|
| How many times did you use the service in the last 12 months? | 0.7327182 | 0.1208052 | 1.317186e-09 | 2.08 | 1.64 | 2.64 |
| 1/2 | 1.1828571 | 0.6704725 | 7.769592e-02 |  |  |  |
| 2/3 | 2.2560064 | 0.6469540 | 4.882515e-04 |  |  |  |
| 3/4 | 4.4534496 | 0.7816613 | 1.216368e-08 |  |  |  |
| 4/5 | 6.7506285 | 0.9861626 | 7.628895e-12 |  |  |  |

## FAQ

### How do I report the Ordinal logistic?

In APA 7 style, for example: Ordinal logistic regression of “I was
satisfied with the service.”, ordered Strongly disagree \< Disagree \<
Neither agree nor disagree \< Agree \< Strongly agree, was estimated
with 80 complete cases: χ²(1, *N* = 80) = 48.76, *p* \< .001, McFadden
*R*² = .21.
