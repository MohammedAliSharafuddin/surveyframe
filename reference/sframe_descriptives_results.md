# Descriptive statistics report

Computes survey descriptives for numeric, Likert and scale-score
columns, including missingness, mean, standard deviation, median, IQR,
range, skewness, kurtosis, standard error and confidence intervals.

## Usage

``` r
sframe_descriptives_results(
  data,
  variables = NULL,
  split_by = NULL,
  conf_level = 0.95,
  weights = NULL
)
```

## Arguments

- data:

  A data.frame of responses. A blank answer (an empty string, or only
  spaces) counts as missing, and a factor's unused levels are dropped.

- variables:

  Character vector of variables. When `NULL`, numeric-like columns are
  used.

- split_by:

  Optional grouping variable.

- conf_level:

  Confidence level for the mean interval. Defaults to 0.95.

- weights:

  Optional case-weight column, such as a design weight the researcher
  set. A named column missing from `data` is an error.

## Value

An object of class `sframe_descriptives_report`. Its `table` has 1 row
per variable and group. `valid_n` and `missing_n` count the responses as
given. A variable whose responses are not all numbers, such as a choice
item's category codes, keeps those counts and has `NA` in every numeric
column, since a mean or standard deviation does not apply.

## Estimators

`skewness` is \\b_1 = m_3 / s^3\\ and `kurtosis` is \\b_2 - 3 = m_4 /
s^4 - 3\\, where \\m_k\\ is the \\k\\th central moment and \\s\\ the
sample standard deviation (divisor \\n - 1\\). These are type 3 in
[`e1071::skewness()`](https://rdrr.io/pkg/e1071/man/skewness.html) and
[`e1071::kurtosis()`](https://rdrr.io/pkg/e1071/man/kurtosis.html), and
give 0 for a normal distribution. SPSS and jamovi print the
bias-adjusted \\G_1\\ and \\G_2\\ instead, which lie a little further
from 0 in a small sample. On 53 answers to a 5-point item, skewness was
-0.71 here against \\G_1 = -0.75\\, and kurtosis -0.25 against \\G_2 =
-0.03\\. Skewness needs 3 answers and kurtosis 4, or the cell is `NA`.
`se` is \\s / \sqrt{n}\\ and the interval is the \\t\\ interval for the
mean on \\n - 1\\ degrees of freedom.

## See also

Other Analyse functions:
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
[`score_scales()`](https://surveyframe.org/reference/score_scales.md),
[`sframe_assumption_results()`](https://surveyframe.org/reference/sframe_assumption_results.md),
[`sframe_efa_readiness_results()`](https://surveyframe.org/reference/sframe_efa_readiness_results.md),
[`sframe_efa_solution()`](https://surveyframe.org/reference/sframe_efa_solution.md),
[`sframe_item_results()`](https://surveyframe.org/reference/sframe_item_results.md),
[`sframe_posthoc_results()`](https://surveyframe.org/reference/sframe_posthoc_results.md),
[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md),
[`sframe_validity_results()`](https://surveyframe.org/reference/sframe_validity_results.md)

## Examples

``` r
demo <- sframe_demo("two_group")
dr <- sframe_descriptives_results(demo$responses, variables = "sessions_attended",
                                  split_by = "format")
dr$table
```
