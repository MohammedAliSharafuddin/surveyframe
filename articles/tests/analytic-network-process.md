# ANP

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ ANP

**When do I use the ANP?** Use the ANP when your research question and
data follow this path on the method chooser: Weight the criteria →
Pairwise comparison → Criteria interdependent? Yes → ANP.

## Is it the right method?

Check the path on the [Weight the criteria
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-weight-decision-criteria).
Alternatives on the same branch:
[AHP](https://surveyframe.org/articles/tests/analytic-hierarchy-process.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the ANP
planned.](../../docs/methods/anp.png)

SurveyStudio’s Plan dialog with the ANP planned.

In R, the same plan, after `demo <- sframe_demo("mcdm_choice")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "What weight does each criterion carry when network dependence is allowed?",
  method = "anp",
  roles = list(pairwise = "crit_pairs"),
  options = list(
    cr_filter = FALSE
  )
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

The ANP needs a panel of expert judges, and the study design sets its
size. Enter the planned number in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> ANP (Saaty, 1996) resolved the limiting priorities of a 4-node
> comparison network after 7 power-iteration steps. Of the 4 criteria,
> cost carried the highest limiting weight (.389). The comparison matrix
> had a consistency ratio of CR = 0.003 (λmax = 4.009). (demonstration
> data)

| Criterion | Weight | Rank |
|-----------|--------|------|
| cost      | .389   | 1    |
| capacity  | .254   | 2    |
| transport | .211   | 3    |
| catering  | .146   | 4    |

ANP normalises each column of the supermatrix to sum to 1 and takes its
limit (Saaty, 1996), by power iteration when the network is primitive
and as the stationary eigenvector when it is periodic. A reducible
network is refused, since its limit depends on where it starts. That
includes a hierarchy written as a supermatrix, with a goal node and
alternatives that feed nothing back: a plain hierarchy goes to AHP.

## FAQ

### How do I report the ANP?

In APA 7 style, for example: ANP (Saaty, 1996) resolved the limiting
priorities of a 4-node comparison network after 7 power-iteration steps.
Of the 4 criteria, cost carried the highest limiting weight (.389). The
comparison matrix had a consistency ratio of CR = 0.003 (λmax = 4.009).
