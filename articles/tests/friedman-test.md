# Friedman test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Friedman test

**When do I use the Friedman test?** Use the Friedman test when your
research question and data follow this path on the method chooser:
Difference → Ordinal → Related samples → Wilcoxon signed-rank → 3 or
more conditions → Friedman.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Friedman test
planned.](../../docs/methods/friedman.png)

SurveyStudio’s Plan dialog with the Friedman test planned.

In R, the same plan, after `demo <- sframe_demo("repeated")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Did ratings change across the 3 days, without assuming normality?",
  method = "friedman",
  roles = list(measures = list("day1_rating", "day2_rating", "day3_rating"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for the Friedman
test. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): the Friedman test suits a sample this size, and
its power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `repeated` demo, in APA 7 style:

> Friedman χ²(2, *N* = 50) = 22.90, *p* \< .001, Kendall’s *W* = .23
> (demonstration data)

| Statistic   | *df* | *n* | χ²    | *p*    | *W* |
|-------------|------|-----|-------|--------|-----|
| Friedman χ² | 2    | 50  | 22.90 | \<.001 | .23 |

## FAQ

### How do I report the Friedman test?

In APA 7 style, for example: Friedman χ²(2, *N* = 50) = 22.90, *p* \<
.001, Kendall’s *W* = .23.
