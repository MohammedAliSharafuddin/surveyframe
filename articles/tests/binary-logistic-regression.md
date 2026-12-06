# Binary logistic

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Binary logistic

**When do I use the Binary logistic?** Use the Binary logistic when your
research question and data follow this path on the method chooser:
Prediction → 1 outcome → Binary → No → Binary logistic.

## Is it the right test?

Check the path on the [chart for predict an
outcome](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Firth
logistic](https://surveyframe.org/articles/tests/firth-logistic-regression.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Binary logistic
planned.](../../docs/methods/regression_logistic_binary.png)

SurveyStudio’s Plan dialog with the Binary logistic planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Does using the service more predict returning?",
  method = "regression_logistic_binary",
  roles = list(predictors = "sessions_attended", dependent = "will_return")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for binary logistic regression.
Use G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe checks the Binary logistic’s assumptions when the responses
arrive and names any that fail in the result. A plan can declare the
alternative before the data, [Firth
logistic](https://surveyframe.org/articles/tests/firth-logistic-regression.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this binary logistic regression
rests on large-sample assumptions, so check it against Firth’s penalised
logistic regression.

## How do I read and report it?

From the `logistic` demo, in APA 7 style:

> χ²(1) = 40.18, *p* \< .001, McFadden *R*² = .362. The odds are of
> “Will you use the service again in the next 12 months?” being Yes,
> against No. (demonstration data)

| Term | B | SE | z | p | OR | 95% CI LL | 95% CI UL |
|----|----|----|----|----|----|----|----|
| (Intercept) | -4.9662954 | 1.0857240 | -4.574178 | 4.780922e-06 | 0.01 | \<0.001 | 0.06 |
| How many times did you use the service in the last 12 months? | 0.8411144 | 0.1791316 | 4.695511 | 2.659417e-06 | 2.32 | 1.63 | 3.29 |

## FAQ

### What if the assumptions of the Binary logistic are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Firth logistic as the alternative before the data, and it
is reported instead, with the planned Binary logistic beside it.

### How do I report the Binary logistic?

In APA 7 style, for example: χ²(1) = 40.18, *p* \< .001, McFadden *R*² =
.362. The odds are of “Will you use the service again in the next 12
months?” being Yes, against No.
