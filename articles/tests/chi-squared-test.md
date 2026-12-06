# Chi-squared

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Chi-squared

**When do I use the Chi-squared?** Use the Chi-squared when your
research question and data follow this path on the method chooser:
Difference → Nominal → Independent samples → Chi-squared.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to [Fisher’s
exact](https://surveyframe.org/articles/tests/fishers-exact-test.md),
[Fisher’s
exact](https://surveyframe.org/articles/tests/fishers-exact-test.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Chi-squared
planned.](../../docs/methods/chi_square.png)

SurveyStudio’s Plan dialog with the Chi-squared planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Are format and preference associated?",
  method = "chi_square",
  roles = list(row = "format", column = "preferred_session_type")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for chi-squared test. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe checks the Chi-squared’s assumptions when the responses
arrive and names any that fail in the result. A plan can declare the
alternative before the data, [Fisher’s
exact](https://surveyframe.org/articles/tests/fishers-exact-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this chi-squared test rests on
large-sample assumptions, so check it against Fisher’s exact test.

## How do I read and report it?

From the `categorical` demo, in APA 7 style:

> χ²(2, *N* = 60) = 16.89, *p* \< .001, *V* = .53, 95% CI
> ``` math
> .26, .77
> ```
> (demonstration data)

| Workshops | Keynotes | Panel discussions |
|-----------|----------|-------------------|
| 19        | 7        | 4                 |
| 4         | 21       | 5                 |

## FAQ

### What if the assumptions of the Chi-squared are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Fisher’s exact as the alternative before the data, and it
is reported instead, with the planned Chi-squared beside it.

### How do I report the Chi-squared?

In APA 7 style, for example: χ²(2, *N* = 60) = 16.89, *p* \< .001, *V* =
.53, 95% CI
``` math
.26, .77
```
.
