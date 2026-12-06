# ANP

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ ANP

**When do I use the ANP?** Use the ANP when your research question and
data follow this path on the method chooser: Weight the criteria →
Pairwise comparison → Yes → ANP.

## Is it the right test?

Check the path on the [chart for weight the
criteria](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch:
[AHP](https://surveyframe.org/articles/tests/analytic-hierarchy-process.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the ANP
planned.](../../docs/methods/anp.png)

SurveyStudio’s Plan dialog with the ANP planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ2",
  research_question = "What weight does each criterion carry when network dependence is allowed?",
  method = "anp",
  roles = list(pairwise = "crit_pairs")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for anp. Use G\*Power or the pwr
package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> ANP resolved the limiting priorities of a 4-node comparison network
> after 7 power-iteration steps. Of the 4 criteria, cost carried the
> highest limiting weight (.389). The comparison matrix had a
> consistency ratio of CR = 0.003 (λmax = 4.009). (demonstration data)

| Criterion | Weight    | Rank |
|-----------|-----------|------|
| cost      | 0.3892376 | 1    |
| capacity  | 0.2540049 | 2    |
| transport | 0.2108667 | 3    |
| catering  | 0.1458908 | 4    |

ANP normalises each column of the supermatrix to sum to 1 and takes its
limit (Saaty, 1996), by power iteration when the network is primitive
and as the stationary eigenvector when it is periodic. A reducible
network is refused, since its limit depends on where it starts. That
includes a hierarchy written as a supermatrix, with a goal node and
alternatives that feed nothing back: a plain hierarchy goes to AHP.

## FAQ

### How do I report the ANP?

In APA 7 style, for example: ANP resolved the limiting priorities of a
4-node comparison network after 7 power-iteration steps. Of the 4
criteria, cost carried the highest limiting weight (.389). The
comparison matrix had a consistency ratio of CR = 0.003 (λmax = 4.009).
