# Read the reportable parts of an analysis or quality result

[`sframe_apa()`](https://surveyframe.org/reference/sframe_apa.md)
returns the APA-formatted sentence a result carries.
[`sframe_flagged()`](https://surveyframe.org/reference/sframe_flagged.md)
returns the rows a quality report flagged.

## Value

[`sframe_apa()`](https://surveyframe.org/reference/sframe_apa.md)
returns a character vector: one element per research question, named by
research question, for analysis results, and one element for a single
report.
[`sframe_flagged()`](https://surveyframe.org/reference/sframe_flagged.md)
returns an integer vector of row positions, sorted, each row once.

## Details

Given analysis results,
[`sframe_apa()`](https://surveyframe.org/reference/sframe_apa.md)
answers for every research question at once, as a character vector named
by research question. Given one of the standalone reports that carry a
sentence of their own, an assumption report, a descriptives report, a
missing-data report or a validity report, it returns that single
sentence. A result lacking a sentence gives an empty string, so the
shape of the answer follows the number of research questions asked
about.

The sentence is plain text. APA 7 asks for italic Latin statistical
symbols, so italicise `t`, `F`, `p`, `r`, `d` and the remaining Latin
statistical symbols after pasting into a manuscript. Numbers are already
APA-formatted, including the APA 7 form `.032` for `p` and a labelled
confidence interval.

[`sframe_flagged()`](https://surveyframe.org/reference/sframe_flagged.md)
returns row positions in the response data, as one sorted vector with
each row once, pooling every check the quality report ran: failed
attention checks, straight-lining, excess missingness, timing and
duplicates. Read the report itself for which check flagged a row.

## See also

Other Inspect functions:
[`as.data.frame.sf_choices()`](https://surveyframe.org/reference/as.data.frame.sf_choices.md),
[`as.data.frame.sframe()`](https://surveyframe.org/reference/as.data.frame.sframe.md),
[`as.data.frame.sframe_analysis_results()`](https://surveyframe.org/reference/as.data.frame.sframe_analysis_results.md),
[`as.data.frame.sframe_assumption_report()`](https://surveyframe.org/reference/as.data.frame.sframe_assumption_report.md),
[`as.data.frame.sframe_codebook()`](https://surveyframe.org/reference/as.data.frame.sframe_codebook.md),
[`as.data.frame.sframe_descriptives_report()`](https://surveyframe.org/reference/as.data.frame.sframe_descriptives_report.md),
[`as.data.frame.sframe_efa_report()`](https://surveyframe.org/reference/as.data.frame.sframe_efa_report.md),
[`as.data.frame.sframe_efa_solution()`](https://surveyframe.org/reference/as.data.frame.sframe_efa_solution.md),
[`as.data.frame.sframe_item_report()`](https://surveyframe.org/reference/as.data.frame.sframe_item_report.md),
[`as.data.frame.sframe_missing_data_report()`](https://surveyframe.org/reference/as.data.frame.sframe_missing_data_report.md),
[`as.data.frame.sframe_quality_report()`](https://surveyframe.org/reference/as.data.frame.sframe_quality_report.md),
[`as.data.frame.sframe_reliability_report()`](https://surveyframe.org/reference/as.data.frame.sframe_reliability_report.md),
[`as.data.frame.sframe_sample_size_plan()`](https://surveyframe.org/reference/as.data.frame.sframe_sample_size_plan.md),
[`as.data.frame.sframe_sensitivity()`](https://surveyframe.org/reference/as.data.frame.sframe_sensitivity.md),
[`as.data.frame.sframe_validation()`](https://surveyframe.org/reference/as.data.frame.sframe_validation.md),
[`as.data.frame.sframe_validity_report()`](https://surveyframe.org/reference/as.data.frame.sframe_validity_report.md),
[`sf_component_list`](https://surveyframe.org/reference/sf_component_list.md),
[`sframe_accessors`](https://surveyframe.org/reference/sframe_accessors.md),
[`sframe_apa()`](https://surveyframe.org/reference/sframe_apa.md),
[`sframe_as_data_frame()`](https://surveyframe.org/reference/sframe_as_data_frame.md),
[`sframe_flagged()`](https://surveyframe.org/reference/sframe_flagged.md),
[`sframe_get_attention_checks()`](https://surveyframe.org/reference/sframe_get_attention_checks.md),
[`sframe_get_branches()`](https://surveyframe.org/reference/sframe_get_branches.md),
[`sframe_get_choice_sets()`](https://surveyframe.org/reference/sframe_get_choice_sets.md),
[`sframe_get_items()`](https://surveyframe.org/reference/sframe_get_items.md),
[`sframe_get_models()`](https://surveyframe.org/reference/sframe_get_models.md),
[`sframe_get_scales()`](https://surveyframe.org/reference/sframe_get_scales.md),
[`sframe_id()`](https://surveyframe.org/reference/sframe_id.md),
[`sframe_identity`](https://surveyframe.org/reference/sframe_identity.md),
[`sframe_is_valid()`](https://surveyframe.org/reference/sframe_is_valid.md),
[`sframe_label()`](https://surveyframe.org/reference/sframe_label.md),
[`sframe_meta()`](https://surveyframe.org/reference/sframe_meta.md),
[`sframe_missing_columns()`](https://surveyframe.org/reference/sframe_missing_columns.md),
[`sframe_notes()`](https://surveyframe.org/reference/sframe_notes.md),
[`sframe_object()`](https://surveyframe.org/reference/sframe_object.md),
[`sframe_problems()`](https://surveyframe.org/reference/sframe_problems.md),
[`sframe_subset`](https://surveyframe.org/reference/sframe_subset.md),
[`sframe_validation_accessors`](https://surveyframe.org/reference/sframe_validation_accessors.md)

## Examples

``` r
demo <- sframe_demo("first_survey")
qr <- sframe_quality_results(demo$responses, demo$instrument)
head(sframe_flagged(qr))
```
