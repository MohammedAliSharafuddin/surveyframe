# Kendall's tau

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Kendall’s tau

**When do I use Kendall’s tau?** Use Kendall’s tau when your research
question and data follow this path on the method chooser: Relationship →
Ordinal → Spearman correlation → Small n or ties → Kendall’s tau.

## Is it the right method?

Check the path on the [Relationship between variables
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-measures-a-relationship).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with Kendall’s tau
planned.](../../docs/methods/correlation_kendall.png)

SurveyStudio’s Plan dialog with Kendall’s tau planned.

In R, the same plan, after
`demo <- sframe_demo("correlation_regression")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Do use and perceived value go together, by Kendall's tau?",
  method = "correlation_kendall",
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

Small sample (N = 20): Kendall’s tau suits a sample this size, and its
power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> τ = .39, 95% CI
> ``` math
> .25, .52
> ```
> , *p* \< .001, *N* = 60 (demonstration data)

| Statistic   | *n* | τ   | *p*    | 95% CI *LL* | 95% CI *UL* | Effect size |
|-------------|-----|-----|--------|-------------|-------------|-------------|
| Kendall tau | 60  | .39 | \<.001 | .25         | .52         | medium      |

## FAQ

### How many respondents does Kendall’s tau need?

85 respondents for Pearson’s *r* (more for a rank correlation, which is
slightly less efficient). *r* = .30, power = .80, α = .05. The effect is
the conventional medium one, a placeholder: enter the effect you expect
from a pilot or prior studies.

### How do I report Kendall’s tau?

In APA 7 style, for example: τ = .39, 95% CI
``` math
.25, .52
```
, *p* \< .001, *N* = 60.
