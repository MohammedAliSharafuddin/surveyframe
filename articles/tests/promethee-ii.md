# PROMETHEE II method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ PROMETHEE II method

**When do I use the PROMETHEE II method?** Use the PROMETHEE II method
when your research question and data follow this path on the method
chooser: Rank the alternatives → Outranking (non-compensatory) →
Complete ranking → PROMETHEE II.

## Is it the right method?

Check the path on the [Rank the alternatives
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-rank-alternatives).
Alternatives on the same branch: [ELECTRE I
method](https://surveyframe.org/articles/tests/electre-i.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the PROMETHEE II method
planned.](../../docs/methods/promethee.png)

SurveyStudio’s Plan dialog with the PROMETHEE II method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ9",
  research_question = "Which venue ranks highest by outranking flows?",
  method = "promethee",
  roles = list(weights_item = "crit_pairs"),
  options = list(
    matrix = list(list(4.1, 3, 210, 36), list(3.6, 4.5, 180, 48), list(4.8, 2.5, 260, 24), list(3.9, 4, 150, 72), list(4.4, 3.8, 230, 30)),
    alternatives = list("Riverside", "Old Mill", "Civic Hall", "Parkview", "Harbour Suite"),
    criteria = list("cost", "capacity", "transport", "catering"),
    criteria_types = list("benefit", "benefit", "cost", "cost")
  )
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

The PROMETHEE II method needs a panel of expert judges, and the study
design sets its size. Enter the planned number in Survey settings, under
Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> PROMETHEE II (Brans & Vincke, 1985) ranked 5 alternatives on 4
> criteria using the usual (type I) preference function. Harbour Suite
> ranked first with a net flow of .165. (demonstration data)

| Alternative   | φ⁺   | φ⁻   | φ     | Rank |
|---------------|------|------|-------|------|
| Harbour Suite | .583 | .417 | .165  | 1    |
| Civic Hall    | .541 | .459 | .081  | 2    |
| Parkview      | .495 | .505 | −.009 | 3    |
| Old Mill      | .444 | .556 | −.113 | 4    |
| Riverside     | .438 | .562 | −.124 | 5    |

PROMETHEE II uses the usual preference function (type I) by default. The
linear function is type III with a preference threshold alone and type V
with an indifference threshold as well, and the level function is type
IV, which gives 1/2 at a gap equal to the preference threshold (Brans &
Vincke, 1985). Both need thresholds declared for every criterion:
surveyframe does not derive them from the data.

## FAQ

### How do I report the PROMETHEE II method?

In APA 7 style, for example: PROMETHEE II (Brans & Vincke, 1985) ranked
5 alternatives on 4 criteria using the usual (type I) preference
function. Harbour Suite ranked first with a net flow of .165.
