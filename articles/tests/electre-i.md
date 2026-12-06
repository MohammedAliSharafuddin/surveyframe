# ELECTRE I

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ ELECTRE I

**When do I use the ELECTRE I?** Use the ELECTRE I when your research
question and data follow this path on the method chooser: Rank the
alternatives → Outranking (non-compensatory) → kernel → ELECTRE I.

## Is it the right test?

Check the path on the [chart for rank the
alternatives](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch: [PROMETHEE
II](https://surveyframe.org/articles/tests/promethee-ii.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the ELECTRE I
planned.](../../docs/methods/electre.png)

SurveyStudio’s Plan dialog with the ELECTRE I planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ10",
  research_question = "Which venue ranks highest by outranking with thresholds?",
  method = "electre",
  roles = list(weights_item = "crit_pairs")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for electre. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> ELECTRE I built the outranking relation for 5 alternatives on 4
> criteria (concordance threshold 0.70, discordance threshold 0.30). The
> kernel contains 4 alternatives, listed by net outranking count:
> Harbour Suite, Old Mill, Civic Hall and Parkview. Discordance divides
> each criterion’s largest gap by that criterion’s observed range across
> the alternatives, a common generalisation of Roy (1968), who divides
> by the extent of the scale. (demonstration data)

| Alternative   | Outranks | Outranked by | Net outranking | In kernel | Rank |
|---------------|----------|--------------|----------------|-----------|------|
| Harbour Suite | 1        | 0            | 1              | Yes       | 1    |
| Old Mill      | 0        | 0            | 0              | Yes       | 2    |
| Civic Hall    | 0        | 0            | 0              | Yes       | 2    |
| Parkview      | 0        | 0            | 0              | Yes       | 2    |
| Riverside     | 0        | 1            | -1             | No        | 5    |

ELECTRE I divides each criterion’s largest gap in the discordance index
by that criterion’s observed range across the alternatives, a common
generalisation of Roy (1968) for criteria on different scales. Roy
divides by the extent of the scale, one common value. With the range
rule, adding or removing an alternative can change the discordance
between 2 others. Set `discordance_scale = "scale"` in the plan options
for Roy’s rule, with `scale_extent` (1 number, or 1 per criterion) or,
for rated criteria, each matrix item’s declared scale. 2 alternatives
with identical scores outrank each other, so they form a cycle and no
kernel is reported. Roy (1968, p. 72) contracts such circuits into 1
node first, which surveyframe does not.

## FAQ

### How do I report the ELECTRE I?

In APA 7 style, for example: ELECTRE I built the outranking relation for
5 alternatives on 4 criteria (concordance threshold 0.70, discordance
threshold 0.30). The kernel contains 4 alternatives, listed by net
outranking count: Harbour Suite, Old Mill, Civic Hall and Parkview.
Discordance divides each criterion’s largest gap by that criterion’s
observed range across the alternatives, a common generalisation of Roy
(1968), who divides by the extent of the scale.
