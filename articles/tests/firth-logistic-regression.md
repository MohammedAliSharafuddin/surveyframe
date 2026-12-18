# Firth logistic regression

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Firth logistic regression

**When do I use Firth logistic regression?** Use Firth logistic
regression when your research question and data follow this path on the
method chooser: Prediction → 1 outcome → Binary → Rare outcome or small
n expected? Yes → Firth logistic.

## Is it the right method?

Check the path on the [Predict an outcome
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-model-predicts-an-outcome).
Alternatives on the same branch: [binary logistic
regression](https://surveyframe.org/articles/tests/binary-logistic-regression.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with Firth logistic regression
planned.](../../docs/methods/firth_logistic.png)

SurveyStudio’s Plan dialog with Firth logistic regression planned.

In R, the same plan, after `demo <- sframe_demo("small_sample")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the Firth
logistic regression. Use G\*Power or the pwr package, and enter the
planned size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): Firth’s penalised logistic regression suits a
sample this size, and its power is low, so read the effect size and its
interval beside the p value.

## How do I read and report it?

From the `small_sample` demo, in APA 7 style:

> Firth logistic regression, likelihood-ratio χ²(1, *N* = 18) = 0.00,
> *p* = .947. The odds compare Yes with No on “Will you attend next
> year?”. (demonstration data)

| Term                              | *B*  | *OR* | 95% CI *LL* | 95% CI *UL* | *p*  |
|-----------------------------------|------|------|-------------|-------------|------|
| (Intercept)                       | 1.25 | 3.48 | 0.04        | 337.75      | .566 |
| How many sessions did you attend? | 0.02 | 1.02 | 0.57        | 2.06        | .947 |

## FAQ

### How do I report Firth logistic regression?

In APA 7 style, for example: Firth logistic regression, likelihood-ratio
χ²(1, *N* = 18) = 0.00, *p* = .947. The odds compare Yes with No on
“Will you attend next year?”.
