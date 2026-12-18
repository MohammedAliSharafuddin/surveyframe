# Kruskal-Wallis test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Kruskal-Wallis test

**When do I use the Kruskal-Wallis test?** Use the Kruskal-Wallis test
when your research question and data follow this path on the method
chooser: Difference → Ordinal → Independent samples → Mann-Whitney U → 3
or more groups → Kruskal-Wallis.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Kruskal-Wallis test
planned.](../../docs/methods/kruskal_wallis.png)

SurveyStudio’s Plan dialog with the Kruskal-Wallis test planned.

In R, the same plan, after `demo <- sframe_demo("multi_group")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Do the 3 attendee roles differ in sessions attended according to a Kruskal-Wallis test?",
  method = "kruskal_wallis",
  roles = list(group = "attendee_role", outcome = "sessions_attended")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

135 respondents if the data are normal, up to 149 otherwise (the one-way
ANOVA’s 128, divided by the rank test’s efficiency, 0.955 or 0.864), for
*f* = 0.25, power = .80 and α = .05. The effect is the conventional
medium one, a placeholder: enter the effect you expect from a pilot or
prior studies.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the Kruskal-Wallis test suits a sample this size,
and its power is low, so read the effect size and its interval beside
the p value.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> *H*(2) = 12.01, *p* = .002, η² = .14, 95% CI
> ``` math
> .02, .33
> ```
> (demonstration data)

| Statistic | *df* | *H*   | *p*  | η²  |
|-----------|------|-------|------|-----|
| H         | 2    | 12.01 | .002 | .14 |

## FAQ

### How many respondents does the Kruskal-Wallis test need?

135 respondents if the data are normal, up to 149 otherwise (the one-way
ANOVA’s 128, divided by the rank test’s efficiency, 0.955 or 0.864), for
*f* = 0.25, power = .80 and α = .05. The effect is the conventional
medium one, a placeholder: enter the effect you expect from a pilot or
prior studies.

### How do I report the Kruskal-Wallis test?

In APA 7 style, for example: *H*(2) = 12.01, *p* = .002, η² = .14, 95%
CI
``` math
.02, .33
```
.
