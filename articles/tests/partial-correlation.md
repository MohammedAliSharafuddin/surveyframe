# Partial correlation

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Partial correlation

**When do I use partial correlation?** Use partial correlation when your
research question and data follow this path on the method chooser:
Relationship → Scale → Linear and normal expected? Yes, n ≥ 30 → Pearson
correlation → Controlling for a third variable → Partial correlation.

## Is it the right method?

Check the path on the [Relationship between variables
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-measures-a-relationship).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with partial correlation
planned.](../../docs/methods/partial_correlation.png)

SurveyStudio’s Plan dialog with partial correlation planned.

In R, the same plan, after
`demo <- sframe_demo("correlation_regression")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ4",
  research_question = "Does the relationship hold once age is held constant?",
  method = "partial_correlation",
  roles = list(x = "sessions_attended", y = "overall_value", controls = "age")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for the partial
correlation. Use G\*Power or the pwr package, and enter the planned size
in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `correlation_regression` demo, in APA 7 style:

> partial *r*(57) = .54, 95% CI
> ``` math
> .33, .70
> ```
> , *p* \< .001 (demonstration data)

| Statistic | *n* | *r* | *p*    | 95% CI *LL* | 95% CI *UL* | Controls         |
|-----------|-----|-----|--------|-------------|-------------|------------------|
| Partial r | 60  | .54 | \<.001 | .33         | .70         | How old are you? |

## FAQ

### How do I report partial correlation?

In APA 7 style, for example: partial *r*(57) = .54, 95% CI
``` math
.33, .70
```
, *p* \< .001.
