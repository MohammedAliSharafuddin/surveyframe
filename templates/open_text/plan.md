# Pre-analysis plan: What worked, and what to change

# Pre-analysis plan: What worked, and what to change

Author

Demo author

Rendered

18 December 2026

**Questionnaire:** What worked, and what to change

**Author:** Demo author

**Version:** 1.0.0

**Date:** 18 December 2026

**Questionnaire hash (SHA-256):**

`658aeaf5fa9c6f6cd574a2c67b6225549a69354d8cc99b8db5557efdd359bd47`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify/ or with read_sframe() in R.

## Study

**Purpose:** An open-ended feedback study: what attendees say worked and
what to change, analysed as text.

**Research problem:** Rating questions tell organisers how much
attendees liked the event, not why. The open answers hold the reasons.

| Objective | Research questions |
|----|----|
| O1: Describe what attendees wrote about what worked and what to change. | RQ 1: Which words come up most often? RQ 2: Which pairs of words appear most often? RQ 3: How is a key word actually used? RQ 4: Which words appear together? RQ 6: Which words cluster together? RQ 7: Is the tone positive or negative? RQ 8: What does a document-feature matrix show? RQ 9: What topics are people writing about? RQ 10: What topics appear according to a structural topic model? |
| O2: Compare what in-person and online attendees write. | RQ 5: Do in-person and online attendees say different things? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Attendees of a hybrid conference

**Sampling method:** convenience

**Planned sample size:** 80

## Participant information

**Welcome title:** What worked, and what to change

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

2.  What worked well? (`what_worked`, Long text)

3.  What should we change? (`what_to_improve`, Long text)

## Scales and scoring

The questionnaire has no scales.

## Pre-declared analysis plan

### RQ 1: Which words come up most often?

**Method:** Word frequencies

**Variables:** What worked well? (what_worked)

### RQ 2: Which pairs of words appear most often?

**Method:** Phrase frequencies

**Variables:** What worked well? (what_worked)

### RQ 3: How is a key word actually used?

**Method:** Words in context

**Variables:** What worked well? (what_worked)

### RQ 4: Which words appear together?

**Method:** Word co-occurrence

**Variables:** What worked well? (what_worked)

### RQ 5: Do in-person and online attendees say different things?

**Method:** Word frequencies

**Variables:** What should we change? (what_to_improve); How did you
attend? (format)

### RQ 6: Which words cluster together?

**Method:** Word co-occurrence network

**Variables:** What worked well? (what_worked)

**Method references:** (Blondel et al., 2008; Fruchterman & Reingold,
1991)

### RQ 7: Is the tone positive or negative?

**Method:** Sentiment analysis

**Variables:** What should we change? (what_to_improve)

**Method reference:** (Hu & Liu, 2004)

### RQ 8: What does a document-feature matrix show?

**Method:** Document-feature matrix

**Variables:** What worked well? (what_worked)

### RQ 9: What topics are people writing about?

**Method:** Topic model (LDA)

**Variables:** What should we change? (what_to_improve)

### RQ 10: What topics appear according to a structural topic model?

**Method:** Structural topic model

**Variables:** What should we change? (what_to_improve)

## Amendments

None. This is the questionnaire as first planned.

## References

- Blondel, V. D., Guillaume, J.-L., Lambiotte, R., & Lefebvre, E.
  (2008). Fast unfolding of communities in large networks. *Journal of
  Statistical Mechanics: Theory and Experiment*, *2008*(10), P10008.
  https://doi.org/10.1088/1742-5468/2008/10/P10008
- Fruchterman, T. M. J., & Reingold, E. M. (1991). Graph drawing by
  force-directed placement. *Software: Practice and Experience*,
  *21*(11), 1129–1164. https://doi.org/10.1002/spe.4380211102
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Reference ‘hu_2004’ (type paper-conference) could not be formatted.
  Add its details, or cite it as written.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
