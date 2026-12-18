# Pre-analysis plan: Choosing next year’s venue

# Pre-analysis plan: Choosing next year’s venue

Author

Demo author

Rendered

18 December 2026

**Questionnaire:** Choosing next year’s venue

**Author:** Demo author

**Version:** 1.0.0

**Date:** 18 December 2026

**Questionnaire hash (SHA-256):**

`429b0a83758576eac2f26a7802628821e9933cc75c916b0752c4f1ef757243ae`

This plan was written by Demo author using surveyframe (Sharafuddin,
2026) in R (R Core Team, 2026). It describes the questionnaire file with
the SHA-256 hash above: a .sframe file with this hash holds exactly
these questions, scales and planned analyses, and can be checked at
https://surveyframe.org/verify/ or with read_sframe() in R.

## Study

**Purpose:** A decision study choosing next year’s venue from candidate
venues, weighting the criteria by 3 methods and ranking the venues by 7.

**Research problem:** The organising committee must choose a venue on 4
criteria at once and needs a defensible ranking in place of a vote.

| Objective | Research questions |
|----|----|
| O1: Weight the decision criteria. | RQ 1: What weight does each criterion carry? RQ 2: What weight does each criterion carry when network dependence is allowed? RQ 3: Which criteria drive the others? |
| O2: Rank the venues by each of 7 methods. | RQ 4: Which venue ranks best overall? RQ 5: Which venue ranks highest by compromise ranking? RQ 6: Which venue ranks highest by ratio analysis? RQ 7: Which venue ranks highest by simple multi-attribute rating? RQ 8: Which venue ranks highest by weighted aggregated sum product? RQ 9: Which venue ranks highest by outranking flows? RQ 10: Which venue ranks highest by outranking with thresholds? |

**Table 1**  
*Objectives and the research questions that serve them* {.caption-top
.table}

**Population:** Members of the organising committee

**Sampling method:** purposive

**Planned sample size:** 12

## Participant information

**Welcome title:** Choosing next year’s venue

**Introduction:** Thank you for taking part. This survey takes a few
minutes.

**Consent (required to start):** I agree to take part, and for my
answers to be used for this study.

**Thank-you message:** Thank you for completing this survey.

## The questionnaire

The questions in the order respondents see them.

1.  Compare the importance of each pair of criteria (`crit_pairs`,
    Pairwise comparison, required)

2.  Divide 100 points across the criteria (`crit_points`, Criteria
    weights, required)

3.  How strongly does each criterion influence the others?
    (`crit_influence`, Pairwise comparison, required)

## Scales and scoring

The questionnaire has no scales.

## Pre-declared analysis plan

### RQ 1: What weight does each criterion carry?

**Planned decision rule:** Accept the pairwise judgements when the
consistency ratio is below .10.

**Method:** Analytic hierarchy process (AHP)

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Note:** The pairwise item compares 4 criteria. A consistency ratio can
be computed for up to 10 criteria, where the random index table ends
(Saaty, 1987, p. 171), and Saaty advises comparing fewer than 10
elements, so that each priority stays above about 10% and small errors
in the judgements do not change the order (Saaty, 1987, p. 172).

**Method references:** (Saaty, 1980; Saaty, 1987)

### RQ 2: What weight does each criterion carry when network dependence is allowed?

**Method:** Analytic network process (ANP)

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Method reference:** (Saaty, 1996)

### RQ 3: Which criteria drive the others?

**Method:** DEMATEL

**Variables:** How strongly does each criterion influence the others?
(crit_influence)

**Method references:** (Gabus & Fontela, 1972; Li & Tzeng, 2009; Si et
al., 2018)

### RQ 4: Which venue ranks best overall?

**Method:** TOPSIS

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Method reference:** (Hwang & Yoon, 1981)

### RQ 5: Which venue ranks highest by compromise ranking?

**Method:** VIKOR

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Method reference:** (Opricovic & Tzeng, 2004)

### RQ 6: Which venue ranks highest by ratio analysis?

**Method:** MOORA

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Method reference:** (Brauers & Zavadskas, 2006)

