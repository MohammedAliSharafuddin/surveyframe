# Pre-analysis plan: Employee engagement at work

# Pre-analysis plan: Employee engagement at work

Author

Demo author

Rendered

7 December 2026

**Questionnaire:** Employee engagement at work

**Author:** Demo author

**Version:** 1.0.0

**Date:** 7 December 2026

**Questionnaire hash (SHA-256):**

`6f3721ab85ecaa7510cf027934abececdc5e89d598c00fd04f7deb5597b6673d`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify or with read_sframe() in R.

## Study

**Purpose:** An employee engagement survey of 8 items, written to
measure 2 things employees judge: how their work is organised, and the
content of their work.

**Research problem:** An organisation’s engagement survey assumes 2
dimensions, and it needs to check that its employees’ answers support
that before reporting 2 scores.

| Objective | Research questions |
|----|----|
| O1: Check that the data are suitable for factor analysis. | RQ 1: Is this data suitable for factor analysis? |
| O2: Find the factor structure the items form. | RQ 2: What factor structure do the items form? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Employees of one organisation

**Sampling method:** census

**Planned sample size:** 200

## Participant information

**Welcome title:** Employee engagement at work

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  My work is planned well in advance. (Rating scale). Options:
    Strongly disagree, Disagree, Neither agree nor disagree, Agree,
    Strongly agree.
2.  I know where to find what I need to do my job. (Rating scale).
    Options: Strongly disagree, Disagree, Neither agree nor disagree,
    Agree, Strongly agree.
3.  My tasks are shared out fairly in my team. (Rating scale). Options:
    Strongly disagree, Disagree, Neither agree nor disagree, Agree,
    Strongly agree.
4.  My workplace suits the work I do. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
5.  My work is relevant to my goals. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
6.  My work challenges me enough. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
7.  My work makes good use of my skills. (Rating scale). Options:
    Strongly disagree, Disagree, Neither agree nor disagree, Agree,
    Strongly agree.
8.  My work is interesting. (Rating scale). Options: Strongly disagree,
    Disagree, Neither agree nor disagree, Agree, Strongly agree.

## Scales and scoring

| Scale | Items | Reversed | Score | Missing answers |
|----|----|----|----|----|
| How my work is organised (organisation) | org_1, org_2, org_3, org_4 | none | mean | all 4 items needed |
| The content of my work (content) | con_1, con_2, con_3, con_4 | none | mean | all 4 items needed |

**Table 2**  
*Scales and how they are scored* {.caption-top .table}

## Pre-declared analysis plan

### RQ 1: Is this data suitable for factor analysis?

**Planned decision rule:** Proceed when KMO is .60 or above and
Bartlett’s test has p \< .05.

**Method:** Factorability checks (KMO and Bartlett’s test)

**Variables:** My work is planned well in advance. (org_1); I know where
to find what I need to do my job. (org_2); My tasks are shared out
fairly in my team. (org_3); My workplace suits the work I do. (org_4);
My work is relevant to my goals. (con_1); My work challenges me enough.
(con_2); My work makes good use of my skills. (con_3); My work is
interesting. (con_4)

### RQ 2: What factor structure do the items form?

**Planned decision rule:** Retain the factors parallel analysis
supports, and read loadings of .40 or above.

**Method:** Exploratory factor analysis

**Variables:** My work is planned well in advance. (org_1); I know where
to find what I need to do my job. (org_2); My tasks are shared out
fairly in my team. (org_3); My workplace suits the work I do. (org_4);
My work is relevant to my goals. (con_1); My work challenges me enough.
(con_2); My work makes good use of my skills. (con_3); My work is
interesting. (con_4)

## Amendments

None. This is the questionnaire as first planned.

## References

- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.3) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
