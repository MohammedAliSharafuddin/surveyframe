# Pre-analysis plan: Rate each part of the course

# Pre-analysis plan: Rate each part of the course

Author

Demo author

Rendered

18 December 2026

**Questionnaire:** Rate each part of the course

**Author:** Demo author

**Version:** 1.0.0

**Date:** 18 December 2026

**Questionnaire hash (SHA-256):**

`c87d2f3864917a97bd1ef9a12c0a53ed99bd5af97bbca41d21ec26b80713cb8d`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify/ or with read_sframe() in R.

## Study

**Purpose:** A course evaluation in which students rate each part of a
course on 1 grid, compared across students who attended in person and
online.

**Research problem:** A teaching team wants each part of a course rated,
and to know whether students who took it online judged it differently.

| Objective | Research questions |
|----|----|
| O1: Describe how each part of the course was rated. | RQ 1: How was each part of the course rated? RQ 2: How were ratings of the lectures distributed? |
| O2: Compare ratings between in-person and online students. | RQ 3: Did in-person and online students rate the lectures differently? |
| O3: Screen the answers for speeding, straight-lining, missing answers and repeated submissions, and set aside those the plan excludes. | RQ 4: Which respondents does the plan exclude, and why? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Students enrolled on the course this term

**Sampling method:** census

**Planned sample size:** 60

## Participant information

**Welcome title:** Rate each part of the course

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  How would you rate each part of the course? (`session`, Grid of
    rating scales)

    - Poor
    - Fair
    - Good
    - Very good
    - Excellent

2.  To show you are reading each question, please choose Good.
    (`attention`, Rating scale)

    - Poor
    - Fair
    - Good
    - Very good
    - Excellent

3.  How did you take the course? (`format`, Single choice)

    - In person
    - Online

## Scales and scoring

The questionnaire has no scales.

## Pre-declared analysis plan

### RQ 1: How was each part of the course rated?

**Method:** Descriptive statistics

**Variables:** How would you rate each part of the course? Lectures
(session\_\_Lectures); How would you rate each part of the course?
Seminars (session\_\_Seminars); How would you rate each part of the
course? Assessment (session\_\_Assessment); How would you rate each part
of the course? Reading materials (session\_\_reading)

### RQ 2: How were ratings of the lectures distributed?

**Method:** Frequencies and percentages

**Variables:** How would you rate each part of the course? Lectures
(session\_\_Lectures)

### RQ 3: Did in-person and online students rate the lectures differently?

**Null hypothesis (H0):** The rating of the lectures does not depend on
how the course was taken.

**Alternative hypothesis (H1):** The rating of the lectures depends on
how the course was taken.

**Planned decision rule:** Reject H0 if p \< .05, and report the effect
size with its 95% confidence interval.

**Method:** Cross-tabulation

**Variables:** How did you take the course? (format); How would you rate
each part of the course? Lectures (session\_\_Lectures)

### RQ 4: Which respondents does the plan exclude, and why?

**Planned decision rule:** Exclude a respondent who took less than a
third of the median time, gave the same answer to every item of a scale
or grid of 4 or more items, left more than 20% of the questions shown
unanswered, or sent an earlier respondent’s answers again within an hour
(the later copy). A failed attention check is reported and excludes no
one on its own.

**Method:** Response quality checks

**Screening rules:** A respondent who takes less than a third of the
median completion time is excluded. A respondent who leaves more than
20% of the questions shown unanswered is excluded. A respondent who
gives the same answer to every item of a scale or grid of 4 or more
items is excluded. A repeated respondent id, or a submission with the
same answers as an earlier one started within 60 minutes of it, is
excluded, keeping the first.

## Preregistration

**Exclusion rules:** Exclude a respondent who took less than a third of
the median time, gave the same answer to every item of a scale or grid
of 4 or more items, left more than 20% of the questions shown
unanswered, or sent an earlier respondent’s answers again within an hour
(the later copy). A failed attention check is reported and excludes no
one on its own.

## Amendments

None. This is the questionnaire as first planned.

## References

- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
