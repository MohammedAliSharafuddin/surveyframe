# Run a pre-planned analysis from an instrument's analysis plan

Executes every research question defined in the instrument's
`analysis_plan` slot against the supplied response data, one research
question at a time, as they were planned in SurveyStudio's Plan stage,
in SurveyBuilder or in R. Results include APA-formatted statistics,
effect sizes, interpretation prompts and reporting references.

## Usage

``` r
run_analysis_plan(
  data,
  instrument,
  scored = TRUE,
  plots = FALSE,
  plot_palette = c("web", "print"),
  seed = 20260828L,
  strict = FALSE,
  exclusions = TRUE
)
```

## Arguments

- data:

  A `tibble` or `data.frame` of responses, typically produced by
  [`read_responses()`](https://surveyframe.org/reference/read_responses.md)
  or
  [`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md).

- instrument:

  An `sframe` object containing an `analysis_plan`.

- scored:

  Logical. Whether to automatically score scales before running the
  analysis. Defaults to `TRUE`.

- plots:

  Logical. When `TRUE` and ggplot2 is installed, supported research
  questions gain a `$plot` element holding a brand-styled ggplot object:
  bar charts for frequency and chi-square analyses, scatter plots with a
  regression overlay for correlation and linear-regression analyses.
  Defaults to `FALSE`.

- plot_palette:

  One of `"web"` (brand colours, for on-screen use) or `"print"` (black,
  grey and white, for journal-ready print figures). Applied to every
  plot attached when `plots = TRUE`. See
  [`theme_surveyframe()`](https://surveyframe.org/reference/theme_surveyframe.md).

- seed:

  Integer or `NULL`. The random seed the analysis runs under. Defaults
  to a fixed value so the same instrument and the same data give the
  same answer every time, which is what makes a rendered report usable
  as an audit artefact. Every bootstrap confidence interval in the plan,
  and the parallel analysis behind the EFA family, depend on it. Pass
  `NULL` for the unseeded behaviour of releases before 0.4.1. Each
  research question's stream starts from this seed and the research
  question's id, so a research question gives the same interval whatever
  research questions come before it. The caller's own random stream is
  restored afterwards, so seeding here does not affect anything that
  runs later.

- strict:

  Logical. When `TRUE`, an error is raised if any research question
  fails or scale scoring fails, listing each failure. When `FALSE`, the
  default, failures are kept in the results and counted in their
  `status`.

- exclusions:

  Logical. When `TRUE`, the default, respondents the plan excludes are
  left out of every research question but the data quality check. The
  plan excludes through its data quality question: the `exclude` option
  names the flags that exclude (`"speed"`, `"straightline"`,
  `"missing"`, `"duplicate"`, `"range"`), and an attention check
  excludes when its `fail_action` is `"exclude"`. See
  [`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md).
  The excluded rows and their reasons are in
  `attr(results, "exclusions")`, and their number in the `status`. A
  plan with no exclusion rule leaves everyone in. `FALSE` analyses
  everyone.

## Value

An object of class `sframe_analysis_results`, a list with one element
per research question, named by research question id. Its `status`
attribute holds `blocks`, `succeeded`, `failed`, `failed_blocks` and
`scoring`, the outcome of scoring scales before analysis. A normal
return can hold failed research questions, so check
`attr(results, "status")$failed` or use `strict = TRUE`. Each element
contains the test result, APA string, interpretation prompt and
reporting-reference metadata. Inferential analyses also carry a `$table`
data frame suitable for
[`knitr::kable()`](https://rdrr.io/pkg/knitr/man/kable.html). Pass to
[`render_results()`](https://surveyframe.org/reference/render_results.md)
to generate a formatted report.

## Cross-tabulations

A `crosstab` or `chi_square` research question's result carries
`$totals`, the counts with a Total row and column. Set
`options = list(percent = "row")`, `"column"` or `"total"` for
`$percent_table`, the percentages over that denominator. The Total row
of row percentages is the column distribution, and the Total column of
column percentages is the row distribution. The report then shows each
count with its percentage beside it, and the chart draws the
percentages.

## Weights

A frequency, descriptives, cross-tabulation or chi-square analysis may
name a case-weight column in its `weights` role. The researcher sets a
design weight, so it may be a column that is not an item:
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md)
notes it, and it must then be in the responses, read with
`read_responses(meta_cols = )`. A research question whose weight column
is missing, or holds a negative, non-finite or non-numeric value, fails
with a message saying so.

## Estimators

Each result table's note names the estimator behind its figures. In
brief:

- Skewness is \\b_1\\ and kurtosis \\b_2 - 3\\ (type 3 in e1071), which
  SPSS and jamovi replace with the bias-adjusted \\G_1\\ and \\G_2\\.
  See
  [`sframe_descriptives_results()`](https://surveyframe.org/reference/sframe_descriptives_results.md).

- An independent t-test is Welch's unless `options$var_equal = TRUE`,
  and its d is the mean difference over the pooled standard deviation. A
  paired t-test gives \\d_z\\, the mean difference over the standard
  deviation of the differences. Both intervals are percentile bootstraps
  under `seed`.

- A two-way ANOVA uses Type III sums of squares with sum-to-zero
  contrasts, as `car::Anova(type = 3)`, SPSS and jamovi give, so each
  effect is tested after the others. ANCOVA also tests each term after
  all the others. Partial \\\eta^2\\ is a term's sum of squares over
  itself plus the residual sum of squares.

- Mann-Whitney and Wilcoxon signed-rank p values follow R's
  [`wilcox.test()`](https://rdrr.io/r/stats/wilcox.test.html): exact
  with fewer than 50 cases, otherwise the normal approximation with
  continuity correction. R 4.6.0 and later give the exact p with tied
  ranks too, conditional on the ties. Earlier R uses the approximation
  whenever there are ties or zero differences. The result's `p_method`
  and `p_note` say which was used, so the same data can give a slightly
  different p on an older R.

- A chi-square p is asymptotic, or simulated when
  `options$simulate_p_value = TRUE` and an expected count is below 5.
  McNemar's test on a 2 by 2 table gives the exact binomial p for fewer
  than 25 discordant pairs, unless a continuity correction is asked for.

## How answers are coded

Categories follow 1 order in every locale: the codes of the item's
choice set as the instrument declares them, then factor levels, then any
other value, numbers by value and other text in code point order. A
category nobody chose is dropped before a model is fitted.

- McNemar's test lays both items out on that order, so each category is
  paired with itself. Two items with different choice sets are refused.

- An ordinal logistic outcome is ordered as its choice set declares. The
  result's `$outcome_levels` and its sentence give the order.

- In every model (linear, binary, ordinal, multinomial and Firth
  logistic regression, and the ANCOVA covariates) a `single_choice` or
  `multiple_choice` item enters as a category, with 1 indicator term per
  category after the first, whatever its codes look like. The first
  category with answers is the reference. The result's
  `$predictor_coding` lists each categorical predictor's levels, and the
  sentence names each reference category.

- A binary or Firth logistic model gives the odds of its event, the last
  category of its outcome in that order (1 of 0 and 1, the last declared
  code of a choice set). `options = list(event = "yes")` names another.
  The result's `$event` and `$reference_level`, and its sentence, name
  both. A multinomial model's reference is the first category.

- In a logistic model's table, an odds ratio above 999 prints as "\>999"
  and one below 0.001 as "\<0.001", since such a value comes from
  separation and its digits carry no meaning. That column is text for
  this reason. The raw values are numbers in the result's
  `$coefficients` (`odds_ratio`, `or_ci_low` and `or_ci_high`).

## See also

[`render_results()`](https://surveyframe.org/reference/render_results.md),
[`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md)

Other Analyse functions:
[`score_scales()`](https://surveyframe.org/reference/score_scales.md),
[`sframe_assumption_results()`](https://surveyframe.org/reference/sframe_assumption_results.md),
[`sframe_descriptives_results()`](https://surveyframe.org/reference/sframe_descriptives_results.md),
[`sframe_efa_readiness_results()`](https://surveyframe.org/reference/sframe_efa_readiness_results.md),
[`sframe_efa_solution()`](https://surveyframe.org/reference/sframe_efa_solution.md),
[`sframe_item_results()`](https://surveyframe.org/reference/sframe_item_results.md),
[`sframe_posthoc_results()`](https://surveyframe.org/reference/sframe_posthoc_results.md),
[`sframe_reliability_results()`](https://surveyframe.org/reference/sframe_reliability_results.md),
[`sframe_validity_results()`](https://surveyframe.org/reference/sframe_validity_results.md)

## Examples

``` r
instr <- read_sframe(
  system.file("extdata", "demos", "two_group.sframe",
              package = "surveyframe")
)
responses <- read_responses(
  system.file("extdata", "demos", "two_group_responses.csv",
              package = "surveyframe"),
  instr,
  respondent_id = "respondent_id",
  submitted_at = "submitted_at",
  meta_cols = "started_at"
)
# \donttest{
results <- run_analysis_plan(responses, instr)
print(results)
# }
```
