# Pre-analysis plan: Will they come back?

# Pre-analysis plan: Will they come back?

Author

Demo author

Rendered

18 December 2026

**Questionnaire:** Will they come back?

**Author:** Demo author

**Version:** 1.0.0

**Date:** 18 December 2026

**Questionnaire hash (SHA-256):**

`86076e2fa86484e41d4b012f87709fcb46423797eebac162c2a43585c52ed09a`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify/ or with read_sframe() in R.

## Study

**Purpose:** A customer return-intention study: whether more use of a
service predicts that customers return, how satisfied they are and which
offer they prefer.

**Research problem:** A training provider wants to know whether
customers who use its services more are the ones who come back.

| Objective | Research questions |
|----|----|
| O1: Test whether use predicts returning. | RQ 1: Does using the service more predict returning? |
| O2: Test whether use predicts satisfaction. | RQ 2: Does using the service more predict a higher satisfaction rating? |
| O3: Test whether use predicts the offer a customer prefers. | RQ 3: Does using the service more predict which offer a customer values most? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Customers of a training provider who used its services
in the last 12 months

**Sampling method:** simple random

**Planned sample size:** 150

## Participant information

**Welcome title:** Will they come back?

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  How many times did you use the service in the last 12 months?
    (`sessions_attended`, Number, required). Accepted values 0 to 52.

2.  Will you use the service again in the next 12 months?
    (`will_return`, Single choice, required)

    - No
    - Yes

3.  I was satisfied with the service. (`satisfaction`, Rating scale,
    required)

    - Strongly disagree
    - Disagree
    - Neither agree nor disagree
    - Agree
    - Strongly agree

4.  Which of our offers do you value most? (`preferred_session_type`,
    Single choice, required)

    - Workshops
    - Keynotes
    - Panel discussions

## Scales and scoring

The questionnaire has no scales.

## Pre-declared analysis plan

### RQ 1: Does using the service more predict returning?

**Null hypothesis (H0):** Use does not change the odds of returning.

**Alternative hypothesis (H1):** Use changes the odds of returning.

**Planned decision rule:** Reject H0 if p \< .05 for the use
coefficient, and report its odds ratio with a 95% confidence interval.

**Method:** Binary logistic regression

**Variables:** How many times did you use the service in the last 12
months? (sessions_attended); Will you use the service again in the next
12 months? (will_return)

**Significance level:** alpha = .05, the package default

**Method reference:** (Hosmer et al., 2013)

### RQ 2: Does using the service more predict a higher satisfaction rating?

**Null hypothesis (H0):** Use does not change the odds of a higher
satisfaction rating.

**Alternative hypothesis (H1):** Use changes the odds of a higher
satisfaction rating.

**Planned decision rule:** Reject H0 if p \< .05 for the use
coefficient, and report its odds ratio with a 95% confidence interval.

**Method:** Ordinal logistic regression

**Variables:** How many times did you use the service in the last 12
months? (sessions_attended); I was satisfied with the service.
(satisfaction)

**Significance level:** alpha = .05, the package default

**Method reference:** (Hosmer et al., 2013)

### RQ 3: Does using the service more predict which offer a customer values most?

**Null hypothesis (H0):** Use does not change which offer is preferred.

**Alternative hypothesis (H1):** Use changes which offer is preferred.

**Planned decision rule:** Reject H0 if the likelihood-ratio test of use
has p \< .05.

**Method:** Multinomial logistic regression

**Variables:** How many times did you use the service in the last 12
months? (sessions_attended); Which of our offers do you value most?
(preferred_session_type)

**Significance level:** alpha = .05, the package default

**Method reference:** (Hosmer et al., 2013)

## Amendments

None. This is the questionnaire as first planned.

## References

- Hosmer, D. W., Lemeshow, S., & Sturdivant, R. X. (2013). *Applied
  logistic regression* (3rd ed.). Wiley.
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
