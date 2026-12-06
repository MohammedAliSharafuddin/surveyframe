# SMART

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ SMART

**When do I use the SMART?** Use the SMART when your research question
and data follow this path on the method chooser: Rank the alternatives →
Compensatory → Weighted scoring → additive → SMART.

## Is it the right test?

Check the path on the [chart for rank the
alternatives](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch:
[WASPAS](https://surveyframe.org/articles/tests/waspas.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the SMART
planned.](../../docs/methods/smart.png)

SurveyStudio’s Plan dialog with the SMART planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ7",
  research_question = "Which venue ranks highest by simple multi-attribute rating?",
  method = "smart",
  roles = list(weights_item = "crit_points")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for smart. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> SMART ranked 5 alternatives on 4 criteria. Harbour Suite ranked first
> with a weighted utility value of .618. (demonstration data)

| Alternative   | Weighted utility | Rank |
|---------------|------------------|------|
| Harbour Suite | 0.6181408        | 1    |
| Civic Hall    | 0.5625000        | 2    |
| Parkview      | 0.4793750        | 3    |
| Old Mill      | 0.4598106        | 4    |
| Riverside     | 0.4326768        | 5    |

SMART scores each criterion with a linear min-max value function, 0 for
the worst and 1 for the best alternative (a criterion on which all
alternatives are equal scores 1), and sums the weighted values (Edwards,
1977).

## FAQ

### How do I report the SMART?

In APA 7 style, for example: SMART ranked 5 alternatives on 4 criteria.
Harbour Suite ranked first with a weighted utility value of .618.
