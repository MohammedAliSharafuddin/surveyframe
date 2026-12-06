# Multinomial logistic

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Multinomial logistic

**When do I use the Multinomial logistic?** Use the Multinomial logistic
when your research question and data follow this path on the method
chooser: Prediction → 1 outcome → Nominal → Multinomial logistic.

## Is it the right test?

Check the path on the [chart for predict an
outcome](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Multinomial logistic
planned.](../../docs/methods/regression_logistic_multinomial.png)

SurveyStudio’s Plan dialog with the Multinomial logistic planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Does using the service more predict which offer a customer values most?",
  method = "regression_logistic_multinomial",
  roles = list(predictors = "sessions_attended", dependent = "preferred_session_type")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for multinomial logistic
regression. Use G\*Power or the pwr package, and enter the planned size
in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): the p value of this multinomial logistic
regression rests on large-sample assumptions, so check it against
merging sparse outcome categories.

## How do I read and report it?

From the `logistic` demo, in APA 7 style:

> Multinomial logistic regression was estimated with 80 complete cases,
> against the reference category Workshops: χ²(2, *N* = 80) = 49.09, *p*
> \< .001, McFadden *R*² = .31. (demonstration data)

| Outcome | Term | B | SE | z | p | OR | 95% CI LL | 95% CI UL |
|----|----|----|----|----|----|----|----|----|
| keynote vs workshop | (Intercept) | 10.855873 | 2.8692240 | 3.783557 | 1.546027e-04 | \>999 | 187.22 | \>999 |
| panel vs workshop | (Intercept) | 11.193499 | 2.9897115 | 3.744006 | 1.811090e-04 | \>999 | 207.22 | \>999 |
| keynote vs workshop | How many times did you use the service in the last 12 months? | -1.325894 | 0.3563106 | -3.721176 | 1.982973e-04 | 0.27 | 0.13 | 0.53 |
| panel vs workshop | How many times did you use the service in the last 12 months? | -1.602586 | 0.3925053 | -4.082966 | 4.446444e-05 | 0.20 | 0.09 | 0.43 |

## FAQ

### How do I report the Multinomial logistic?

In APA 7 style, for example: Multinomial logistic regression was
estimated with 80 complete cases, against the reference category
Workshops: χ²(2, *N* = 80) = 49.09, *p* \< .001, McFadden *R*² = .31.
