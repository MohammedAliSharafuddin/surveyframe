# Mann-Whitney U

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Mann-Whitney U

**When do I use the Mann-Whitney U?** Use the Mann-Whitney U when your
research question and data follow this path on the method chooser:
Difference → Ordinal → Independent samples → Mann-Whitney U.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to
[Kruskal-Wallis](https://surveyframe.org/articles/tests/kruskal-wallis-test.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Mann-Whitney U
planned.](../../docs/methods/mann_whitney.png)

SurveyStudio’s Plan dialog with the Mann-Whitney U planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Do in-person and online attendees differ in sessions attended, without assuming normality?",
  method = "mann_whitney",
  roles = list(group = "format", outcome = "sessions_attended")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

135 respondents if the data are normal, up to 149 otherwise (the t
test’s 128, divided by the rank test’s efficiency, 0.955 or 0.864). d =
0.5, power 0.8, alpha 0.05. The effect is the conventional medium one, a
placeholder: enter the effect you expect from a pilot or prior studies.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): The Mann-Whitney U test suits a sample this size,
and its power is low, so read the effect size and its interval beside
the p value.

## How do I read and report it?

From the `two_group` demo, in APA 7 style:

> *U* = 626, *z* = 2.63, *p* = .008 (exact), *r* = .34, 95% CI
> ``` math
> .10, .55
> ```
> , Hodges-Lehmann shift = 2.00, 95% CI
> ``` math
> 0.00, 3.00
> ```
> , higher in In person (*Mdn* = 6.50) than Online (*Mdn* = 5.00)
> (demonstration data)

| Group     | n   | Median |
|-----------|-----|--------|
| In person | 30  | 6.5    |
| Online    | 30  | 5.0    |

## FAQ

### How many respondents does the Mann-Whitney U need?

135 respondents if the data are normal, up to 149 otherwise (the t
test’s 128, divided by the rank test’s efficiency, 0.955 or 0.864). d =
0.5, power 0.8, alpha 0.05. The effect is the conventional medium one, a
placeholder: enter the effect you expect from a pilot or prior studies.

### How do I report the Mann-Whitney U?

In APA 7 style, for example: *U* = 626, *z* = 2.63, *p* = .008 (exact),
*r* = .34, 95% CI
``` math
.10, .55
```
, Hodges-Lehmann shift = 2.00, 95% CI
``` math
0.00, 3.00
```
, higher in In person (*Mdn* = 6.50) than Online (*Mdn* = 5.00).
