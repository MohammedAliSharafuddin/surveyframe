# Kruskal-Wallis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Kruskal-Wallis

**When do I use the Kruskal-Wallis?** Use the Kruskal-Wallis when your
research question and data follow this path on the method chooser:
Difference → Ordinal → Independent samples → Mann-Whitney U → 3 or more
groups → Kruskal-Wallis.

## Is it the right test?

Check the path on the [chart for difference between groups or
conditions](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Kruskal-Wallis
planned.](../../docs/methods/kruskal_wallis.png)

SurveyStudio’s Plan dialog with the Kruskal-Wallis planned.

In R, the same plan:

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
ANOVA’s 128, divided by the rank test’s efficiency, 0.955 or 0.864). f =
0.25, power 0.8, alpha 0.05. The effect is the conventional medium one,
a placeholder: enter the effect you expect from a pilot or prior
studies.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## What if my sample is small?

Small sample (N = 20): The Kruskal-Wallis test suits a sample this size,
and its power is low, so read the effect size and its interval beside
the p value.

## How do I read and report it?

From the `multi_group` demo, in APA 7 style:

> *H*(2) = 12.01, *p* = .002, η² = .139, 95% CI
> ``` math
> .02, .33
> ```
> (demonstration data)

| Statistic | df  | H        | p           | eta2      |
|-----------|-----|----------|-------------|-----------|
| H         | 2   | 12.01036 | 0.002465945 | 0.1390328 |

## FAQ

### How many respondents does the Kruskal-Wallis need?

135 respondents if the data are normal, up to 149 otherwise (the one-way
ANOVA’s 128, divided by the rank test’s efficiency, 0.955 or 0.864). f =
0.25, power 0.8, alpha 0.05. The effect is the conventional medium one,
a placeholder: enter the effect you expect from a pilot or prior
studies.

### How do I report the Kruskal-Wallis?

In APA 7 style, for example: *H*(2) = 12.01, *p* = .002, η² = .139, 95%
CI
``` math
.02, .33
```
.
