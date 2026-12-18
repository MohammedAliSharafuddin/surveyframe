# Cross-tabulation

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Cross-tabulation

**When do I use a cross-tabulation?** Use a cross-tabulation when your
research question and data follow this path on the method chooser:
Descriptive statistics → Bivariate nominal → Cross-tab.

## Is it the right method?

Check the path on the [Descriptive statistics
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-describe-the-data-first).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with a cross-tabulation
planned.](../../docs/methods/crosstab.png)

SurveyStudio’s Plan dialog with a cross-tabulation planned.

In R, the same plan, after `demo <- sframe_demo("matrix_likert")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for a
cross-tabulation with its chi-squared test. Use G\*Power or the pwr
package, and enter the planned size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks the assumptions of a cross-tabulation when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, [Fisher’s exact
test](https://surveyframe.org/articles/tests/fishers-exact-test.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this cross-tabulation’s
chi-squared test rests on large-sample assumptions, so check it against
Fisher’s exact test.

## How do I read and report it?

From the `matrix_likert` demo, in APA 7 style:

> χ²(4, *N* = 45) = 5.37, *p* = .251, *V* = .35, 95% CI
> ``` math
> .00, .56
> ```
> (demonstration data)

| How did you take the course? | Poor | Fair | Good | Very good | Excellent |
|------------------------------|------|------|------|-----------|-----------|
| In person                    | 1    | 4    | 7    | 11        | 5         |
| Online                       | 0    | 1    | 2    | 6         | 8         |

## FAQ

### What if the assumptions of a cross-tabulation are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Fisher’s exact test as the alternative before the data,
and it is reported instead, with the planned cross-tabulation beside it.

### How do I report a cross-tabulation?

In APA 7 style, for example: χ²(4, *N* = 45) = 5.37, *p* = .251, *V* =
.35, 95% CI
``` math
.00, .56
```
.
