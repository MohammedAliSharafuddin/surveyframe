# Chi-squared test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Chi-squared test

**When do I use the chi-squared test?** Use the chi-squared test when
your research question and data follow this path on the method chooser:
Difference → Nominal → Independent samples → Chi-squared.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
It extends to [Fisher’s exact
test](https://surveyframe.org/articles/tests/fishers-exact-test.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the chi-squared test
planned.](../../docs/methods/chi_square.png)

SurveyStudio’s Plan dialog with the chi-squared test planned.

In R, the same plan, after `demo <- sframe_demo("categorical")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the chi-squared
test. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks the assumptions of the chi-squared test when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, [Fisher’s exact
test](https://surveyframe.org/articles/tests/fishers-exact-test.md),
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

| How did you attend? | Workshops | Keynotes | Panel discussions |
|---------------------|-----------|----------|-------------------|
| In person           | 19        | 7        | 4                 |
| Online              | 4         | 21       | 5                 |

## FAQ

### What if the assumptions of the chi-squared test are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Fisher’s exact test as the alternative before the data,
and it is reported instead, with the planned chi-squared test beside it.

### How do I report the chi-squared test?

In APA 7 style, for example: χ²(2, *N* = 60) = 16.89, *p* \< .001, *V* =
.53, 95% CI
``` math
.26, .77
```
.
