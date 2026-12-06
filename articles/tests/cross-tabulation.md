# Cross-tab

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Cross-tab

**When do I use the Cross-tab?** Use the Cross-tab when your research
question and data follow this path on the method chooser: Descriptive
statistics → Bivariate nominal → Cross-tab.

## Is it the right test?

Check the path on the [chart for descriptive
statistics](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Cross-tab
planned.](../../docs/methods/crosstab.png)

SurveyStudio’s Plan dialog with the Cross-tab planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Did in-person and online students rate the lectures differently?",
  method = "crosstab",
  roles = list(row = "format", column = "session__Lectures")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for chi-squared test. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe checks the Cross-tab’s assumptions when the responses arrive
and names any that fail in the result. A plan can declare the
alternative before the data, [Fisher’s
exact](https://surveyframe.org/articles/tests/fishers-exact-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this chi-squared test rests on
large-sample assumptions, so check it against Fisher’s exact test.

## How do I read and report it?

From the `matrix_likert` demo, in APA 7 style:

> χ²(4, *N* = 45) = 5.37, *p* = .251, *V* = .35, 95% CI
> ``` math
> .00, .56
> ```
> (demonstration data)

| Poor | Fair | Good | Very good | Excellent |
|------|------|------|-----------|-----------|
| 1    | 4    | 7    | 11        | 5         |
| 0    | 1    | 2    | 6         | 8         |

## FAQ

### What if the assumptions of the Cross-tab are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Fisher’s exact as the alternative before the data, and it
is reported instead, with the planned Cross-tab beside it.

### How do I report the Cross-tab?

In APA 7 style, for example: χ²(4, *N* = 45) = 5.37, *p* = .251, *V* =
.35, 95% CI
``` math
.00, .56
```
.
