# Build a DEMATEL direct influence matrix from 1 matrix item per factor

A DEMATEL panel often asks 1 question per factor: how strongly does this
factor influence each of the others? Each such question is an ordinary
`"matrix"` item whose rows are the other factors, rated on a 0 to 4
influence scale. This function turns those items into the direct
influence matrix DEMATEL reads.

## Usage

``` r
sframe_influence_matrix(data, instrument, items)
```

## Arguments

- data:

  A data frame of responses with the `<item>__<key>` columns.

- instrument:

  An `sframe` instrument declaring every id in `items`.

- items:

  Character vector of `"matrix"` item ids, 1 per factor.

## Value

A list with `matrix` (the mean direct influence matrix, factors x
factors with dimnames), `n_respondents`, `n_dropped`, `matrices` (the
per-respondent matrices kept), `factors` and `items` (the item that
rates each factor, named by factor).

## Details

The factors are the union of the items' `matrix_items` keys. An item's
own factor is the 1 key missing from its rows. An item that lists every
key is matched to the 1 factor no other item claims, and its own row is
ignored. No naming convention is assumed. Keys that do not resolve to 1
item per factor raise an error of class `sframe_influence_keys_error`.

Each respondent gives an n x n matrix with a zero diagonal, where cell
(i, j) is the influence of factor i on factor j. A respondent with a
missing cell, or a value outside the item's choice set, is dropped and
counted. The direct influence matrix is the arithmetic mean of the rest.

## See also

Other Decision analysis functions:
[`sframe_aggregate_judgements()`](https://surveyframe.org/reference/sframe_aggregate_judgements.md),
[`sframe_assemble_pairwise()`](https://surveyframe.org/reference/sframe_assemble_pairwise.md),
[`sframe_collected_weights()`](https://surveyframe.org/reference/sframe_collected_weights.md),
[`sframe_decision_options()`](https://surveyframe.org/reference/sframe_decision_options.md),
[`sframe_rated_matrix()`](https://surveyframe.org/reference/sframe_rated_matrix.md),
[`sframe_sensitivity_analysis()`](https://surveyframe.org/reference/sframe_sensitivity_analysis.md)

## Examples

``` r
inf <- sframe_choice_set("inf", 0:4, c("None", "Low", "Medium", "High",
                                        "Very high"))
fa <- sframe_item("inf_a", "Influence of A on", type = "matrix",
                 matrix_items = c("B", "C"), choice_set = "inf")
fb <- sframe_item("inf_b", "Influence of B on", type = "matrix",
                 matrix_items = c("A", "C"), choice_set = "inf")
fc <- sframe_item("inf_c", "Influence of C on", type = "matrix",
                 matrix_items = c("A", "B"), choice_set = "inf")
panel <- sframe_instrument("Panel", components = list(inf, fa, fb, fc))
responses <- data.frame(inf_a__B = c(3, 4), inf_a__C = c(1, 2),
                        inf_b__A = c(0, 1), inf_b__C = c(2, 2),
                        inf_c__A = c(4, 3), inf_c__B = c(1, 0))
sframe_influence_matrix(responses, panel, c("inf_a", "inf_b", "inf_c"))$matrix
```
