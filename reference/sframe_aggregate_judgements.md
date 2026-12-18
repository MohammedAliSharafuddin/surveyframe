# Aggregate individual judgement matrices

Aggregation of individual judgements (AIJ) across respondents. The
element-wise geometric mean is the standard choice for reciprocal AHP
matrices, because it is the only mean that preserves reciprocity: the
arithmetic mean of `m[a, b]` and the arithmetic mean of `m[b, a]` are
not reciprocals of each other. DEMATEL matrices are not reciprocal, so
they aggregate arithmetically. Averaging reciprocal matrices
arithmetically signals a warning of class `sframe_design_warning` and
records it in `note`, because the result is no longer reciprocal and AHP
weights refuse it.

## Usage

``` r
sframe_aggregate_judgements(
  matrices,
  method = c("geometric", "arithmetic"),
  cr_filter = FALSE
)
```

## Arguments

- matrices:

  Either a list of square numeric matrices or the object returned by
  [`sframe_assemble_pairwise()`](https://surveyframe.org/reference/sframe_assemble_pairwise.md).

- method:

  `"geometric"` (the AHP default) or `"arithmetic"` (DEMATEL).

- cr_filter:

  Logical. When `TRUE`, individual matrices with a consistency ratio at
  or above 0.10 are dropped before aggregation. Applies to reciprocal
  matrices only. Defaults to `FALSE`.

## Value

A list with `matrix`, `method`, `note` (the reciprocity warning or
`NULL`), `n_respondents`, `n_dropped`, `n_dropped_consistency` and
`consistency` (the per-respondent CR distribution, or `NULL` for a
non-reciprocal set).

## See also

[`sframe_assemble_pairwise()`](https://surveyframe.org/reference/sframe_assemble_pairwise.md)

Other Decision analysis functions:
[`sframe_assemble_pairwise()`](https://surveyframe.org/reference/sframe_assemble_pairwise.md),
[`sframe_collected_weights()`](https://surveyframe.org/reference/sframe_collected_weights.md),
[`sframe_decision_options()`](https://surveyframe.org/reference/sframe_decision_options.md),
[`sframe_influence_matrix()`](https://surveyframe.org/reference/sframe_influence_matrix.md),
[`sframe_rated_matrix()`](https://surveyframe.org/reference/sframe_rated_matrix.md),
[`sframe_sensitivity_analysis()`](https://surveyframe.org/reference/sframe_sensitivity_analysis.md)

## Examples

``` r
m1 <- matrix(c(1, 3, 1 / 3, 1), 2, 2)
m2 <- matrix(c(1, 5, 1 / 5, 1), 2, 2)
sframe_aggregate_judgements(list(m1, m2))$matrix
```
