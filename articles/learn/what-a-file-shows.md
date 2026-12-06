# What a surveyframe file shows, and what it does not

A `.sframe` file carries a SHA-256 hash of its content. The hash is a
fingerprint: a change to any question, option, scale or research
question gives a different hash. This page sets out what the hash proves
and what each other claim needs, so that a supervisor, a reviewer or an
ethics committee reads the file for what it is.

## What the hash shows

- A file that matches its hash holds the questionnaire and the analysis
  plan exactly as
  [`write_sframe()`](https://surveyframe.org/reference/write_sframe.md)
  or SurveyStudio saved them. You can check this yourself at
  [surveyframe.org/verify](https://surveyframe.org/verify/) or with
  [`read_sframe()`](https://surveyframe.org/reference/read_sframe.md) in
  R.
- A change made with
  [`amend_sframe()`](https://surveyframe.org/reference/amend_sframe.md)
  or SurveyStudio’s amendment dialog is recorded in the file with its
  reason, its date and the hash of the version before it.

## What other evidence shows

- A registration dated by OSF, AsPredicted or another registry shows
  when the plan was fixed. The hash matches whenever the file was saved,
  so register the plan with its hash before you collect data.
- The study’s own records show how the responses were collected. The
  manifest of a report names the response file and its hash, which
  identifies the file analysed and leaves its source to those records.
- How the study recruited and screened people shows where each response
  came from, and surveyframe makes no claim about it. Data quality
  checks flag patterns such as failed attention checks or identical
  answers, which are reasons to look closer. Settling a case takes other
  evidence.

## If you suspect a file or the data behind a report

1.  Check the file at
    [surveyframe.org/verify](https://surveyframe.org/verify/) or with
    [`read_sframe()`](https://surveyframe.org/reference/read_sframe.md).
    A changed file says so.
2.  Compare its hash with the one in the study’s registration, if it has
    one.
3.  Raise a concern about a study with the researcher, their supervisor
    or their institution’s research integrity office, who can judge the
    study. surveyframe checks files only.
4.  Report a fault in surveyframe itself, such as a changed file that
    verifies, as a [GitHub
    issue](https://github.com/MohammedAliSharafuddin/surveyframe/issues).
