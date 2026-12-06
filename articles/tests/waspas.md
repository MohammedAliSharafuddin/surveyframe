# WASPAS

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ WASPAS

**When do I use the WASPAS?** Use the WASPAS when your research question
and data follow this path on the method chooser: Rank the alternatives →
Compensatory → Weighted scoring → sum, product → WASPAS.

## Is it the right test?

Check the path on the [chart for rank the
alternatives](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch:
[SMART](https://surveyframe.org/articles/tests/smart-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the WASPAS
planned.](../../docs/methods/waspas.png)

SurveyStudio’s Plan dialog with the WASPAS planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ8",
  research_question = "Which venue ranks highest by weighted aggregated sum product?",
  method = "waspas",
  roles = list(weights_item = "crit_pairs")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for waspas. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> WASPAS ranked 5 alternatives on 4 criteria (lambda = 0.50, blending
> the weighted sum and weighted product models). Harbour Suite ranked
> first with a joint criterion Q of .823. (demonstration data)

| Alternative   | WSM       | WPM       | Q         | Rank |
|---------------|-----------|-----------|-----------|------|
| Harbour Suite | 0.8258098 | 0.8194085 | 0.8226091 | 1    |
| Civic Hall    | 0.8003154 | 0.7694406 | 0.7848780 | 2    |
| Old Mill      | 0.7928917 | 0.7759165 | 0.7844041 | 3    |
| Parkview      | 0.8002832 | 0.7610765 | 0.7806799 | 4    |
| Riverside     | 0.7503862 | 0.7456255 | 0.7480059 | 5    |

WASPAS normalises a benefit criterion as x / max and a cost criterion as
min / x, then blends the weighted sum and the weighted product with
lambda = 0.5 by default (Zavadskas et al., 2012).

## FAQ

### How do I report the WASPAS?

In APA 7 style, for example: WASPAS ranked 5 alternatives on 4 criteria
(lambda = 0.50, blending the weighted sum and weighted product models).
Harbour Suite ranked first with a joint criterion Q of .823.
