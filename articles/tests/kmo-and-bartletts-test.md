# KMO measure and Bartlett's test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ KMO measure and Bartlett’s test

**When do I use the KMO measure and Bartlett’s test?** Use the KMO
measure and Bartlett’s test when your research question and data follow
this path on the method chooser: Measurement → Exploratory → Sampling
adequacy (KMO, Bartlett).

## Is it the right method?

Check the path on the [Measure a construct
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-check-a-scale-or-a-measurement-model).
It extends to [exploratory factor
analysis](https://surveyframe.org/articles/tests/exploratory-factor-analysis.md).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the KMO measure and Bartlett’s test
planned.](../../docs/methods/efa_readiness.png)

SurveyStudio’s Plan dialog with the KMO measure and Bartlett’s test
planned.

In R, the same plan, after `demo <- sframe_demo("factor_structure")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "Is this data suitable for factor analysis?",
  method = "efa_readiness",
  roles = list(items = list("org_1", "org_2", "org_3", "org_4", "con_1", "con_2", "con_3", "con_4"))
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for the EFA
readiness check. Use G\*Power or the pwr package, and enter the planned
size in Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## How do I read and report it?

From the `factor_structure` demo, in APA 7 style:

> Sampling adequacy was measured by the Kaiser-Meyer-Olkin statistic
> (KMO = .72), and Bartlett’s test of sphericity was significant, χ²(28)
> = 245.84, *p* \< .001. (demonstration data)

| KMO | χ²     | *df* | *p*    | Suggested factors |
|-----|--------|------|--------|-------------------|
| .72 | 245.84 | 28   | \<.001 | 2                 |

## FAQ

### How do I report the KMO measure and Bartlett’s test?

In APA 7 style, for example: Sampling adequacy was measured by the
Kaiser-Meyer-Olkin statistic (KMO = .72), and Bartlett’s test of
sphericity was significant, χ²(28) = 245.84, *p* \< .001.
