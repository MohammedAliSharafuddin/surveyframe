# Fisher's exact

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Fisher’s exact

**When do I use the Fisher’s exact?** Use the Fisher’s exact when your
research question and data follow this path on the method chooser:
Difference → Nominal → Independent samples → Chi-squared → Any expected
cell count below 5? → Fisher’s exact.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Fisher’s exact
planned.](../../docs/methods/fisher_exact.png)

SurveyStudio’s Plan dialog with the Fisher’s exact planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Are format and preference associated, on an exact test for the small cell?",
  method = "fisher_exact",
  roles = list(row = "format", column = "preferred_session_type")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for Fisher’s exact test. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): Fisher’s exact test suits a sample this size, and
its power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `categorical` demo, in APA 7 style:

> Fisher’s exact test, *p* \< .001, Cramér’s *V* = .53 (demonstration
> data)

| Workshops | Keynotes | Panel discussions |
|-----------|----------|-------------------|
| 19        | 7        | 4                 |
| 4         | 21       | 5                 |

## FAQ

### How do I report the Fisher’s exact?

In APA 7 style, for example: Fisher’s exact test, *p* \< .001, Cramér’s
*V* = .53.
