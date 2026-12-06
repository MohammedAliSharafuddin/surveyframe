# Linear regression

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Linear regression

**When do I use the Linear regression?** Use the Linear regression when
your research question and data follow this path on the method chooser:
Prediction → 1 outcome → Scale → Linear regression.

## Is it the right test?

Check the path on the [chart for predict an
outcome](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Linear regression
planned.](../../docs/methods/regression_linear.png)

SurveyStudio’s Plan dialog with the Linear regression planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ5",
  research_question = "How much of the value do use and staff time together explain?",
  method = "regression_linear",
  roles = list(predictors = list("sessions_attended", "networking_minutes"), dependent = "overall_value")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

55 respondents. f2 = 0.15, power 0.8, alpha 0.05. The effect is the
conventional medium one, a placeholder: enter the effect you expect from
a pilot or prior studies.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): the p value of this linear regression rests on
large-sample assumptions, so check it against bootstrap confidence
intervals for the coefficients.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> *R*² = .467, *F*(2, 57) = 24.93, *p* \< .001 (demonstration data)

| Predictor | B | SE | 95% CI LL | 95% CI UL | β | t | p |
|----|----|----|----|----|----|----|----|
| (Intercept) | 6.8290525 | 4.80013020 | -2.78304240 | 16.4411474 | NA | 1.422681 | 1.602787e-01 |
| How many times did you use the service in the last 12 months? | 3.2225970 | 0.59838091 | 2.02435991 | 4.4208341 | 0.5211323 | 5.385528 | 1.423437e-06 |
| In the last 12 months, roughly how many minutes did you spend with our staff? | 0.1618915 | 0.03650356 | 0.08879442 | 0.2349887 | 0.4291495 | 4.434952 | 4.256645e-05 |

## FAQ

### How many respondents does the Linear regression need?

55 respondents. f2 = 0.15, power 0.8, alpha 0.05. The effect is the
conventional medium one, a placeholder: enter the effect you expect from
a pilot or prior studies.

### How do I report the Linear regression?

In APA 7 style, for example: *R*² = .467, *F*(2, 57) = 24.93, *p* \<
.001.