### RQ 7: Which venue ranks highest by simple multi-attribute rating?

**Method:** SMART

**Variables:** Divide 100 points across the criteria (crit_points)

**Method reference:** (Edwards, 1977)

### RQ 8: Which venue ranks highest by weighted aggregated sum product?

**Method:** WASPAS

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Method reference:** (Zavadskas et al., 2012)

### RQ 9: Which venue ranks highest by outranking flows?

**Method:** PROMETHEE II

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Method reference:** (Brans & Vincke, 1985)

### RQ 10: Which venue ranks highest by outranking with thresholds?

**Method:** ELECTRE I

**Variables:** Compare the importance of each pair of criteria
(crit_pairs)

**Method reference:** (Roy, 1968)

## Amendments

None. This is the questionnaire as first planned.

## References

- Brans, J. P., & Vincke, Ph. (1985). A preference ranking organisation
  method (The PROMETHEE method for multiple criteria decision-making).
  *Management Science*, *31*(6), 647–656.
  https://doi.org/10.1287/mnsc.31.6.647
- Brauers, W. K. M., & Zavadskas, E. K. (2006). The MOORA method and its
  application to privatization in a transition economy. *Control and
  Cybernetics*, *35*(2), 445–469.
- Edwards, W. (1977). How to use multiattribute utility measurement for
  social decisionmaking. *IEEE Transactions on Systems, Man, and
  Cybernetics*, *7*(5), 326–340.
  https://doi.org/10.1109/TSMC.1977.4309720
- Gabus, A., & Fontela, E. (1972). *World problems, an invitation to
  further thought within the framework of DEMATEL*. Battelle Geneva
  Research Centre.
- Hwang, C.-L., & Yoon, K. (1981). *Multiple attribute decision making:
  Methods and applications*. Springer.
- Li, C.-W., & Tzeng, G.-H. (2009). Identification of a threshold value
  for the DEMATEL method using the maximum mean de-entropy algorithm to
  find critical services provided by a semiconductor intellectual
  property mall. *Expert Systems with Applications*, *36*(6), 9891–9898.
  https://doi.org/10.1016/j.eswa.2009.01.073
- Opricovic, S., & Tzeng, G.-H. (2004). Compromise solution by MCDM
  methods: A comparative analysis of VIKOR and TOPSIS. *European Journal
  of Operational Research*, *156*(2), 445–455.
  https://doi.org/10.1016/S0377-2217(03)00020-1
- R Core Team. (2026). *R: A language and environment for statistical
  computing*. R Foundation for Statistical Computing.
- Roy, B. (1968). Classement et choix en presence de points de vue
  multiples (la methode ELECTRE). *Revue Francaise d’Informatique et de
  Recherche Operationnelle*, *2*(1), 57–75.
  https://www.numdam.org/item/RO_1968\_\_2_1_57_0/
- Saaty, R. W. (1987). The analytic hierarchy process: What it is and
  how it is used. *Mathematical Modelling*, *9*(3-5), 161–176.
  https://doi.org/10.1016/0270-0255(87)90473-8
- Saaty, T. L. (1980). *The analytic hierarchy process*. McGraw-Hill.
- Saaty, T. L. (1996). *Decision making with dependence and feedback:
  The analytic network process*. RWS Publications.
- Sharafuddin, M. A. (2026). *surveyframe: Design, Plan, Seal and Report
  Questionnaire Studies* (Version 0.4.4) \[Computer software\].
  https://doi.org/10.32614/CRAN.package.surveyframe
- Si, S.-L., You, X.-Y., Liu, H.-C., & Zhang, P. (2018). DEMATEL
  technique: A systematic review of the state-of-the-art literature on
  methodologies and applications. *Mathematical Problems in
  Engineering*, *2018*, 3696457. https://doi.org/10.1155/2018/3696457
- Zavadskas, E. K., Turskis, Z., Antucheviciene, J., & Zakarevicius, A.
  (2012). Optimization of weighted aggregated sum product assessment.
  *Elektronika ir Elektrotechnika*, *122*(6), 3–6.
  https://doi.org/10.5755/j01.eee.122.6.1810
