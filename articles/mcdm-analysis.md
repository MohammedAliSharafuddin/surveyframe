# Multi-criteria decision analysis

## What this vignette covers

Multi-criteria decision analysis ranks a set of alternatives against
multiple criteria that pull in different directions. surveyframe treats
it the same way it treats any other analysis: the method, its inputs,
and the roles they play are declared in the instrument before data are
collected, and the analysis is the execution of that declaration.

The worked example is a hotel choosing between 5 suppliers on 4
criteria. It ships with the package, so every number below is
reproducible.

``` r

demo <- read_sframe(system.file("extdata", "hotel_supplier_mcdm.sframe",
                                package = "surveyframe"))
responses <- utils::read.csv(
  system.file("extdata", "hotel_supplier_mcdm_responses.csv",
              package = "surveyframe"),
  stringsAsFactors = FALSE
)

c(respondents = nrow(responses), criteria = 4, suppliers = 5)
```

## Where the numbers come from

An MCDA result needs 2 things: a performance matrix saying how each
alternative scores on each criterion, and a weight vector saying how
much each criterion matters. They can come from different places, and
being explicit about which is the difference between a defensible result
and a plausible-looking one.

This instrument declares 4 sources at once, so the example exercises all
of them.

Each result records which source it used, so a report can say where its
numbers came from, which saves a reader from assuming.

## Criterion weights from pairwise judgements

The first research question asks what weight each criterion carries.
Respondents compared every pair of criteria, and AHP turns those
judgements into weights.

``` r

results <- run_analysis_plan(responses, demo, plots = has_ggplot)
ahp <- results[["RQ1"]]

kable(ahp$table, row.names = FALSE,
      caption = "Criterion weights derived from pairwise judgements.")
```

Pairwise judgements can contradict each other. If service beats price,
and price beats delivery, then service ought to beat delivery by roughly
the product of the 2. The consistency ratio measures how far the
judgements depart from that.

``` r

round(ahp$cr, 4)
```

Saaty’s convention treats a consistency ratio below 0.10 as acceptable,
and surveyframe flags a ratio of 0.10 or more. This one is well inside
it. Report a flagged ratio alongside the result. surveyframe still
returns the weight set, and the reader judges whether inconsistent
judgements make it usable. `options$cr_filter = TRUE` will drop
individual respondents above the threshold before aggregation if a study
has pre-declared that rule.

``` r

ahp$plot
```

## Ranking suppliers on audited figures

The second research question ranks the suppliers using a performance
matrix the researcher supplies, combined with the weights the
respondents produced. This is the common hybrid: measured facts about
the alternatives, weighted by the people who will live with the
decision.

``` r

audited <- results[["RQ2"]]

kable(audited$table, row.names = FALSE,
      caption = paste("TOPSIS ranking on audited figures, weighted by",
                      "collected judgements."))

c(weights = audited$weights_source, matrix = audited$matrix_source)
```

Note the `criteria_types` this research question declares: service and
location are `benefit` criteria where more is better, while price and
delivery time are `cost` criteria where less is better. Getting that
wrong silently inverts the ranking, which is why the instrument declares
it and surveyframe reads it from there.

## Ranking suppliers on collected ratings

The third research question answers a different question with the same
method: which supplier the staff rate best, where RQ2 asked which one
the audited figures favour. The performance matrix is built from
respondents’ ratings, and the weights come from the constant-sum
question this time, where RQ2 used the pairwise one.

``` r

rated <- results[["RQ3"]]

kable(rated$table, row.names = FALSE,
      caption = paste("TOPSIS ranking on staff ratings, weighted by the",
                      "constant-sum question."))
```

The 2 rankings disagree, and that is the useful part. Comparing them is
a finding in its own right, and it belongs in the write-up.

### A trap worth naming

All 4 criteria in the rated research question are declared `benefit`,
including price. That is correct here only because the question asked
about **value for money**, where a higher rating is better. Had it asked
respondents to rate price directly, a higher rating would mean more
expensive and the criterion would be a `cost`.

Nothing in the data distinguishes those 2 cases. The wording of the
question does, and the declaration has to match it. This is the single
easiest way to produce a confident, precise, and completely inverted
ranking.

## How much do the weights matter?

A ranking produced from collected weights inherits their uncertainty.
Before reporting a winner, it is worth asking how much of that result
survives a small change in the weights.

``` r

sens <- sframe_sensitivity_analysis(
  x = matrix(c(4.1, 3.0, 210, 36,
               3.6, 4.5, 180, 48,
               4.8, 2.5, 260, 24,
               3.9, 4.0, 150, 72,
               4.4, 3.8, 230, 30),
             nrow = 5, byrow = TRUE),
  weights        = audited$weights,
  criteria_types = c("benefit", "benefit", "cost", "cost"),
  method         = "topsis",
  alternatives   = c("Alpha", "Basilica", "Coral", "Dhoni", "Equator"),
  criteria       = c("service", "location", "price", "delivery")
)

sens
```

