# Mann-Whitney U test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Mann-Whitney U test

**When do I use the Mann-Whitney U test?** Use the Mann-Whitney U test
when your research question and data follow this path on the method
chooser: Difference → Ordinal → Independent samples → Mann-Whitney U.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).
It extends to [Kruskal-Wallis
test](https://surveyframe.org/articles/tests/kruskal-wallis-test.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Mann-Whitney U test
planned.](../../docs/methods/mann_whitney.png)

SurveyStudio’s Plan dialog with the Mann-Whitney U test planned.

In R, the same plan, after `demo <- sframe_demo("two_group")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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
test’s 128, divided by the rank test’s efficiency, 0.955 or 0.864), for
*d* = 0.50, power = .80 and α = .05. The effect is the conventional
medium one, a placeholder: enter the effect you expect from a pilot or
prior studies.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the Mann-Whitney U test suits a sample this size,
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
> , higher in the In person group (*Mdn* = 6.50) than the Online group
> (*Mdn* = 5.00) (demonstration data)

| Group     | *n* | *Mdn* |
|-----------|-----|-------|
| In person | 30  | 6.50  |
| Online    | 30  | 5.00  |

## FAQ

### How many respondents does the Mann-Whitney U test need?

135 respondents if the data are normal, up to 149 otherwise (the t
test’s 128, divided by the rank test’s efficiency, 0.955 or 0.864), for
*d* = 0.50, power = .80 and α = .05. The effect is the conventional
medium one, a placeholder: enter the effect you expect from a pilot or
prior studies.

### How do I report the Mann-Whitney U test?

In APA 7 style, for example: *U* = 626, *z* = 2.63, *p* = .008 (exact),
*r* = .34, 95% CI
``` math
.10, .55
```
, Hodges-Lehmann shift = 2.00, 95% CI
``` math
0.00, 3.00
```
, higher in the In person group (*Mdn* = 6.50) than the Online group
(*Mdn* = 5.00).
