# Firth logistic

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Firth logistic

**When do I use the Firth logistic?** Use the Firth logistic when your
research question and data follow this path on the method chooser:
Prediction → 1 outcome → Binary → Yes → Firth logistic.

## Is it the right test?

Check the path on the [chart for predict an
outcome](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Binary
logistic](https://surveyframe.org/articles/tests/binary-logistic-regression.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Firth logistic
planned.](../../docs/methods/firth_logistic.png)

SurveyStudio’s Plan dialog with the Firth logistic planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Does attending more sessions predict returning, with a small-sample correction?",
  method = "firth_logistic",
  roles = list(predictors = "sessions_attended", dependent = "will_return")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for Firth logistic regression.
Use G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): Firth’s penalised logistic regression suits a
sample this size, and its power is low, so read the effect size and its
interval beside the p value.

## How do I read and report it?

From the `small_sample` demo, in APA 7 style:

> Firth logistic regression, likelihood-ratio χ²(1, *N* = 18) = 0.00,
> *p* = .947. The odds are of “Will you attend next year?” being Yes,
> against No. (demonstration data)

| Term | B | OR | 95% CI LL | 95% CI UL | p |
|----|----|----|----|----|----|
| (Intercept) | 1.24797123 | 3.48 | 0.04 | 337.75 | 0.5659135 |
| How many sessions did you attend? | 0.02017764 | 1.02 | 0.57 | 2.06 | 0.9474788 |

## FAQ

### How do I report the Firth logistic?

In APA 7 style, for example: Firth logistic regression, likelihood-ratio
χ²(1, *N* = 18) = 0.00, *p* = .947. The odds are of “Will you attend
next year?” being Yes, against No.
