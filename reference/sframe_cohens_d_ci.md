# Bootstrap confidence interval for Cohen's d

Percentile bootstrap for the standardised mean difference between 2
independent groups. The difference is signed, the mean of `x` minus the
mean of `y`, so the interval can include zero. Each resample draws
within each group, preserving the group sizes.

## Usage

``` r
sframe_cohens_d_ci(x, y, R = 5000, conf.level = 0.95, seed = NULL)
```

## Arguments

- x, y:

  Numeric vectors, 1 per group.

- R:

  Integer. Number of bootstrap resamples. Defaults to 5000, the count
  surveyframe uses for every bootstrap.

- conf.level:

  Confidence level. Defaults to 0.95.

- seed:

  Integer or NULL. When supplied, sets the random seed.

## Value

A named numeric vector: `estimate`, `lower`, `upper`, with attributes
`resamples`, `valid_resamples` and, when the interval is withheld,
`reason`. The bounds are `NA` when fewer than 90% of resamples give a
value, or when every resample gives the same value, since neither leaves
a sampling distribution to read. They are also `NA` when either group
has fewer than 3 finite values.

## See also

[`sframe_bootstrap_ci()`](https://surveyframe.org/reference/sframe_bootstrap_ci.md)

Other Confidence interval functions:
[`sframe_bootstrap_ci()`](https://surveyframe.org/reference/sframe_bootstrap_ci.md),
[`sframe_cramers_v_ci()`](https://surveyframe.org/reference/sframe_cramers_v_ci.md),
[`sframe_eta_sq_ci()`](https://surveyframe.org/reference/sframe_eta_sq_ci.md)

## Examples

``` r
sframe_cohens_d_ci(mtcars$mpg[mtcars$am == 1], mtcars$mpg[mtcars$am == 0],
            seed = 42)
```
