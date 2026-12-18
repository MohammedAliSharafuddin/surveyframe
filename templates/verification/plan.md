# Pre-analysis plan: Event feedback

# Pre-analysis plan: Event feedback

Author

Demo author

Rendered

18 December 2026

**Questionnaire:** Event feedback

**Author:** Demo author

**Version:** 1.0.0

**Date:** 18 December 2026

**Questionnaire hash (SHA-256):**

`8f529c3d2cce62314cbe4fe9eef86676d26173e45b8e508118ae2b2dcc5ef3d5`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify/ or with read_sframe() in R.

## Study

**Purpose:** A short feedback survey for a three-day professional event,
run to find what share of attendees came for the first time and whether
first-time attendees are a different age from returning ones, before the
programme is planned again.

**Research problem:** The organisers plan next year’s programme without
knowing how many attendees are new, or whether the event draws a younger
audience among first-time attendees than among returning ones.

| Objective | Research questions |
|----|----|
| O1: Describe the share of first-time and returning attendees. | RQ 1: What share of attendees came for the first time? |
| O2: Describe the attendees’ ages. | RQ 2: How old are attendees? |
| O3: Compare the age of first-time and returning attendees. | RQ 3: Do first-time and returning attendees differ in age? |
| O4: Screen the answers for speeding, missing answers and repeated submissions, and set aside those the plan excludes. | RQ 4: Which respondents does the plan exclude, and why? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Registered attendees of the June 2026 event

**Sampling method:** census

**Planned sample size:** 50

## Participant information

**Welcome title:** Event feedback

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  Have you attended this event before? (`attendee_type`, Single
    choice, required)

    - This is my first time
    - I have attended before

2.  How old are you? (`age`, Number). Accepted values 18 to 99.

3.  Which day did you attend? If you came on more than one day, choose
    the first. (`attended_on`, Date)

4.  To show you are reading each question, please choose Agree.
    (`attention`, Rating scale)

    - Strongly disagree
    - Disagree
    - Neither agree nor disagree
    - Agree
    - Strongly agree

### A few optional questions

These help us plan next year. Skip any you prefer to.

We ask so we can improve the programme.

5.  What should we do differently next year? (`suggestion`, Short text)

## Scales and scoring

The questionnaire has no scales.

## Pre-declared analysis plan

### RQ 1: What share of attendees came for the first time?

**Method:** Frequencies and percentages

**Variables:** Have you attended this event before? (attendee_type)

### RQ 2: How old are attendees?

**Method:** Descriptive statistics

**Variables:** How old are you? (age)

### RQ 3: Do first-time and returning attendees differ in age?

**Null hypothesis (H0):** Mean age does not differ between first-time
and returning attendees.

**Alternative hypothesis (H1):** Mean age differs between first-time and
returning attendees.

**Planned decision rule:** Reject H0 if p \< .05, and report the effect
size with its 95% confidence interval.

**Method:** Welch’s t test (independent samples)

**Variables:** Have you attended this event before? (attendee_type); How
old are you? (age)

**Significance level:** alpha = .05, the package default

**Method references:** (Cohen, 1988; Field, 2018)

### RQ 4: Which respondents does the plan exclude, and why?

**Planned decision rule:** Exclude a respondent who took less than a
third of the median time, left more than 20% of the questions shown
unanswered, or sent an earlier respondent’s answers again within an hour
(the later copy). A failed attention check is reported and excludes no
one on its own.

**Method:** Response quality checks

**Screening rules:** A respondent who takes less than a third of the
median completion time is excluded. A respondent who leaves more than
20% of the questions shown unanswered is excluded. A respondent who
gives the same answer to every item of a scale or grid of 4 or more
items is flagged, and kept. A repeated respondent id, or a submission
with the same answers as an earlier one started within 60 minutes of it,
is excluded, keeping the first.

## Preregistration

**Exclusion rules:** Exclude a respondent who took less than a third of
the median time, left more than 20% of the questions shown unanswered,
or sent an earlier respondent’s answers again within an hour (the later
copy). A failed attention check is reported and excludes no one on its
own.

## Amendments

None. This is the questionnaire as first planned.

## References

- Cohen, J. (1988). *Statistical power analysis for the behavioral
  sciences* (2nd ed.). Lawrence Erlbaum.
- Field, A. (2018). *Discovering statistics using IBM SPSS statistics*
  (5th ed.). SAGE.
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