Each criterion’s weight is nudged up and down by 5 per cent,
renormalised, and the ranking is recomputed. `rho` is the rank
correlation with the original ranking, and `top_changed` records whether
the leading alternative changed.

``` r

kable(as.data.frame(sens), row.names = FALSE,
      caption = "Ranking stability under a 5 per cent change in each weight.")
```

``` r

plot(sens)
```

This example is worth reading closely, because it is the awkward case.
Of the 8 perturbations, 4 changed the ranking, so `stable` is `FALSE`.
But `top_changed` is `FALSE` throughout: the order shuffles among the
middle suppliers while Equator stays first under every nudge.

That distinction is the whole point of running this. “Equator ranks
first, and that holds under a 5 per cent change in any single weight” is
a defensible claim. “The ranking is Equator, Coral, Basilica, Alpha,
Dhoni” is not, because positions 2 to 5 move. Reporting the full ranking
as though it were as solid as the winner would overstate what the data
support.

A result where `top_changed` is `TRUE` anywhere deserves a stronger
caveat still, and one where `stable` is `TRUE` throughout can be
reported as robust to the weights.

## Which criteria drive the others

The criteria depend on each other. Delivery speed and price move
together, and service quality may drive both. DEMATEL asks respondents
how strongly each factor influences each other factor and separates the
causes from the effects.

``` r

dematel <- results[["RQ4"]]

kable(dematel$table, row.names = FALSE,
      caption = "DEMATEL cause and effect classification.")
```

The prominence column measures how involved a criterion is in the system
overall, and the relation column separates the drivers from the driven.
A criterion with a positive relation value influences others more than
it is influenced.

``` r

dematel$plot
```

Note that the influence question uses a different scale from the AHP
one. AHP reads reciprocal relative importance on Saaty’s 1 to 9 ratio
scale, while DEMATEL reads directed 0 to 4 influence with no
reciprocity. They are not interchangeable, and surveyframe refuses to
pair one with the other’s method at validation time, which is what stops
meaningless input returning plausible numbers.

## Reporting the whole plan

Because every research question is declared in the questionnaire file,
the whole analysis is one call and the report writes itself in the same
order the plan was declared.

## What surveyframe does not do here

The decision family ranks and weights. The choice of method stays with
the researcher, and it matters: the 10 available methods encode
different assumptions about how criteria trade off against one another.

