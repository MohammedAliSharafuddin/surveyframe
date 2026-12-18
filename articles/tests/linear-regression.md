# Linear regression

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Linear regression

**When do I use linear regression?** Use linear regression when your
research question and data follow this path on the method chooser:
Prediction → 1 outcome → Scale → Linear regression.

## Is it the right method?

Check the path on the [Predict an outcome
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-model-predicts-an-outcome).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with linear regression
planned.](../../docs/methods/regression_linear.png)

SurveyStudio’s Plan dialog with linear regression planned.

In R, the same plan, after
`demo <- sframe_demo("correlation_regression")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

55 respondents, for *f*² = 0.15, power = .80 and α = .05. The effect is
the conventional medium one, a placeholder: enter the effect you expect
from a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the p value of this linear regression rests on
large-sample assumptions, so check it against bootstrap confidence
intervals for the coefficients.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> *R*² = .467, *F*(2, 57) = 24.93, *p* \< .001. For “How many times did
> you use the service in the last 12 months?”, β = 0.52, 95% CI
> ``` math
> 0.33, 0.71
> ```
> , *t*(57) = 5.39, *p* \< .001. For “In the last 12 months, roughly how
> many minutes did you spend with our staff?”, β = 0.43, 95% CI
> ``` math
> 0.24, 0.62
> ```
> , *t*(57) = 4.43, *p* \< .001. (demonstration data)

| Predictor | *B* | *SE* | 95% CI *LL* | 95% CI *UL* | β | *t* | *p* |
|----|----|----|----|----|----|----|----|
| (Intercept) | 6.83 | 4.80 | −2.78 | 16.44 |  | 1.42 | .160 |
| How many times did you use the service in the last 12 months? | 3.22 | 0.60 | 2.02 | 4.42 | 0.52 | 5.39 | \<.001 |
| In the last 12 months, roughly how many minutes did you spend with our staff? | 0.16 | 0.04 | 0.09 | 0.23 | 0.43 | 4.43 | \<.001 |

## FAQ

### How many respondents does linear regression need?

55 respondents, for *f*² = 0.15, power = .80 and α = .05. The effect is
the conventional medium one, a placeholder: enter the effect you expect
from a pilot or prior studies.

### How do I report linear regression?

In APA 7 style, for example: *R*² = .467, *F*(2, 57) = 24.93, *p* \<
.001. For “How many times did you use the service in the last 12
months?”, β = 0.52, 95% CI
``` math
0.33, 0.71
```
, *t*(57) = 5.39, *p* \< .001. For “In the last 12 months, roughly how
many minutes did you spend with our staff?”, β = 0.43, 95% CI
``` math
0.24, 0.62
```
, *t*(57) = 4.43, *p* \< .001.
