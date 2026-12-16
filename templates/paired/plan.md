# Pre-analysis plan: Before and after the workshop

# Pre-analysis plan: Before and after the workshop

Author

Demo author

Rendered

16 December 2026

**Questionnaire:** Before and after the workshop

**Author:** Demo author

**Version:** 1.0.0

**Date:** 16 December 2026

**Questionnaire hash (SHA-256):**

`27bf8a418f96a03574531b6be650cf1b6f15d8cb21ea0890caabf236d9e712b9`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify or with read_sframe() in R.

## Study

**Purpose:** A training evaluation taken at the end of a one-day
workshop: in one sitting, participants rate their confidence and say
whether they would recommend the training, as they recall it before the
workshop and as it is now.

**Research problem:** A training unit needs evidence that a one-day
workshop changes participants’ confidence, not only that they enjoyed
it.

| Objective | Research questions |
|----|----|
| O1: Measure the change in confidence from before to after the training. | RQ 1: Did confidence change from before to after the training? RQ 2: Did confidence change, without assuming normality? |
| O2: Measure the change in willingness to recommend it. | RQ 3: Did willingness to recommend change? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Staff attending the workshop

**Sampling method:** census

**Planned sample size:** 50

## Participant information

**Welcome title:** Before and after the workshop

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  Before the training, how confident were you applying this skill? (0
    to 100) (`confidence_before`, Slider). Accepted values 0 to 100.

2.  After the training, how confident are you applying this skill? (0
    to 100) (`confidence_after`, Slider). Accepted values 0 to 100.

3.  Before the training, would you have recommended it to a colleague?
    (`recommend_before`, Single choice)

    - No
    - Yes

4.  After the training, would you recommend it to a colleague?
    (`recommend_after`, Single choice)

    - No
    - Yes

## Scales and scoring

The questionnaire has no scales.

## Pre-declared analysis plan

### RQ 1: Did confidence change from before to after the training?

**Null hypothesis (H0):** Mean confidence is the same before and after
the training.

**Alternative hypothesis (H1):** Mean confidence differs before and
after the training.

**Planned decision rule:** Reject H0 if p \< .05, and report the effect
size with its 95% confidence interval.

**Method:** Paired samples t-test

**Variables:** Before the training, how confident were you applying this
skill? (0 to 100) (confidence_before); After the training, how confident
are you applying this skill? (0 to 100) (confidence_after)

**Significance level:** alpha = .05, the package default

**Method references:** (Cohen, 1988; Field, 2018; Fisher, 1925; Shapiro
& Wilk, 1965)

### RQ 2: Did confidence change, without assuming normality?

**Null hypothesis (H0):** Confidence ratings are not shifted from before
to after the training.

**Alternative hypothesis (H1):** Confidence ratings are shifted from
before to after the training.

**Planned decision rule:** Reject H0 if p \< .05 on this rank-based
test, and report the effect size with its 95% confidence interval.

**Method:** Wilcoxon signed-rank test

**Variables:** Before the training, how confident were you applying this
skill? (0 to 100) (confidence_before); After the training, how confident
are you applying this skill? (0 to 100) (confidence_after)

**Significance level:** alpha = .05, the package default

**Method references:** (Cohen, 1988; Shapiro & Wilk, 1965)

### RQ 3: Did willingness to recommend change?

**Null hypothesis (H0):** The share willing to recommend is the same
before and after.

**Alternative hypothesis (H1):** The share willing to recommend differs
before and after.

**Planned decision rule:** Reject H0 if p \< .05, and report the effect
size with its 95% confidence interval.

**Method:** McNemar test

**Variables:** Before the training, would you have recommended it to a
colleague? (recommend_before); After the training, would you recommend
it to a colleague? (recommend_after)

**Significance level:** alpha = .05, the package default

## Amendments

None. This is the questionnaire as first planned.

## References

- Cohen, J. (1988). *Statistical power analysis for the behavioral
  sciences* (2nd ed.). Lawrence Erlbaum.
- Field, A. (2018). *Discovering statistics using IBM SPSS statistics*
  (5th ed.). SAGE.
- Fisher, R. A. (1925). *Statistical methods for research workers*.
  Oliver & Boyd.
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Shapiro, S. S., & Wilk, M. B. (1965). An analysis of variance test for
  normality. *Biometrika*, *52*(3-4), 591–611.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
