# Choose between options

[Documentation](https://surveyframe.org/articles/docs.md) /
[Methods](https://surveyframe.org/articles/docs.html#methods)

These methods weigh each criterion and rank the options.

**Assumptions:** use consistent pairwise judgements, with a consistency
ratio below .10, and give each option a performance score on each
criterion.

In SurveyStudio, open **Plan** on the Design screen, add a research
question and choose the method. Set the criteria weight or pairwise
comparison question for the weights, and each option’s score on each
criterion for the ranking. Declare the hypotheses and the decision rule
before collecting responses.

## Analytic hierarchy process (AHP)

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
Analytic hierarchy process (AHP) research question, from the mcdm_choice
demo.](../../../docs/methods/ahp.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
Analytic hierarchy process (AHP) research question, from the
`mcdm_choice` demo.

In the pre-analysis plan:

> **RQ1:** What weight does each criterion carry? **Planned decision
> rule:** Accept the pairwise judgements when the consistency ratio is
> below .10.

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

AHP’s weights are the principal eigenvector of the judgement matrix (T.
L. Saaty, 1980). Its consistency ratio divides the consistency index by
the random index for n criteria: 0.58, 0.90, 1.12, 1.24, 1.32, 1.41,
1.45 and 1.49 for n = 3 to 10, the values R. W. Saaty (1987, p. 171)
gives from 500 random reciprocal matrices. Other software, ahpsurvey
among them, uses its own simulated random index values, so ratios can
differ by a few per cent. A ratio below 0.10 passes, and a ratio of 0.10
or more is flagged as inconsistent, since R. W. Saaty (1987, p. 171)
asks for the judgements to be revised when the ratio is not less than
0.10. On pp. 165 and 172 the same paper describes 0.10 as a tolerance,
so a ratio just above it is a prompt to look at the judgements again.
`cr_filter = TRUE` keeps the matrices below 0.10. AHP compares at most
10 criteria: R. W. Saaty (1987, p. 172) keeps the elements compared
below 10, so that each priority stays above about 10 per cent, and the
random index table ends at 10. SurveyBuilder, Studio and
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
refuse an 11th criterion in an item and say why, and warn about a
research question that brings more than 10 in its options. If a matrix
with more reaches the runner, the weights are reported with the
consistency ratio not available and a note.

References: Saaty, T. L. (1980). *The analytic hierarchy process*.
McGraw-Hill. Saaty, R. W. (1987). The analytic hierarchy process: What
it is and how it is used. *Mathematical Modelling*, *9*(3-5), 161-176.
<https://doi.org/10.1016/0270-0255(87)90473-8>

## Analytic network process (ANP)

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
Analytic network process (ANP) research question, from the mcdm_choice
demo.](../../../docs/methods/anp.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
Analytic network process (ANP) research question, from the `mcdm_choice`
demo.

In the pre-analysis plan:

> **RQ2:** What weight does each criterion carry when network dependence
> is allowed?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

ANP normalises each column of the supermatrix to sum to 1 and takes its
limit (Saaty, 1996), by power iteration when the network is primitive
and as the stationary eigenvector when it is periodic. A reducible
network is refused, since its limit depends on where it starts. That
includes a hierarchy written as a supermatrix, with a goal node and
alternatives that feed nothing back: a plain hierarchy goes to AHP.

References: Saaty, T. L. (1996). *Decision making with dependence and
feedback: The analytic network process*. RWS Publications.

## DEMATEL

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
DEMATEL research question, from the mcdm_choice
demo.](../../../docs/methods/dematel.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
DEMATEL research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ3:** Which criteria drive the others?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

References: Gabus, A., & Fontela, E. (1972). *World problems, an
invitation to further thought within the framework of DEMATEL*. Battelle
Geneva Research Centre. Si, S.-L., You, X.-Y., Liu, H.-C., & Zhang, P.
(2018). DEMATEL technique: A systematic review of the state-of-the-art
literature on methodologies and applications. *Mathematical Problems in
Engineering*, *2018*, 3696457. <https://doi.org/10.1155/2018/3696457>

## TOPSIS

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
TOPSIS research question, from the mcdm_choice
demo.](../../../docs/methods/topsis.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
TOPSIS research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ4:** Which venue ranks best overall?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

TOPSIS normalises each criterion by its vector (Euclidean) norm, weights
it, and ranks the alternatives by their relative closeness to the ideal
point (Hwang & Yoon, 1981).

References: Hwang, C.-L., & Yoon, K. (1981). *Multiple attribute
decision making: Methods and applications*. Springer.

## VIKOR

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
VIKOR research question, from the mcdm_choice
demo.](../../../docs/methods/vikor.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
VIKOR research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ5:** Which venue ranks highest by compromise ranking?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

VIKOR ranks by Q, which blends group utility S and individual regret R
with v = 0.5 by default, and checks Opricovic and Tzeng’s (2004) 2
acceptance conditions: acceptable advantage and acceptable stability. A
lower Q ranks higher.

References: Opricovic, S., & Tzeng, G.-H. (2004). Compromise solution by
MCDM methods: A comparative analysis of VIKOR and TOPSIS. *European
Journal of Operational Research*, *156*(2), 445-455.
<https://doi.org/10.1016/S0377-2217(03)00020-1>

## MOORA

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
MOORA research question, from the mcdm_choice
demo.](../../../docs/methods/moora.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
MOORA research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ6:** Which venue ranks highest by ratio analysis?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

MOORA’s ranking is the ratio system: each criterion divided by its
vector norm and weighted, benefit criteria summed and cost criteria
subtracted (Brauers & Zavadskas, 2006). The reference point method, on
the same weighted matrix, is reported beside it as a check.

References: Brauers, W. K. M., & Zavadskas, E. K. (2006). The MOORA
method and its application to privatization in a transition economy.
*Control and Cybernetics*, *35*(2), 445-469.

## SMART

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
SMART research question, from the mcdm_choice
demo.](../../../docs/methods/smart.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
SMART research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ7:** Which venue ranks highest by simple multi-attribute rating?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

SMART scores each criterion with a linear min-max value function, 0 for
the worst and 1 for the best alternative (a criterion on which all
alternatives are equal scores 1), and sums the weighted values (Edwards,
1977).

References: Edwards, W. (1977). How to use multiattribute utility
measurement for social decisionmaking. *IEEE Transactions on Systems,
Man, and Cybernetics*, *7*(5), 326-340.
<https://doi.org/10.1109/TSMC.1977.4309720>

## WASPAS

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
WASPAS research question, from the mcdm_choice
demo.](../../../docs/methods/waspas.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
WASPAS research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ8:** Which venue ranks highest by weighted aggregated sum product?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

WASPAS normalises a benefit criterion as x / max and a cost criterion as
min / x, then blends the weighted sum and the weighted product with
lambda = 0.5 by default (Zavadskas et al., 2012).

References: Zavadskas, E. K., Turskis, Z., Antucheviciene, J., &
Zakarevicius, A. (2012). Optimization of weighted aggregated sum product
assessment. *Elektronika ir Elektrotechnika*, *122*(6), 3-6.
<https://doi.org/10.5755/j01.eee.122.6.1810>

## PROMETHEE

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
PROMETHEE research question, from the mcdm_choice
demo.](../../../docs/methods/promethee.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
PROMETHEE research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ9:** Which venue ranks highest by outranking flows?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

PROMETHEE II uses the usual preference function (type I) by default. The
linear function is type III with a preference threshold alone and type V
with an indifference threshold as well, and the level function is type
IV, which gives 1/2 at a gap equal to the preference threshold (Brans &
Vincke, 1985). Both need thresholds declared for every criterion:
surveyframe does not derive them from the data.

References: Brans, J. P., & Vincke, Ph. (1985). A preference ranking
organisation method (The PROMETHEE method for multiple criteria
decision-making). *Management Science*, *31*(6), 647-656.
<https://doi.org/10.1287/mnsc.31.6.647>

## ELECTRE

![SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
ELECTRE research question, from the mcdm_choice
demo.](../../../docs/methods/electre.png)

SurveyStudio’s Plan screen with the Edit Analysis Plan dialog for a
ELECTRE research question, from the `mcdm_choice` demo.

In the pre-analysis plan:

> **RQ10:** Which venue ranks highest by outranking with thresholds?

In the report: the APA 7 sentence and a table, with a chart where the
method has one, each titled with the research question.

ELECTRE I divides each criterion’s largest gap in the discordance index
by that criterion’s observed range across the alternatives, a common
generalisation of Roy (1968) for criteria on different scales. Roy
divides by the extent of the scale, one common value. With the range
rule, adding or removing an alternative can change the discordance
between 2 others. Set `discordance_scale = "scale"` in the plan options
for Roy’s rule, with `scale_extent` (1 number, or 1 per criterion) or,
for rated criteria, each matrix item’s declared scale. 2 alternatives
with identical scores outrank each other, so they form a cycle and no
kernel is reported. Roy (1968, p. 72) contracts such circuits into 1
node first, which surveyframe does not.

References: Roy, B. (1968). Classement et choix en presence de points de
vue multiples (la methode ELECTRE). *Revue Francaise d’Informatique et
de Recherche Operationnelle*, *2*(1), 57-75.
<https://www.numdam.org/item/RO_1968__2_1_57_0/>
