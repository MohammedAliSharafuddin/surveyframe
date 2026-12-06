# Sampling adequacy (KMO, Bartlett)

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Sampling adequacy (KMO, Bartlett)

**When do I use the Sampling adequacy (KMO, Bartlett)?** Use the
Sampling adequacy (KMO, Bartlett) when your research question and data
follow this path on the method chooser: Measurement → Exploratory →
Sampling adequacy (KMO, Bartlett).

## Is it the right test?

Check the path on the [chart for measure a
construct](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
It extends to [Exploratory factor
analysis](https://surveyframe.org/articles/tests/exploratory-factor-analysis.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Sampling adequacy (KMO, Bartlett)
planned.](../../docs/methods/efa_readiness.png)

SurveyStudio’s Plan dialog with the Sampling adequacy (KMO, Bartlett)
planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Is this data suitable for factor analysis?",
  method = "efa_readiness",
  roles = list(items = list("org_1", "org_2", "org_3", "org_4", "con_1", "con_2", "con_3",     "con_4"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for EFA readiness check. Use
G\*Power or the pwr package, and enter the planned size in Study
settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `factor_structure` demo, in APA 7 style:

> Sampling adequacy was measured by the Kaiser-Meyer-Olkin statistic
> (KMO = .72), and Bartlett’s test of sphericity was significant, χ²(28)
> = 245.84, *p* \< .001. (demonstration data)

| KMO       | chi2     | df  | p            | Suggested factors |
|-----------|----------|-----|--------------|-------------------|
| 0.7185528 | 245.8436 | 28  | 1.083235e-36 | 2                 |

## FAQ

### How do I report the Sampling adequacy (KMO, Bartlett)?

In APA 7 style, for example: Sampling adequacy was measured by the
Kaiser-Meyer-Olkin statistic (KMO = .72), and Bartlett’s test of
sphericity was significant, χ²(28) = 245.84, *p* \< .001.
