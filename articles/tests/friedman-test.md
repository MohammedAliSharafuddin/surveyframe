# Friedman

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Friedman

**When do I use the Friedman?** Use the Friedman when your research
question and data follow this path on the method chooser: Difference →
Ordinal → Related samples → Wilcoxon signed-rank → 3 or more conditions
→ Friedman.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Friedman
planned.](../../docs/methods/friedman.png)

SurveyStudio’s Plan dialog with the Friedman planned.

In R, the same plan:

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

No sample-size calculation is built in for Friedman test. Use G\*Power
or the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): The Friedman test suits a sample this size, and
its power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `repeated` demo, in APA 7 style:

> Friedman χ²(2, *N* = 50) = 22.90, *p* \< .001, Kendall’s *W* = .23
> (demonstration data)

| Statistic   | df  | n   | chi2     | p           | W         |
|-------------|-----|-----|----------|-------------|-----------|
| Friedman χ² | 2   | 50  | 22.89922 | 1.06536e-05 | 0.2289922 |

## FAQ

### How do I report the Friedman?

In APA 7 style, for example: Friedman χ²(2, *N* = 50) = 22.90, *p* \<
.001, Kendall’s *W* = .23.
