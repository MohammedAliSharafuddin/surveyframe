# Scale descriptives

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Scale descriptives

**When do I use scale descriptives?** Use scale descriptives when your
research question and data follow this path on the method chooser:
Descriptive statistics → Multi-item scale → Scale descriptives.

## Is it the right method?

Check the path on the [Descriptive statistics
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-describe-the-data-first).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with scale descriptives
planned.](../../docs/methods/scale_descriptives.png)

SurveyStudio’s Plan dialog with scale descriptives planned.

In R, the same plan, after `demo <- sframe_demo("likert_scale")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ1",
  research_question = "How does the scale score overall?",
  method = "scale_descriptives",
  roles = list()
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `likert_scale` demo, in APA 7 style:

> For “Perceived organisation”, *M* = 3.98, *SD* = 0.71, *n* = 41.
> (demonstration data)

| Variable | *N* | Valid *n* | Missing | *M* | *SD* | *Mdn* | IQR | Min | Max | Skewness | Kurtosis | *SE* | 95% CI *LL* | 95% CI *UL* |
|----|----|----|----|----|----|----|----|----|----|----|----|----|----|----|
| Perceived organisation | 49 | 41 | 8 | 3.98 | 0.71 | 4.00 | 1.00 | 1.75 | 5.00 | −0.76 | 0.35 | 0.11 | 3.75 | 4.20 |

## FAQ

### How do I report scale descriptives?

In APA 7 style, for example: For “Perceived organisation”, *M* = 3.98,
*SD* = 0.71, *n* = 41.
