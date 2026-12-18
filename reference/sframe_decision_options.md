# Normalise the decision options of a research question in the plan

A researcher-supplied performance matrix round-trips through JSON as a
list of numeric row vectors with its dimnames dropped, so it is stored
as `options$matrix` plus the `options$alternatives` and
`options$criteria` label vectors and rebuilt here. Every length
agreement between the matrix, its labels, the weights and the criterion
types is checked once, in one place, with the exact mismatch named.

## Usage

``` r
sframe_decision_options(options)
```

## Arguments

- options:

  The `options` list of a decision analysis in the plan.

## Value

The same list with `matrix` rebuilt as a numeric matrix carrying
dimnames, and `weights` and `criteria_types` coerced and checked.

## PROMETHEE preference functions

A PROMETHEE analysis takes `options$preference_function`, one of
`"usual"`, `"linear"` or `"level"`, and `options$thresholds` for the 2
that need them. The default is `"usual"`, Brans and Vincke's type I step
function, which needs no thresholds and so adds no researcher degrees of
freedom.

This default differs from other MCDM implementations, which default to
the linear (V-shape) function and derive its thresholds from the range
of the supplied data. Deriving thresholds that way makes the result
depend on choices the researcher never declared, which is what this
package exists to prevent, so surveyframe requires a threshold-bearing
preference function to be asked for explicitly, with its thresholds: one
set per criterion, a preference threshold `preference` (p) and, where it
applies, an indifference threshold `indifference` (q) below it. A
threshold-bearing function with no thresholds stops with a message.

With d the gap in the preferred direction, the 3 functions are Brans and
Vincke's (1985) generalised criteria:

- `"usual"`, type I: 0 for d \<= 0 and 1 above.

- `"linear"` with p alone, type III (V-shape): d / p up to p and 1
  above. With q declared as well, type V (linear with indifference): 0
  up to q, (d - q) / (p - q) up to p, and 1 above.

- `"level"`, type IV: 0 up to q, 1/2 for q \< d \<= p, and 1 above p, as
  the PROMETHEE and mcdabench packages also set the boundary at d = p.

The APA sentence and the table note name the type used.

The choice changes the answer. Net flows always differ between the 2
functions, and the ranking itself often changes. So a ranking
cross-checked against an implementation that defaults to `"linear"` will
often disagree unless `preference_function = "linear"` is set here and
the same thresholds are supplied on both sides. The preference function
actually used is always named in the research question's APA sentence.
Note also that `"usual"` produces tied ranks readily, because a step
function scores every non-zero difference identically.

## Method variants

Each method has variants in the literature. surveyframe uses these:

- TOPSIS: vector (Euclidean) normalisation, and relative closeness to
  the ideal point (Hwang & Yoon, 1981).

- VIKOR: Q with v = 0.5 by default, and Opricovic and Tzeng's (2004) 2
  acceptance conditions, acceptable advantage and acceptable stability.

- MOORA: the ratio system on vector normalisation, with the reference
  point method on the same weighted matrix reported beside it (Brauers &
  Zavadskas, 2006).

- SMART: a linear min-max value function, with a criterion on which all
  alternatives are equal scored 1 (Edwards, 1977).

- WASPAS: x / max for a benefit and min / x for a cost criterion, the
  weighted sum and product blended by lambda = 0.5 by default (Zavadskas
  et al., 2012).

- AHP: the principal eigenvector (T. L. Saaty, 1980), and a consistency
  ratio from the random index R. W. Saaty (1987, p. 171) gives from 500
  random reciprocal matrices: 0.58, 0.90, 1.12, 1.24, 1.32, 1.41, 1.45
  and 1.49 for 3 to 10 criteria. Other software, ahpsurvey among them,
  uses its own simulated random index values, so ratios can differ by a
  few per cent. A ratio below 0.10 passes and a ratio of 0.10 or more is
  flagged as inconsistent, since R. W. Saaty (1987, p. 171) asks for the
  judgements to be revised when the ratio is not less than 0.10. On pp.
  165 and 172 the same paper describes 0.10 as a tolerance, so a ratio
  just above it is a prompt to look at the judgements again.

- AHP compares at most 10 criteria. R. W. Saaty (1987, p. 172) keeps the
  elements compared below 10, so that each priority stays above about 10
  per cent, and the random index table ends at 10.
  [`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
  refuses a comparison item with more than 10 and warns about an AHP
  research question whose criteria pass 10. If a matrix with more than
  10 criteria reaches the runner, the weights are still computed and the
  consistency ratio is reported as not available, with a note.

- ANP: column normalisation, and the limit by power iteration for a
  primitive network or the stationary eigenvector for a periodic one
  (Saaty, 1996). A reducible network is refused, including a hierarchy
  written as a supermatrix with a goal node and alternatives that feed
  nothing back. A plain hierarchy goes to AHP.

## ELECTRE discordance

ELECTRE I's discordance index takes the largest gap on a criterion where
the other alternative is better, divided by a scale. By default,
`options$discordance_scale = "range"`, the scale is that criterion's
observed range across the alternatives, a common generalisation of Roy
(1968) for criteria on different scales. With the range rule, adding or
removing an alternative can change the discordance between 2 others.

Roy divides by the extent of the scale, one common value (20 in his
example). `options$discordance_scale = "scale"` applies his rule, with
`options$scale_extent` as 1 positive number or 1 per criterion. Without
`scale_extent`, each rated criterion takes its matrix item's declared
range (its choice set's codes, slider limits or rating maximum), and an
analysis stops when a criterion declares none, as a supplied matrix
does. The APA sentence and the table note name the rule used.

Two alternatives with identical scores outrank each other, since a tie
counts as at least as good, so they form a cycle and ELECTRE reports no
kernel. Roy (1968, p. 72) contracts such circuits into 1 node before
taking the kernel. surveyframe does not, and says that no unique kernel
is defined.

Roy, B. (1968). Classement et choix en presence de points de vue
multiples (la methode ELECTRE). *Revue Francaise d'Informatique et de
Recherche Operationnelle*, *2*(1), 57-75.
<https://www.numdam.org/item/RO_1968__2_1_57_0/>

## See also

[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Decision analysis functions:
[`sframe_aggregate_judgements()`](https://surveyframe.org/reference/sframe_aggregate_judgements.md),
[`sframe_assemble_pairwise()`](https://surveyframe.org/reference/sframe_assemble_pairwise.md),
[`sframe_collected_weights()`](https://surveyframe.org/reference/sframe_collected_weights.md),
[`sframe_influence_matrix()`](https://surveyframe.org/reference/sframe_influence_matrix.md),
[`sframe_rated_matrix()`](https://surveyframe.org/reference/sframe_rated_matrix.md),
[`sframe_sensitivity_analysis()`](https://surveyframe.org/reference/sframe_sensitivity_analysis.md)

## Examples

``` r
sframe_decision_options(list(
  matrix = list(c(4, 210), c(3, 180)),
  alternatives = c("Alpha", "Basilica"),
  criteria = c("service", "price"),
  criteria_types = c("benefit", "cost")
))$matrix
```
