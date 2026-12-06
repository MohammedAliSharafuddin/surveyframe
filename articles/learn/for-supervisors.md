# Supervising survey research

This page is for a supervisor of students conducting survey research.
Each student’s study is 1 `.sframe` file holding the questionnaire and
analysis plan. You review the plan before collection and compare it with
the report afterwards.

## Before collection: review the plan

1.  Ask the student for 2 files: the pre-analysis plan they exported
    from SurveyStudio, and the `.sframe` file it was written from.
2.  Read the plan. It lists the study, the questionnaire, the scales and
    each research question with its hypotheses, method and decision
    rule. [The analysis
    plan](https://surveyframe.org/articles/learn/analysis-plan.md)
    explains each part.
3.  Store the `.sframe` file and the plan you approved, so you keep the
    agreed version. The plan names the file’s hash, a fingerprint of its
    contents.

## After analysis: compare the report with the plan

1.  Check the version. The top of the report gives the first 8
    characters of the questionnaire’s hash, and the full report’s
    Provenance section gives the whole hash. [Verify a `.sframe`
    file](https://surveyframe.org/verify/) to see whether it matches the
    version you kept.
2.  Compare each research question. The report prints each result beside
    the decision rule from the plan, with the student’s interpretation.
3.  Inspect the amendments. The full report’s Reproducibility section
    (`sections = "full"`, or Full in SurveyStudio’s Sections choice)
    lists each recorded change to the plan with its reason. The list
    holds the changes the student recorded, so compare it with the plan
    you kept.

## Further guidance

- [Change a questionnaire mid-study, on the
  record](https://surveyframe.org/articles/guides/change-a-questionnaire-mid-study-on-the-record.md)
- [Prove a questionnaire file is the one you
  planned](https://surveyframe.org/articles/guides/prove-a-questionnaire-file-is-the-one-you-planned.md)
- [Questionnaire
  templates](https://surveyframe.org/articles/templates.md), to suggest
  a starting point
