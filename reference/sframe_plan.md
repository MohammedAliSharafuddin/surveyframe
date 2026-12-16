# Get the pre-declared analysis plan

Returns the ordered research questions attached to an instrument or
codebook.

## Usage

``` r
sframe_plan(x, ...)
```

## Arguments

- x:

  A surveyframe object.

- ...:

  Passed to methods.

## Value

A list of research questions for an instrument or a plan data frame for
a codebook.

## See also

[sframe_accessors](https://surveyframe.org/reference/sframe_accessors.md),
sframe_plan\<-

Other Plan functions:
[`read_bibtex()`](https://surveyframe.org/reference/read_bibtex.md),
[`sframe_add_references()`](https://surveyframe.org/reference/sframe_add_references.md),
[`sframe_bibliography()`](https://surveyframe.org/reference/sframe_bibliography.md),
[`sframe_get_references()`](https://surveyframe.org/reference/sframe_get_references.md),
[`sframe_plan<-()`](https://surveyframe.org/reference/sframe_plan-set.md),
[`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md),
[`sframe_sample_size_plan()`](https://surveyframe.org/reference/sframe_sample_size_plan.md)

## Examples

``` r
plan <- sframe_plan(sframe_demo("two_group")$instrument)
length(plan)
# 1 research question, its fields
str(plan[[1]], max.level = 1)
```
