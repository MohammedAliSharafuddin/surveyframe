# DEMATEL

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ DEMATEL

**When do I use the DEMATEL?** Use the DEMATEL when your research
question and data follow this path on the method chooser: Weight the
criteria → Causal relations among criteria → DEMATEL.

## Is it the right test?

Check the path on the [chart for weight the
criteria](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the DEMATEL
planned.](../../docs/methods/dematel.png)

SurveyStudio’s Plan dialog with the DEMATEL planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Which criteria drive the others?",
  method = "dematel",
  roles = list(pairwise = "crit_influence")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for dematel. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> DEMATEL classified 4 criteria by total relation. Of these, cost had
> the strongest net causal role (D − R = 0.893), and 2 of 4 criteria
> were net causes overall. Of the 12 relations between criteria, 5 were
> at or above the threshold of 0.373, the mean of the total-relation
> matrix. (demonstration data)

| Criterion | D        | R        | D + R    | D − R        | Role   |
|-----------|----------|----------|----------|--------------|--------|
| cost      | 2.231677 | 1.338632 | 3.570309 | 0.893045347  | cause  |
| catering  | 1.260230 | 1.776511 | 3.036741 | -0.516280676 | effect |
| transport | 1.151980 | 1.535700 | 2.687680 | -0.383719885 | effect |
| capacity  | 1.316225 | 1.309270 | 2.625495 | 0.006955214  | cause  |

## FAQ

### How do I report the DEMATEL?

In APA 7 style, for example: DEMATEL classified 4 criteria by total
relation. Of these, cost had the strongest net causal role (D − R =
0.893), and 2 of 4 criteria were net causes overall. Of the 12 relations
between criteria, 5 were at or above the threshold of 0.373, the mean of
the total-relation matrix.
