# Document-feature matrix

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Document-feature matrix

**When do I use a document-feature matrix?** Use a document-feature
matrix when your research question and data follow this path on the
method chooser: Text analysis → Text representation → Document-feature
matrix.

## Is it the right method?

Check the path on the [Text analysis
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#how-do-i-analyse-open-answers).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with a document-feature matrix
planned.](../../docs/methods/quanteda_dfm.png)

SurveyStudio’s Plan dialog with a document-feature matrix planned.

In R, the same plan, after `demo <- sframe_demo("open_text")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ8",
  research_question = "What does a document-feature matrix show?",
  method = "quanteda_dfm",
  roles = list(item = "what_worked")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

This method has no power calculation. Enter the planned size in Survey
settings, under Study.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Document-feature matrix for “What worked well?” (*N* = 60 responses,
> 22 features, sparsity = 0.800). (demonstration data)

| N responses | N features | Sparsity |
|-------------|------------|----------|
| 60          | 22         | 0.80     |

## FAQ

### How do I report a document-feature matrix?

In APA 7 style, for example: Document-feature matrix for “What worked
well?” (*N* = 60 responses, 22 features, sparsity = 0.800).
