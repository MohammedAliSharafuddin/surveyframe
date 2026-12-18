# Set the pre-declared analysis plan

The replacement counterpart to
[`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md).
Declaring the plan is the central step of the workflow, so it has its
own replacement function instead of direct assignment into the object.

## Usage

``` r
sframe_plan(x) <- value
```

## Arguments

- x:

  An `sframe` object.

- value:

  A list of research questions.

## Value

The updated `sframe` object.

## See also

[`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md),
[`validate_sframe()`](https://surveyframe.org/reference/validate_sframe.md),
[`run_analysis_plan()`](https://surveyframe.org/reference/run_analysis_plan.md)

Other Plan functions:
[`read_bibtex()`](https://surveyframe.org/reference/read_bibtex.md),
[`sframe_add_references()`](https://surveyframe.org/reference/sframe_add_references.md),
[`sframe_bibliography()`](https://surveyframe.org/reference/sframe_bibliography.md),
[`sframe_get_references()`](https://surveyframe.org/reference/sframe_get_references.md),
[`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md),
[`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md),
[`sframe_sample_size_plan()`](https://surveyframe.org/reference/sframe_sample_size_plan.md)

## Examples

``` r
item  <- sframe_item("q1", "How satisfied are you?", type = "numeric")
instr <- sframe_instrument("Demo", components = list(item))

sframe_plan(instr) <- list(
  list(id = "RQ1", research_question = "What is the average?",
       family = "descriptive", method = "descriptives",
       roles = list(variables = "q1"))
)
length(sframe_plan(instr))
```
