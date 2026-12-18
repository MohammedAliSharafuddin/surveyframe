# Pre-analysis plan: A pilot with 18 attendees

# Pre-analysis plan: A pilot with 18 attendees

Author

Demo author

Rendered

18 December 2026

**Questionnaire:** A pilot with 18 attendees

**Author:** Demo author

**Version:** 1.0.0

**Date:** 18 December 2026

**Questionnaire hash (SHA-256):**

`9e62dde6a6a15521306555e7dbc4f91005c71f653f282613b0222c870b1ea255`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify/ or with read_sframe() in R.

## Study

**Purpose:** A pilot study with 18 participants, answering the main
study’s questions with methods suited to a small sample.

**Research problem:** Before a full study, a pilot must show whether the
main comparisons are worth testing, with too few people for large-sample
methods.

| Objective | Research questions |
|----|----|
| O1: Compare the 2 formats on sessions attended. | RQ 1: Do the 2 formats differ, without assuming normality? |
| O2: Test whether format is associated with returning. | RQ 2: Is format associated with returning, on an exact test? |
| O3: Test whether sessions attended predict returning. | RQ 3: Does attending more sessions predict returning, with a small-sample correction? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Attendees of a pilot event

**Sampling method:** convenience

**Planned sample size:** 18

## Participant information

**Welcome title:** A pilot with 18 attendees

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  How did you attend? (`format`, Single choice, required)

    - In person
    - Online

2.  How many sessions did you attend? (`sessions_attended`, Number,
    required). Accepted values 0 to 20.

3.  Will you attend next year? (`will_return`, Single choice, required)

    - No
    - Yes

## Scales and scoring

The questionnaire has no scales.

## Pre-declared analysis plan

### RQ 1: Do the 2 formats differ, without assuming normality?

**Null hypothesis (H0):** Sessions attended have the same distribution
in both formats.

**Alternative hypothesis (H1):** Sessions attended tend to be higher in
one format.

**Planned decision rule:** Reject H0 if p \< .05 on this rank-based
test, and report the effect size with its 95% confidence interval.

**Method:** Mann-Whitney U test

**Variables:** How did you attend? (format); How many sessions did you
attend? (sessions_attended)

**Significance level:** alpha = .05, the package default

**Method references:** (Cohen, 1988; Mann & Whitney, 1947)

### RQ 2: Is format associated with returning, on an exact test?

**Null hypothesis (H0):** Format and returning are independent.

**Alternative hypothesis (H1):** Format and returning are associated.

**Planned decision rule:** Reject H0 if the exact p \< .05.

**Method:** Fisher’s exact test

**Variables:** How did you attend? (format); Will you attend next year?
(will_return)

**Significance level:** alpha = .05, the package default

**Method references:** (Cohen, 1988; Field, 2018)

### RQ 3: Does attending more sessions predict returning, with a small-sample correction?

**Null hypothesis (H0):** Sessions attended do not change the odds of
returning.

**Alternative hypothesis (H1):** Sessions attended change the odds of
returning.

**Planned decision rule:** Reject H0 if the penalised likelihood p \<
.05, and report the odds ratio with its 95% confidence interval.

**Method:** Firth logistic regression

**Variables:** How many sessions did you attend? (sessions_attended);
Will you attend next year? (will_return)

**Significance level:** alpha = .05, the package default

**Method references:** (Firth, 1993; Heinze & Schemper, 2002; Hosmer et
al., 2013)

## Amendments

None. This is the questionnaire as first planned.

## References

- Cohen, J. (1988). *Statistical power analysis for the behavioral
  sciences* (2nd ed.). Lawrence Erlbaum.
- Field, A. (2018). *Discovering statistics using IBM SPSS statistics*
  (5th ed.). SAGE.
- Firth, D. (1993). Bias reduction of maximum likelihood estimates.
  *Biometrika*, *80*(1), 27–38.
- Heinze, G., & Schemper, M. (2002). A solution to the problem of
  separation in logistic regression. *Statistics in Medicine*, *21*(16),
  2409–2419.
- Hosmer, D. W., Lemeshow, S., & Sturdivant, R. X. (2013). *Applied
  logistic regression* (3rd ed.). Wiley.
- Mann, H. B., & Whitney, D. R. (1947). On a test of whether one of two
  random variables is stochastically larger than the other. *Annals of
  Mathematical Statistics*, *18*(1), 50–60.
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
