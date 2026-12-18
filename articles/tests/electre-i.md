# ELECTRE I method

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ ELECTRE I method

**When do I use the ELECTRE I method?** Use the ELECTRE I method when
your research question and data follow this path on the method chooser:
Rank the alternatives → Outranking (non-compensatory) → Kernel → ELECTRE
I.

## Is it the right method?

Check the path on the [Rank the alternatives
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-rank-alternatives).
Alternatives on the same branch: [PROMETHEE II
method](https://surveyframe.org/articles/tests/promethee-ii.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the ELECTRE I method
planned.](../../docs/methods/electre.png)

SurveyStudio’s Plan dialog with the ELECTRE I method planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ10",
  research_question = "Which venue ranks highest by outranking with thresholds?",
  method = "electre",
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

The ELECTRE I method needs a panel of expert judges, and the study
design sets its size. Enter the planned number in Survey settings, under
Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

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
| Riverside     | 0        | 1            | −1             | No        | 5    |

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

### How do I report the ELECTRE I method?

In APA 7 style, for example: ELECTRE I built the outranking relation for
5 alternatives on 4 criteria (concordance threshold 0.70, discordance
threshold 0.30). The kernel contains 4 alternatives, listed by net
outranking count: Harbour Suite, Old Mill, Civic Hall and Parkview.
Discordance divides each criterion’s largest gap by that criterion’s
observed range across the alternatives, a common generalisation of Roy
(1968), who divides by the extent of the scale.
