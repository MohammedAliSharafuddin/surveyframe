# Binary logistic regression

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Binary logistic regression

**When do I use binary logistic regression?** Use binary logistic
regression when your research question and data follow this path on the
method chooser: Prediction → 1 outcome → Binary → Rare outcome or small
n expected? No → Binary logistic.

## Is it the right method?

Check the path on the [Predict an outcome
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-model-predicts-an-outcome).
Alternatives on the same branch: [Firth logistic
regression](https://surveyframe.org/articles/tests/firth-logistic-regression.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with binary logistic regression
planned.](../../docs/methods/regression_logistic_binary.png)

SurveyStudio’s Plan dialog with binary logistic regression planned.

In R, the same plan, after `demo <- sframe_demo("logistic")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the binary
logistic regression. Use G\*Power or the pwr package, and enter the
planned size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks the assumptions of binary logistic regression when
the responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, [Firth logistic
regression](https://surveyframe.org/articles/tests/firth-logistic-regression.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this binary logistic regression
rests on large-sample assumptions, so check it against Firth’s penalised
logistic regression.

## How do I read and report it?

From the `logistic` demo, in APA 7 style:

> χ²(1) = 40.18, *p* \< .001, McFadden *R*² = .36. The odds compare Yes
> with No on “Will you use the service again in the next 12 months?”.
> (demonstration data)

| Term | *B* | *SE* | *z* | *p* | *OR* | 95% CI *LL* | 95% CI *UL* |
|----|----|----|----|----|----|----|----|
| (Intercept) | −4.97 | 1.09 | −4.57 | \<.001 | 0.01 | \<0.001 | 0.06 |
| How many times did you use the service in the last 12 months? | 0.84 | 0.18 | 4.70 | \<.001 | 2.32 | 1.63 | 3.29 |

## FAQ

### What if the assumptions of binary logistic regression are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Firth logistic regression as the alternative before the
data, and it is reported instead, with the planned binary logistic
regression beside it.

### How do I report binary logistic regression?

In APA 7 style, for example: χ²(1) = 40.18, *p* \< .001, McFadden *R*² =
.36. The odds compare Yes with No on “Will you use the service again in
the next 12 months?”.
