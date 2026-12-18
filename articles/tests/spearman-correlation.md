# Spearman correlation

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Spearman correlation

**When do I use Spearman correlation?** Use Spearman correlation when
your research question and data follow this path on the method chooser:
Relationship → Ordinal → Spearman correlation.

## Is it the right method?

Check the path on the [Relationship between variables
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-measures-a-relationship).
It extends to [Kendall’s
tau](https://surveyframe.org/articles/tests/kendalls-tau.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with Spearman correlation
planned.](../../docs/methods/correlation_spearman.png)

SurveyStudio’s Plan dialog with Spearman correlation planned.

In R, the same plan, after
`demo <- sframe_demo("correlation_regression")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "Do use and perceived value go together on ranks?",
  method = "correlation_spearman",
  roles = list(x = "sessions_attended", y = "overall_value")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

85 respondents for Pearson’s *r* (more for a rank correlation, which is
slightly less efficient). *r* = .30, power = .80, α = .05. The effect is
the conventional medium one, a placeholder: enter the effect you expect
from a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): Spearman’s rho suits a sample this size, and its
power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> *r*_(s)(58) = .55, 95% CI
> ``` math
> .34, .70
> ```
> , *p* \< .001 (demonstration data)

| Statistic    | *n* | *df* | *r*_(s) | *p*    | 95% CI *LL* | 95% CI *UL* | Effect size |
|--------------|-----|------|---------|--------|-------------|-------------|-------------|
| Spearman rho | 60  | 58   | .55     | \<.001 | .34         | .70         | large       |

## FAQ

### How many respondents does Spearman correlation need?

85 respondents for Pearson’s *r* (more for a rank correlation, which is
slightly less efficient). *r* = .30, power = .80, α = .05. The effect is
the conventional medium one, a placeholder: enter the effect you expect
from a pilot or prior studies.

### How do I report Spearman correlation?

In APA 7 style, for example: *r*_(s)(58) = .55, 95% CI
``` math
.34, .70
```
, *p* \< .001.
