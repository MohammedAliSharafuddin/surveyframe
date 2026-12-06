# PROMETHEE II

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ PROMETHEE II

**When do I use the PROMETHEE II?** Use the PROMETHEE II when your
research question and data follow this path on the method chooser: Rank
the alternatives → Outranking (non-compensatory) → complete → PROMETHEE
II.

## Is it the right test?

Check the path on the [chart for rank the
alternatives](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [ELECTRE
I](https://surveyframe.org/articles/tests/electre-i.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the PROMETHEE II
planned.](../../docs/methods/promethee.png)

SurveyStudio’s Plan dialog with the PROMETHEE II planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ9",
  research_question = "Which venue ranks highest by outranking flows?",
  method = "promethee",
  roles = list(weights_item = "crit_pairs")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for promethee. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> PROMETHEE II ranked 5 alternatives on 4 criteria using the usual (type
> I) preference function. Harbour Suite ranked first with a net flow of
> .165. (demonstration data)

| Alternative   | φ+        | φ−        | φ            | Rank |
|---------------|-----------|-----------|--------------|------|
| Harbour Suite | 0.5825335 | 0.4174665 | 0.165067004  | 1    |
| Civic Hall    | 0.5405914 | 0.4594086 | 0.081182894  | 2    |
| Parkview      | 0.4954345 | 0.5045655 | -0.009131041 | 3    |
| Old Mill      | 0.4436784 | 0.5563216 | -0.112643299 | 4    |
| Riverside     | 0.4377622 | 0.5622378 | -0.124475557 | 5    |

PROMETHEE II uses the usual preference function (type I) by default. The
linear function is type III with a preference threshold alone and type V
with an indifference threshold as well, and the level function is type
IV, which gives 1/2 at a gap equal to the preference threshold (Brans &
Vincke, 1985). Both need thresholds declared for every criterion:
surveyframe does not derive them from the data.

## FAQ

### How do I report the PROMETHEE II?

In APA 7 style, for example: PROMETHEE II ranked 5 alternatives on 4
criteria using the usual (type I) preference function. Harbour Suite
ranked first with a net flow of .165.
