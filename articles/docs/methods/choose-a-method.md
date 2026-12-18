# Which statistical test should I use?

[Documentation](https://surveyframe.org/articles/docs.md) /
[Methods](https://surveyframe.org/articles/docs.html#methods) / Which
statistical test should I use?

**Which statistical test should I use?** It depends on 3 things: what
the research question asks (a difference, a relationship, a prediction
or a measurement), the level of measurement of the answers (scale,
ordinal or nominal), and the design (related or independent samples).
For example, 2 independent groups compared on a roughly normal scale
score with at least 30 per group call for an independent t test, and the
same groups compared on a single Likert item call for a Mann-Whitney U
test.

**Roughly normal, at least 30 per group?** That is the condition a t
test, an ANOVA or Pearson’s r relies on. You answer it before collecting
data, from what you expect, and surveyframe checks it when the responses
arrive and names any check that fails. A plan can declare the
alternative on the chart’s No arrow, which is then reported instead,
with the planned result beside it.

![The first question: what the research question asks, which leads to 1
of the 8 charts.](../../../docs/methods/choose-start.svg)

## Which test compares groups or conditions?

![By the kind of answer the outcome gives (its level of measurement),
then related or independent samples, then the test. A third group or
condition leads to the test below each two-sample test. A score from 2
or more items leads to the Measurement chart first, to check its
reliability.](../../../docs/methods/choose-difference.svg)

| Your answers | Test |
|----|----|
| Scale → Yes, n ≥ 30 → Related samples | [Paired t test](https://surveyframe.org/articles/tests/paired-samples-t-test.md) |
| Scale → Yes, n ≥ 30 → Related samples → 3 or more conditions | [Repeated-measures ANOVA](https://surveyframe.org/articles/tests/repeated-measures-anova.md) |
| Scale → Yes, n ≥ 30 → Independent samples | [Independent t test](https://surveyframe.org/articles/tests/independent-samples-t-test.md) |
| Scale → Yes, n ≥ 30 → Independent samples → 3 or more groups | [One-way ANOVA](https://surveyframe.org/articles/tests/one-way-anova.md) |
| Scale → Yes, n ≥ 30 → Independent samples → 3 or more groups → 2 factors | [Two-way ANOVA](https://surveyframe.org/articles/tests/two-way-anova.md) |
| Scale → Yes, n ≥ 30 → Independent samples → 3 or more groups → Covariate | [ANCOVA](https://surveyframe.org/articles/tests/ancova.md) |
| Ordinal, or Scale with No, or n \< 30 → Related samples | [Wilcoxon signed-rank](https://surveyframe.org/articles/tests/wilcoxon-signed-rank-test.md) |
| Ordinal, or Scale with No, or n \< 30 → Related samples → 3 or more conditions | [Friedman](https://surveyframe.org/articles/tests/friedman-test.md) |
| Ordinal, or Scale with No, or n \< 30 → Independent samples | [Mann-Whitney U](https://surveyframe.org/articles/tests/mann-whitney-u-test.md) |
| Ordinal, or Scale with No, or n \< 30 → Independent samples → 3 or more groups | [Kruskal-Wallis](https://surveyframe.org/articles/tests/kruskal-wallis-test.md) |
| Nominal → Related samples | [McNemar](https://surveyframe.org/articles/tests/mcnemar-test.md) |
| Nominal → Related samples → 3 or more conditions | [Cochran’s Q](https://surveyframe.org/articles/tests/cochrans-q-test.md) |
| Nominal → Independent samples | [Chi-squared](https://surveyframe.org/articles/tests/chi-squared-test.md) |
| Nominal → Independent samples → Yes, expected count below 5 | [Fisher’s exact](https://surveyframe.org/articles/tests/fishers-exact-test.md) |

## Which test measures a relationship?

![By level of measurement: scale variables that are linear and normal go
to Pearson correlation, otherwise to Spearman. Nominal variables go to
the chi-squared test. A grouping variable with a score leads to the
Difference chart.](../../../docs/methods/choose-relationship.svg)

| Your answers | Test |
|----|----|
| Scale → Yes, n ≥ 30 | [Pearson correlation](https://surveyframe.org/articles/tests/pearson-correlation.md) |
| Scale → Yes, n ≥ 30 → Controlling for a third variable | [Partial correlation](https://surveyframe.org/articles/tests/partial-correlation.md) |
| Ordinal, or Scale with No, or n \< 30 | [Spearman correlation](https://surveyframe.org/articles/tests/spearman-correlation.md) |
| Ordinal, or Scale with No, or n \< 30 → Small n or ties | [Kendall’s tau](https://surveyframe.org/articles/tests/kendalls-tau.md) |
| Nominal | [Chi-squared](https://surveyframe.org/articles/tests/chi-squared-test.md) |
| Nominal → Yes, expected count below 5 | [Fisher’s exact](https://surveyframe.org/articles/tests/fishers-exact-test.md) |

## Which model predicts an outcome?

![One outcome: its level of measurement picks the regression model. A
third variable that changes an effect is a moderator. One that carries
it is a mediator. Panel waves or nested respondents need a mixed-effects
model, which surveyframe does not
run.](../../../docs/methods/choose-prediction.svg)

| Your answers | Test |
|----|----|
| 1 outcome → Scale | [Linear regression](https://surveyframe.org/articles/tests/linear-regression.md) |
| 1 outcome → Binary → No | [Binary logistic](https://surveyframe.org/articles/tests/binary-logistic-regression.md) |
| 1 outcome → Binary → Yes | [Firth logistic](https://surveyframe.org/articles/tests/firth-logistic-regression.md) |
| 1 outcome → Ordinal | [Ordinal logistic](https://surveyframe.org/articles/tests/ordinal-logistic-regression.md) |
| 1 outcome → Nominal | [Multinomial logistic](https://surveyframe.org/articles/tests/multinomial-logistic-regression.md) |
| Third variable → Moderator | [Moderation](https://surveyframe.org/articles/tests/moderation-analysis.md) |
| Third variable → Mediator | [Mediation](https://surveyframe.org/articles/tests/mediation-analysis.md) |

## How do I check a scale or a measurement model?

![Internal consistency with alpha, omega and item diagnostics. An
exploratory structure goes to the sampling adequacy check, then
exploratory factor analysis. A confirmatory structure goes to CFA,
CB-SEM or PLS-SEM syntax.](../../../docs/methods/choose-measurement.svg)

| Your answers | Test |
|----|----|
| Internal consistency | [Cronbach’s alpha](https://surveyframe.org/articles/tests/cronbachs-alpha.md) |
| Internal consistency | [McDonald’s omega](https://surveyframe.org/articles/tests/mcdonalds-omega.md) |
| Internal consistency | [Item diagnostics](https://surveyframe.org/articles/tests/item-analysis.md) |
| Exploratory | [Sampling adequacy (KMO, Bartlett)](https://surveyframe.org/articles/tests/kmo-and-bartletts-test.md) |
| Exploratory → Then | [Exploratory factor analysis](https://surveyframe.org/articles/tests/exploratory-factor-analysis.md) |
| Confirmatory → No | [CFA syntax](https://surveyframe.org/articles/tests/confirmatory-factor-analysis.md) |
| Confirmatory → Yes | [CB-SEM syntax](https://surveyframe.org/articles/tests/structural-equation-modelling.md) |
| Confirmatory → Yes, predictive | [PLS-SEM syntax](https://surveyframe.org/articles/tests/pls-sem.md) |

## How do I describe the data first?

![Univariate: nominal or ordinal variables go to a frequency table,
scale variables to descriptives. A multi-item scale goes to scale
descriptives, 2 nominal variables to a cross-tab, and data screening to
missing values and the quality
report.](../../../docs/methods/choose-describe.svg)

| Your answers | Test |
|----|----|
| Univariate → Nominal or ordinal | [Frequency table](https://surveyframe.org/articles/tests/frequency-table.md) |
| Univariate → Scale | [Descriptives](https://surveyframe.org/articles/tests/descriptive-statistics.md) |
| Multi-item scale | [Scale descriptives](https://surveyframe.org/articles/tests/scale-descriptives.md) |
| Bivariate nominal | [Cross-tab](https://surveyframe.org/articles/tests/cross-tabulation.md) |
| Data screening | [Missing values](https://surveyframe.org/articles/tests/missing-data-analysis.md) |
| Data screening | [Quality report](https://surveyframe.org/articles/tests/data-quality-checks.md) |

## How do I weight decision criteria?

![Pairwise comparison of criteria goes to AHP, or to ANP when the
criteria are interdependent. Causal relations among criteria go to
DEMATEL.](../../../docs/methods/choose-weights.svg)

| Your answers | Test |
|----|----|
| Pairwise comparison → No | [AHP](https://surveyframe.org/articles/tests/analytic-hierarchy-process.md) |
| Pairwise comparison → Yes | [ANP](https://surveyframe.org/articles/tests/analytic-network-process.md) |
| Causal relations among criteria | [DEMATEL](https://surveyframe.org/articles/tests/dematel.md) |

## How do I rank alternatives?

![Compensatory methods: weighted scoring (SMART, WASPAS), distance to a
reference (TOPSIS, VIKOR) or a ratio system (MOORA). Non-compensatory
outranking: PROMETHEE II for a complete ranking, ELECTRE I for a
kernel.](../../../docs/methods/choose-rank.svg)

| Your answers | Test |
|----|----|
| Compensatory → Weighted scoring → Additive | [SMART](https://surveyframe.org/articles/tests/smart-method.md) |
| Compensatory → Weighted scoring → Sum and product | [WASPAS](https://surveyframe.org/articles/tests/waspas.md) |
| Compensatory → Distance to reference → Ideal point | [TOPSIS](https://surveyframe.org/articles/tests/topsis.md) |
| Compensatory → Distance to reference → Compromise | [VIKOR](https://surveyframe.org/articles/tests/vikor.md) |
| Compensatory → Ratio system | [MOORA](https://surveyframe.org/articles/tests/moora.md) |
| Outranking (non-compensatory) → Complete ranking | [PROMETHEE II](https://surveyframe.org/articles/tests/promethee-ii.md) |
| Outranking (non-compensatory) → Kernel | [ELECTRE I](https://surveyframe.org/articles/tests/electre-i.md) |

## How do I analyse open answers?

![Word frequency, concordance (keyword in context), collocation with its
network, sentiment, topic modelling (LDA, or STM with document
covariates) and the document-feature
matrix.](../../../docs/methods/choose-text.svg)

| Your answers | Test |
|----|----|
| Word frequency | [Term frequency](https://surveyframe.org/articles/tests/term-frequency.md) |
| Word frequency | [N-gram frequency](https://surveyframe.org/articles/tests/n-gram-frequency.md) |
| Concordance (KWIC) | [Keyword in context](https://surveyframe.org/articles/tests/keyword-in-context.md) |
| Collocation | [Co-occurrence](https://surveyframe.org/articles/tests/word-co-occurrence.md) |
| Collocation → As a network | [Co-occurrence network](https://surveyframe.org/articles/tests/co-occurrence-network.md) |
| Sentiment | [Sentiment analysis](https://surveyframe.org/articles/tests/sentiment-analysis.md) |
| Topic modelling → No | [Topic model (LDA)](https://surveyframe.org/articles/tests/lda-topic-model.md) |
| Topic modelling → Yes | [Topic model (STM)](https://surveyframe.org/articles/tests/structural-topic-model.md) |
| Text representation | [Document-feature matrix](https://surveyframe.org/articles/tests/document-feature-matrix.md) |

## FAQ

### Which test compares 2 groups?

An independent t test suits a roughly normal scale score with at least
30 per group. A smaller group or an ordinal answer calls for the
Mann-Whitney U test. For the same people measured twice, use the paired
t test or the Wilcoxon signed-rank test.

### Can I use a t test on Likert items?

A single Likert item is ordinal, so plan a rank test such as
Mann-Whitney U. A mean of 3 or more Likert items is usually roughly
normal and suits a t test.

### Pearson or Spearman correlation?

Pearson’s r suits a straight-line relationship between roughly normal
scale scores. Spearman’s rho suits ordinal answers, a curve or outliers.
surveyframe reports rho beside r and says when they differ by more than
.10.

### What happens if the assumptions fail?

surveyframe checks them when the responses arrive and names any that
fail. If the plan declared an alternative before the data, that test is
reported instead, with the planned result beside it.
