# Pre-analysis plan: Was the event well organised?

# Pre-analysis plan: Was the event well organised?

Author

Demo author

Rendered

18 December 2026

**Questionnaire:** Was the event well organised?

**Author:** Demo author

**Version:** 1.0.0

**Date:** 18 December 2026

**Questionnaire hash (SHA-256):**

`69013abf4e7c65c6f625f8cef01124334ee75c03d1a33c5cade4665e7208ef95`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify/ or with read_sframe() in R.

## Study

**Purpose:** A thesis questionnaire measuring how well organised
attendees found an event, on a 4-item Likert scale with 1 reverse-worded
item.

**Research problem:** A student’s thesis needs a short scale of
perceived event organisation, and the scale must hold together before
its score is used.

| Objective | Research questions |
|----|----|
| O1: Describe how organised the event felt to attendees. | RQ 1: How does the scale score overall? |
| O2: Check that the organisation scale is reliable. | RQ 2: Is the scale internally consistent? RQ 3: Is the scale internally consistent according to omega? RQ 4: Does any item sit poorly with the rest? |
| O3: Screen the answers for speeding, straight-lining, missing answers and repeated submissions, and set aside those the plan excludes. | RQ 5: Which respondents does the plan exclude, and why? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Attendees of a regional conference

**Sampling method:** convenience

**Planned sample size:** 80

## Participant information

**Welcome title:** Was the event well organised?

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

Questions 1 to 5 share these answer options:

- Strongly disagree
- Disagree
- Neither agree nor disagree
- Agree
- Strongly agree

1.  The event ran to time. (`org_1`, Rating scale)

2.  It was easy to find my way around. (`org_2`, Rating scale)

3.  To show you are reading each statement, please choose Disagree.
    (`attention`, Rating scale)

4.  Staff were helpful when I had a question. (`org_3`, Rating scale)

5.  I struggled to work out where to go. (`org_4`, Rating scale)

## Scales and scoring

| Scale | Items | Reversed | Score | Missing answers |
|----|----|----|----|----|
| Perceived organisation (organisation) | org_1, org_2, org_3, org_4 | org_4 | mean | all 4 items needed |

**Table 2**  
*Scales and how they are scored* {.caption-top .table}

## Pre-declared analysis plan

### RQ 1: How does the scale score overall?

**Method:** Scale score descriptive statistics

### RQ 2: Is the scale internally consistent?

**Planned decision rule:** Treat the scale as reliable when Cronbach’s
alpha is .70 or above.

**Method:** Cronbach’s alpha (internal consistency)

**Method reference:** (Cronbach, 1951)

### RQ 3: Is the scale internally consistent according to omega?

**Planned decision rule:** Treat the scale as reliable when omega is .70
or above.

**Method:** McDonald’s omega (internal consistency)

**Method references:** (Cronbach, 1951; McDonald, 1999)

### RQ 4: Does any item sit poorly with the rest?

**Planned decision rule:** Review any item whose corrected item-total
correlation is below .30.

**Method:** Item diagnostics

### RQ 5: Which respondents does the plan exclude, and why?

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

- Cronbach, L. J. (1951). Coefficient alpha and the internal structure
  of tests. *Psychometrika*, *16*(3), 297–334.
- McDonald, R. P. (1999). *Test theory: A unified treatment*. Lawrence
  Erlbaum.
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
