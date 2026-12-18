# AHP

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ AHP

**When do I use the AHP?** Use the AHP when your research question and
data follow this path on the method chooser: Weight the criteria →
Pairwise comparison → Criteria interdependent? No → AHP.

## Is it the right method?

Check the path on the [Weight the criteria
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-weight-decision-criteria).
Alternatives on the same branch:
[ANP](https://surveyframe.org/articles/tests/analytic-network-process.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the AHP
planned.](../../docs/methods/ahp.png)

SurveyStudio’s Plan dialog with the AHP planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "What weight does each criterion carry?",
  method = "ahp",
  roles = list(pairwise = "crit_pairs"),
  options = list(
    cr_filter = FALSE
  )
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

The AHP needs a panel of expert judges, and the study design sets its
size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> AHP derived priority weights for 4 criteria from the cell-by-cell
> geometric mean of the pairwise judgements of 12 respondents to the
> question “Compare the importance of each pair of criteria”. Of these,
> cost carried the highest weight (.393), with a consistency ratio of CR
> = 0.003 (λmax = 4.009). Of the 12 respondent matrices, 1 had a
> consistency ratio at or above 0.10. (demonstration data)

| Criterion | Weight | Rank |
|-----------|--------|------|
| cost      | .393   | 1    |
| capacity  | .249   | 2    |
| transport | .210   | 3    |
| catering  | .148   | 4    |

AHP’s weights are the principal eigenvector of the judgement matrix (T.
L. Saaty, 1980). Its consistency ratio divides the consistency index by
the random index for n criteria: 0.58, 0.90, 1.12, 1.24, 1.32, 1.41,
1.45 and 1.49 for n = 3 to 10, the values R. W. Saaty (1987, p. 171)
gives from 500 random reciprocal matrices. Other software, ahpsurvey
among them, uses its own simulated random index values, so ratios can
differ by a few per cent. A ratio below 0.10 passes, and a ratio of 0.10
or more is flagged as inconsistent, since R. W. Saaty (1987, p. 171)
asks for the judgements to be revised when the ratio is not less than
0.10. On pp. 165 and 172 the same paper describes 0.10 as a tolerance,
so a ratio just above it is a prompt to look at the judgements again.
`cr_filter = TRUE` keeps the matrices below 0.10. AHP compares at most
10 criteria: R. W. Saaty (1987, p. 172) keeps the elements compared
below 10, so that each priority stays above about 10 per cent, and the
random index table ends at 10. SurveyBuilder, SurveyStudio and
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
refuse an 11th criterion in an item and say why, and warn about a
research question that brings more than 10 in its options. If a matrix
with more reaches the runner, the weights are reported with the
consistency ratio not available and a note.

## FAQ

### How do I report the AHP?

In APA 7 style, for example: AHP derived priority weights for 4 criteria
from the cell-by-cell geometric mean of the pairwise judgements of 12
respondents to the question “Compare the importance of each pair of
criteria”. Of these, cost carried the highest weight (.393), with a
consistency ratio of CR = 0.003 (λmax = 4.009). Of the 12 respondent
matrices, 1 had a consistency ratio at or above 0.10.
