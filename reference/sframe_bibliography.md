# Write a bibliography as CSL-JSON

Writes the references a report cites as CSL-JSON, which pandoc, Quarto
and reference managers read directly. It holds the instrument's own
references, the method references of any analysis results given, and any
further references a host supplies, each once.
[`render_report()`](https://surveyframe.org/reference/render_report.md)
uses this for its References section, and a host that builds its own
documents can use the same file.

## Usage

``` r
sframe_bibliography(
  instrument = NULL,
  results = NULL,
  extra = NULL,
  file = NULL
)
```

## Arguments

- instrument:

  An `sframe` object, or `NULL`.

- results:

  Optional results from
  [`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md),
  whose methods' references are included.

- extra:

  Optional further `sf_reference` objects, for example the references a
  host keeps for the write-up.

- file:

  Path to write. When `NULL`, the CSL-JSON is returned as a string.

## Value

The path, invisibly, or the JSON string when `file` is `NULL`.

## See also

Other Plan functions:
[`read_bibtex()`](https://surveyframe.org/reference/read_bibtex.md),
[`sframe_add_references()`](https://surveyframe.org/reference/sframe_add_references.md),
[`sframe_get_references()`](https://surveyframe.org/reference/sframe_get_references.md),
[`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md),
[`sframe_plan<-()`](https://surveyframe.org/reference/sframe_plan-set.md),
[`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md),
[`sframe_sample_size_plan()`](https://surveyframe.org/reference/sframe_sample_size_plan.md)

## Examples

``` r
instr <- sframe_demo("two_group")$instrument
cat(substr(sframe_bibliography(instr), 1, 200))
```
