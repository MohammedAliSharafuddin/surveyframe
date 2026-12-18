# Pearson correlation

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Pearson correlation

**When do I use Pearson correlation?** Use Pearson correlation when your
research question and data follow this path on the method chooser:
Relationship → Scale → Linear and normal expected? Yes, n ≥ 30 → Pearson
correlation.

## Is it the right method?

Check the path on the [Relationship between variables
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-measures-a-relationship).
It extends to [partial
correlation](https://surveyframe.org/articles/tests/partial-correlation.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with Pearson correlation
planned.](../../docs/methods/correlation_pearson.png)

SurveyStudio’s Plan dialog with Pearson correlation planned.

In R, the same plan, after
`demo <- sframe_demo("correlation_regression")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Do use of the service and perceived value go together?",
  method = "correlation_pearson",
  roles = list(x = "sessions_attended", y = "overall_value")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

85 respondents, for *r* = .30, power = .80 and α = .05. The effect is
the conventional medium one, a placeholder: enter the effect you expect
from a pilot or prior studies.

## What if the assumptions fail?

surveyframe checks the assumptions of Pearson correlation when the
responses arrive and names any that fail in the result. A plan can
declare the alternative before the data, [Spearman
correlation](https://surveyframe.org/articles/tests/spearman-correlation.md),
which is then reported instead, with the planned result beside it.

## What if my sample is small?

Small sample (N = 20): the p value of this Pearson correlation rests on
large-sample assumptions, so check it against Spearman’s rho or
Kendall’s tau.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> *r*(58) = .53, 95% CI
> ``` math
> .32, .69
> ```
> , *p* \< .001 (demonstration data)

| Statistic | *n* | *df* | *r* | *p*    | 95% CI *LL* | 95% CI *UL* | Effect size |
|-----------|-----|------|-----|--------|-------------|-------------|-------------|
| Pearson r | 60  | 58   | .53 | \<.001 | .32         | .69         | large       |

## FAQ

### What if the assumptions of Pearson correlation are not met?

surveyframe checks them when the responses arrive and names any that
fail. Declare Spearman correlation as the alternative before the data,
and it is reported instead, with the planned Pearson correlation beside
it.

### How many respondents does Pearson correlation need?

85 respondents, for *r* = .30, power = .80 and α = .05. The effect is
the conventional medium one, a placeholder: enter the effect you expect
from a pilot or prior studies.

### How do I report Pearson correlation?

In APA 7 style, for example: *r*(58) = .53, 95% CI
``` math
.32, .69
```
, *p* \< .001.
