# Item analysis

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Item analysis

**When do I use item analysis?** Use item analysis when your research
question and data follow this path on the method chooser: Measurement →
Internal consistency → Item diagnostics.

## Is it the right method?

Check the path on the [Measure a construct
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-check-a-scale-or-a-measurement-model).
Alternatives on the same branch: [Cronbach’s
alpha](https://surveyframe.org/articles/tests/cronbachs-alpha.md),
[McDonald’s
omega](https://surveyframe.org/articles/tests/mcdonalds-omega.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with item analysis
planned.](../../docs/methods/item_diagnostics.png)

SurveyStudio’s Plan dialog with item analysis planned.

In R, the same plan, after `demo <- sframe_demo("likert_scale")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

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

surveyframe has no built-in sample-size calculation for the item
analysis. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> Corrected item-total correlations were .37 to .62 for Perceived
> organisation. (demonstration data)

| Scale | Item | *M* | *SD* | Item-rest *r* | Floor proportion | Ceiling proportion | Missing *n* |
|----|----|----|----|----|----|----|----|
| Perceived organisation | The event ran to time. | 4.02 | 0.85 | .62 | .00 | .34 | 1 |
| Perceived organisation | It was easy to find my way around. | 4.00 | 1.05 | .61 | .02 | .41 | 1 |
| Perceived organisation | Staff were helpful when I had a question. | 3.93 | 0.85 | .51 | .00 | .29 | 4 |
| Perceived organisation | I struggled to work out where to go. | 3.95 | 1.07 | .37 | .02 | .39 | 2 |

## FAQ

### How do I report item analysis?

In APA 7 style, for example: Corrected item-total correlations were .37
to .62 for Perceived organisation.