surveyframe has 2 limits worth stating plainly. It does not estimate
choice models, so
[`sframe_conjoint_design()`](https://surveyframe.org/reference/sframe_conjoint_design.md)
declares a conjoint design without analysing its responses. PROMETHEE
defaults to Brans and Vincke’s type I step function. Some
implementations default to the linear function, which needs thresholds,
and those are commonly derived from the data range, so the result
depends on a choice nobody declared. See
[`?sframe_decision_options`](https://surveyframe.org/reference/sframe_decision_options.md)
for the detail, including how far rankings move between the 2.

Each method has variants in the literature, and surveyframe uses 1 of
each. TOPSIS normalises by the vector norm and ranks by closeness to the
ideal point (Hwang & Yoon, 1981). VIKOR ranks by Q with v = 0.5 and
checks the 2 acceptance conditions of Opricovic and Tzeng (2004). MOORA
uses the ratio system on vector normalisation, with the reference point
method beside it (Brauers & Zavadskas, 2006). SMART uses a linear
min-max value function (Edwards, 1977). WASPAS normalises a benefit
criterion as x / max and a cost criterion as min / x (Zavadskas et al.,
2012). AHP takes the principal eigenvector (T. L. Saaty, 1980) and a
consistency ratio from the random index R. W. Saaty (1987, p. 171)
gives, so a ratio can differ by a few per cent from software that uses
its own simulated values. A ratio below 0.10 passes. AHP compares at
most 10 criteria, since R. W. Saaty (1987, p. 172) keeps the elements
compared to about 10 or fewer, so that each priority stays above about
10 per cent. ANP takes the limit of the column-normalised supermatrix
(T. L. Saaty, 1996) and refuses a reducible network, so a plain
hierarchy goes to AHP.
[`?sframe_decision_options`](https://surveyframe.org/reference/sframe_decision_options.md)
gives the detail.

ELECTRE I divides each criterion’s largest gap in the discordance index
by that criterion’s observed range across the alternatives, a common
generalisation of Roy (1968) for criteria on different scales. Roy
divides by the extent of the scale, one common value. With the range
rule, adding or removing an alternative can change the discordance
between 2 others. `discordance_scale = "scale"` in the plan options
applies Roy’s rule, and the result names the rule it used.

## How each method was checked

A ranking is only as trustworthy as the arithmetic under it, so the
evidence behind each method is recorded here in full. The table shows 2
kinds of check. An *oracle* check computes the same method on the same
matrix with RMCDA, an independent package, and compares the numbers. A
*derived* check compares against values worked out by hand from the
published formula, or against a worked example printed in the source
paper.

| Method | Evidence behind it |
|----|----|
| AHP | oracle: RMCDA weights on a consistent matrix. Derived: CR on a consistent and an inconsistent matrix |
| VIKOR | oracle: RMCDA S, R and Q. Derived: the 2 acceptance conditions |
| MOORA | oracle: RMCDA ratio-system scores on RMCDA’s own 7-alternative example. Derived: the reference-point variant and direction handling |
| WASPAS | oracle: RMCDA scores at lambda 0.5 on RMCDA’s own example. Derived: the sum and product parts separately |
| ELECTRE | oracle: RMCDA’s example, compared on the ordering of one concordance pair. Derived: 2 concordance and discordance entries, a kernel under direct dominance, and Roy’s (1968) worked example: his concordance and discordance tables and both kernels under his rule |
| ANP | derived: a stored priority-vector fixture, and the limit matrix’s convergence |
| DEMATEL | derived: 2-by-2 algebra by hand, and a 4-by-4 fixture |
| SMART | derived: scores of 0.2, 0.6 and 0.7 worked out by hand, and invariance to units |
| PROMETHEE | oracle: net flows from the PROMETHEE package for the level and both linear functions. Derived: flows worked out by hand, and each function’s value at its thresholds |
| TOPSIS | derived: dominance endpoints, cost-direction reversal, invariance to units |

RMCDA sits in `Suggests`, so its 5 checks are skipped where it is
absent, and the PROMETHEE package’s check is skipped the same way. The 4
derived-only methods differ from RMCDA’s in normalisation or in the
variant implemented, so a numeric comparison there would compare 2
different methods. DEMATEL is the clearest case: RMCDA scales by a
different norm, and the test says so where it derives the expected
matrix instead.

Reading a citation is a separate check from reproducing a method. The
package’s method registry records which publications were read directly,
and names the 1 case, DEMATEL’s originating 1972 report, where a later
paper’s statement of the same equations stood in for a source that
stayed out of reach.
[`?sframe_decision_options`](https://surveyframe.org/reference/sframe_decision_options.md)
lists the references for each method.

## References

Brans, J. P., & Vincke, Ph. (1985). A preference ranking organisation
method (The PROMETHEE method for multiple criteria decision-making).
*Management Science*, *31*(6), 647-656.
<https://doi.org/10.1287/mnsc.31.6.647>

Brauers, W. K. M., & Zavadskas, E. K. (2006). The MOORA method and its
application to privatization in a transition economy. *Control and
Cybernetics*, *35*(2), 445-469.

Edwards, W. (1977). How to use multiattribute utility measurement for
social decisionmaking. *IEEE Transactions on Systems, Man, and
Cybernetics*, *7*(5), 326-340.
<https://doi.org/10.1109/TSMC.1977.4309720>

Hwang, C.-L., & Yoon, K. (1981). *Multiple attribute decision making:
Methods and applications*. Springer.

Opricovic, S., & Tzeng, G.-H. (2004). Compromise solution by MCDM
methods: A comparative analysis of VIKOR and TOPSIS. *European Journal
of Operational Research*, *156*(2), 445-455.
<https://doi.org/10.1016/S0377-2217(03)00020-1>

Roy, B. (1968). Classement et choix en présence de points de vue
multiples (la méthode ELECTRE). *Revue Française d’Informatique et de
Recherche Opérationnelle*, *2*(1), 57-75.
<https://www.numdam.org/item/RO_1968__2_1_57_0/>

Saaty, R. W. (1987). The analytic hierarchy process: What it is and how
it is used. *Mathematical Modelling*, *9*(3-5), 161-176.
<https://doi.org/10.1016/0270-0255(87)90473-8>

Saaty, T. L. (1980). *The analytic hierarchy process*. McGraw-Hill.

Saaty, T. L. (1996). *Decision making with dependence and feedback: The
analytic network process*. RWS Publications.

Zavadskas, E. K., Turskis, Z., Antucheviciene, J., & Zakarevicius, A.
(2012). Optimization of weighted aggregated sum product assessment.
*Elektronika ir Elektrotechnika*, *122*(6), 3-6.
<https://doi.org/10.5755/j01.eee.122.6.1810>
