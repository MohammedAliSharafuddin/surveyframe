# Multinomial logistic regression

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Multinomial logistic regression

**When do I use multinomial logistic regression?** Use multinomial
logistic regression when your research question and data follow this
path on the method chooser: Prediction → 1 outcome → Nominal →
Multinomial logistic.

## Is it the right method?

Check the path on the [Predict an outcome
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-model-predicts-an-outcome).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with multinomial logistic regression
planned.](../../docs/methods/regression_logistic_multinomial.png)

SurveyStudio’s Plan dialog with multinomial logistic regression planned.

In R, the same plan, after `demo <- sframe_demo("logistic")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the multinomial
logistic regression. Use G\*Power or the pwr package, and enter the
planned size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the p value of this multinomial logistic
regression rests on large-sample assumptions, so merge sparse outcome
categories and check that the result holds.

## How do I read and report it?

From the `logistic` demo, in APA 7 style:

> Multinomial logistic regression was estimated with 80 complete cases,
> against the reference category Workshops: χ²(2, *N* = 80) = 49.09, *p*
> \< .001, McFadden *R*² = .31. (demonstration data)

| Outcome | Term | *B* | *SE* | *z* | *p* | *OR* | 95% CI *LL* | 95% CI *UL* |
|----|----|----|----|----|----|----|----|----|
| Keynotes vs Workshops | (Intercept) | 10.86 | 2.87 | 3.78 | \<.001 | \>999 | 187.22 | \>999 |
| Panel discussions vs Workshops | (Intercept) | 11.19 | 2.99 | 3.74 | \<.001 | \>999 | 207.22 | \>999 |
| Keynotes vs Workshops | How many times did you use the service in the last 12 months? | −1.33 | 0.36 | −3.72 | \<.001 | 0.27 | 0.13 | 0.53 |
| Panel discussions vs Workshops | How many times did you use the service in the last 12 months? | −1.60 | 0.39 | −4.08 | \<.001 | 0.20 | 0.09 | 0.43 |

## FAQ

### How do I report multinomial logistic regression?

In APA 7 style, for example: Multinomial logistic regression was
estimated with 80 complete cases, against the reference category
Workshops: χ²(2, *N* = 80) = 49.09, *p* \< .001, McFadden *R*² = .31.
