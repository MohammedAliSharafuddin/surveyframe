# MOORA

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ MOORA

**When do I use the MOORA?** Use the MOORA when your research question
and data follow this path on the method chooser: Rank the alternatives →
Compensatory → Ratio system → MOORA.

## Is it the right test?

Check the path on the [chart for rank the
alternatives](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the MOORA
planned.](../../docs/methods/moora.png)

SurveyStudio’s Plan dialog with the MOORA planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ6",
  research_question = "Which venue ranks highest by ratio analysis?",
  method = "moora",
  roles = list(weights_item = "crit_pairs")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for moora. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> MOORA (ratio system) ranked 5 alternatives on 4 criteria. Harbour
> Suite ranked first with a ratio-system score of .154. (demonstration
> data)

| Alternative   | Ratio system | Rank | Reference point | Reference-point rank |
|---------------|--------------|------|-----------------|----------------------|
| Harbour Suite | 0.1544969    | 1    | 0.03593660      | 1                    |
| Old Mill      | 0.1385612    | 2    | 0.05045780      | 3                    |
| Civic Hall    | 0.1267243    | 3    | 0.06131540      | 4                    |
| Riverside     | 0.1176011    | 4    | 0.04598655      | 2                    |
| Parkview      | 0.1143658    | 5    | 0.06991452      | 5                    |

MOORA’s ranking is the ratio system: each criterion divided by its
vector norm and weighted, benefit criteria summed and cost criteria
subtracted (Brauers & Zavadskas, 2006). The reference point method, on
the same weighted matrix, is reported beside it as a check.

## FAQ

### How do I report the MOORA?

In APA 7 style, for example: MOORA (ratio system) ranked 5 alternatives
on 4 criteria. Harbour Suite ranked first with a ratio-system score of
.154.
