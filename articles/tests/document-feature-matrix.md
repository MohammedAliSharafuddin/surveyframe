# Document-feature matrix

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Document-feature matrix

**When do I use the Document-feature matrix?** Use the Document-feature
matrix when your research question and data follow this path on the
method chooser: Text analysis → Text representation → Document-feature
matrix.

## Is it the right test?

Check the path on the [chart for text
analysis](https://surveyframe.org/articles/docs/methods/choose-a-method.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the Document-feature matrix
planned.](../../docs/methods/quanteda_dfm.png)

SurveyStudio’s Plan dialog with the Document-feature matrix planned.

In R, the same plan:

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

No sample-size calculation is built in for quanteda dfm. Use G\*Power or
the pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `open_text` demo, in APA 7 style:

> Document-feature matrix for “What worked well?” (*N* = 60 responses,
> 22 features, sparsity = 0.800). (demonstration data)

| n_responses | n_features | sparsity |
|-------------|------------|----------|
| 60          | 22         | 0.8      |

## FAQ

### How do I report the Document-feature matrix?

In APA 7 style, for example: Document-feature matrix for “What worked
well?” (*N* = 60 responses, 22 features, sparsity = 0.800).
