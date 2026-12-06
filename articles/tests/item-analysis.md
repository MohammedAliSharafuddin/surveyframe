# Item diagnostics

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Item diagnostics

**When do I use the Item diagnostics?** Use the Item diagnostics when
your research question and data follow this path on the method chooser:
Measurement → Internal consistency → Item diagnostics.

## Is it the right test?

Check the path on the [chart for measure a
construct](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [Cronbach’s
alpha](https://surveyframe.org/articles/tests/cronbachs-alpha.md),
[McDonald’s
omega](https://surveyframe.org/articles/tests/mcdonalds-omega.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Item diagnostics
planned.](../../docs/methods/item_diagnostics.png)

SurveyStudio’s Plan dialog with the Item diagnostics planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ4",
  research_question = "Does any item sit poorly with the rest?",
  method = "item_diagnostics",
  roles = list()
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for item diagnostics. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> Corrected item-total correlations were .37 to .62 for Perceived
> organisation. (demonstration data)

| Scale | item_id | mean | sd | item_rest_r | floor_prop | ceiling_prop | n_missing | floor_pct | ceiling_pct |
|----|----|----|----|----|----|----|----|----|----|
| Perceived organisation | The event ran to time. | 4.024390 | 0.8511112 | 0.6183989 | 0.00000000 | 0.3414634 | 1 | 0.000000 | 34.14634 |
| Perceived organisation | It was easy to find my way around. | 4.000000 | 1.0488088 | 0.6064046 | 0.02439024 | 0.4146341 | 1 | 2.439024 | 41.46341 |
| Perceived organisation | Staff were helpful when I had a question. | 3.926829 | 0.8482406 | 0.5075995 | 0.00000000 | 0.2926829 | 4 | 0.000000 | 29.26829 |
| Perceived organisation | I struggled to work out where to go. | 3.951220 | 1.0712427 | 0.3692966 | 0.02439024 | 0.3902439 | 2 | 2.439024 | 39.02439 |

## FAQ

### How do I report the Item diagnostics?

In APA 7 style, for example: Corrected item-total correlations were .37
to .62 for Perceived organisation.
