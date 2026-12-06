# How to test a measurement and structural model

Declare the measurement and structural model for your constructs, take
its syntax to lavaan or seminr to fit it, and test mediation and
moderation.

The example in this guide is *Does content quality bring people back?* A
measurement and structural model study: whether the quality of a
programme’s content builds satisfaction, and satisfaction the intention
to return. The CB-SEM, CFA and PLS-SEM parts give syntax to fit in
lavaan and seminr; the mediation and moderation are estimated directly.

## In SurveyStudio

1.  In RStudio, open the **Addins** menu, choose **surveyframe: Try a
    demo** and pick `sem_pls`.
2.  On **Design**, see the 3 scales. Each construct of the model is 1
    scale.
3.  On **Design**, choose **Plan**. RQ1, RQ2 and RQ4 write the model
    syntax: lavaan for CFA and covariance-based SEM, seminr for PLS-SEM.
    You fit these models by running the syntax in lavaan or seminr. RQ3
    and RQ5 estimate mediation and moderation by regression.
4.  On **Analyse**, copy each syntax block into lavaan or seminr to fit
    the model, and read the mediation and moderation estimates.

![The Design screen with the Does content quality bring people back?
study open.](../../templates/sem_pls/design.png)

The Design screen with the Does content quality bring people back? study
open.

## In R

``` r

d <- sframe_demo("sem_pls")
results <- run_analysis_plan(d$responses, d$instrument)
```

## The research questions and what the report gives

| Research question | Method | What the report gives |
|----|----|----|
| What lavaan syntax does this model generate? | Structural equation model (lavaan syntax) | The model syntax, ready for you to fit in lavaan or seminr |
| What seminr syntax would estimate the model by PLS? | PLS structural equation model (seminr syntax) | The model syntax, ready for you to fit in lavaan or seminr |
| Does satisfaction carry content quality through to intention? | Mediation analysis | The APA 7 sentence and a table, with a chart where the method has one |
| What CFA syntax does the measurement model generate? | Confirmatory factor analysis (lavaan syntax) | The model syntax, ready for you to fit in lavaan or seminr |
| Does satisfaction change how much content quality matters to intention? | Moderation analysis | The APA 7 sentence and a table, with a chart where the method has one |

Run the example in SurveyStudio or R to see the results, each marked as
demonstration data.

## Related

- [Questionnaire
  templates](https://surveyframe.org/articles/templates.md)
- [All how-to guides](https://surveyframe.org/articles/guides.md)
