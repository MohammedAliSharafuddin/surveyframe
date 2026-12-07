# Pre-analysis plan: Does content quality bring people back?

# Pre-analysis plan: Does content quality bring people back?

Author

Demo author

Rendered

7 December 2026

**Questionnaire:** Does content quality bring people back?

**Author:** Demo author

**Version:** 1.0.0

**Date:** 7 December 2026

**Questionnaire hash (SHA-256):**

`2f46579740798cf5d6cfe749243a24ab52197e17b526103160d48d74e088253c`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify or with read_sframe() in R.

## Study

**Purpose:** A measurement and structural model study: whether the
quality of a programme’s content builds satisfaction, and satisfaction
the intention to return. The CB-SEM, CFA and PLS-SEM parts give syntax
to fit in lavaan and seminr; the mediation and moderation are estimated
directly.

**Research problem:** A provider believes content quality drives return
intention through satisfaction, and needs the measurement and the
structural paths tested together.

| Objective | Research questions |
|----|----|
| O1: Specify the measurement model for the 3 constructs. | RQ 1: What lavaan syntax does this model generate? RQ 2: What seminr syntax would estimate the model by PLS? RQ 4: What CFA syntax does the measurement model generate? |
| O2: Estimate the paths from content quality through satisfaction to intention. | RQ 3: Does satisfaction carry content quality through to intention? |
| O3: Test whether satisfaction changes the effect of content quality on intention. | RQ 5: Does satisfaction change how much content quality matters to intention? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Attendees of a professional programme

**Sampling method:** convenience

**Planned sample size:** 150

## Participant information

**Welcome title:** Does content quality bring people back?

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  The sessions were relevant. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
2.  The material went deep enough. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
3.  The speakers knew their subject. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
4.  I was satisfied with the event. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
5.  The event met my expectations. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
6.  It was a good use of my time. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.
7.  I will attend next year. (Rating scale). Options: Strongly disagree,
    Disagree, Neither agree nor disagree, Agree, Strongly agree.
8.  I would recommend it to a colleague. (Rating scale). Options:
    Strongly disagree, Disagree, Neither agree nor disagree, Agree,
    Strongly agree.
9.  I would pay to attend again. (Rating scale). Options: Strongly
    disagree, Disagree, Neither agree nor disagree, Agree, Strongly
    agree.

## Scales and scoring

| Scale | Items | Reversed | Score | Missing answers |
|----|----|----|----|----|
| Content quality (content_quality) | cq_1, cq_2, cq_3 | none | mean | all 3 items needed |
| Satisfaction (satisfaction) | sa_1, sa_2, sa_3 | none | mean | all 3 items needed |
| Intention to return (intention) | it_1, it_2, it_3 | none | mean | all 3 items needed |

**Table 2**  
*Scales and how they are scored* {.caption-top .table}

## Pre-declared analysis plan

### RQ 1: What lavaan syntax does this model generate?

**Null hypothesis (H0):** The declared model reproduces the observed
covariances.

**Alternative hypothesis (H1):** The declared model does not reproduce
the observed covariances.

**Planned decision rule:** Judge the model’s fit as acceptable when CFI
is .95 or above and RMSEA is .06 or below.

**Method:** Structural equation model (lavaan syntax)

**Model:** Content quality to intention (covariance-based SEM).
Constructs: content_quality: cq_1, cq_2, cq_3; satisfaction: sa_1, sa_2,
sa_3; intention: it_1, it_2, it_3. Paths: content_quality -\>
satisfaction, satisfaction -\> intention, content_quality -\> intention.

**Significance level:** alpha = .05, the package default

### RQ 2: What seminr syntax would estimate the model by PLS?

**Method:** PLS structural equation model (seminr syntax)

**Model:** The same paths, as PLS-SEM syntax (PLS-SEM). Constructs:
content_quality: cq_1, cq_2, cq_3; satisfaction: sa_1, sa_2, sa_3;
intention: it_1, it_2, it_3. Paths: content_quality -\> satisfaction,
satisfaction -\> intention, content_quality -\> intention.

### RQ 3: Does satisfaction carry content quality through to intention?

**Null hypothesis (H0):** Satisfaction does not carry the effect of
content quality to intention.

**Alternative hypothesis (H1):** Satisfaction carries part of the effect
of content quality to intention.

**Planned decision rule:** Treat the indirect effect as present when its
95% bootstrap confidence interval excludes 0.

**Method:** Mediation analysis

**Variables:** Content quality (content_quality); Satisfaction
(satisfaction); Intention to return (intention)

**Significance level:** alpha = .05, the package default

### RQ 4: What CFA syntax does the measurement model generate?

**Method:** Confirmatory factor analysis (lavaan syntax)

**Model:** Measurement model only (confirmatory factor analysis).
Constructs: content_quality: cq_1, cq_2, cq_3; satisfaction: sa_1, sa_2,
sa_3; intention: it_1, it_2, it_3.

### RQ 5: Does satisfaction change how much content quality matters to intention?

**Null hypothesis (H0):** The effect of content quality on intention
does not depend on satisfaction.

**Alternative hypothesis (H1):** The effect of content quality on
intention depends on satisfaction.

**Planned decision rule:** Reject H0 if p \< .05, and report the effect
size with its 95% confidence interval.

**Method:** Moderation analysis

**Variables:** Content quality (content_quality); Satisfaction
(satisfaction); Intention to return (intention)

**Significance level:** alpha = .05, the package default

**Method reference:** (Aiken & West, 1991)

## Models

- Content quality to intention (covariance-based SEM). Constructs:
  content_quality: cq_1, cq_2, cq_3; satisfaction: sa_1, sa_2, sa_3;
  intention: it_1, it_2, it_3. Paths: content_quality -\> satisfaction,
  satisfaction -\> intention, content_quality -\> intention.
- The same paths, as PLS-SEM syntax (PLS-SEM). Constructs:
  content_quality: cq_1, cq_2, cq_3; satisfaction: sa_1, sa_2, sa_3;
  intention: it_1, it_2, it_3. Paths: content_quality -\> satisfaction,
  satisfaction -\> intention, content_quality -\> intention.
- Measurement model only (confirmatory factor analysis). Constructs:
  content_quality: cq_1, cq_2, cq_3; satisfaction: sa_1, sa_2, sa_3;
  intention: it_1, it_2, it_3.

## Amendments

None. This is the questionnaire as first planned.

## References

- Aiken, L. S., & West, S. G. (1991). *Multiple regression: Testing and
  interpreting interactions*. SAGE.
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.3) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
