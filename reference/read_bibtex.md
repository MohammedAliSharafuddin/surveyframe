# Read references from BibTeX

Parses BibTeX, the format Google Scholar, Zotero, Mendeley and most
journal pages export, into
[`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md)
records. Covers the common entry types (`@article`, `@book`,
`@incollection`, `@inbook`, `@inproceedings`, `@techreport`,
`@phdthesis`, `@mastersthesis`, `@misc`, `@online`, `@software`,
`@dataset`, `@unpublished`) and the common fields. Accented letters
written as LaTeX commands are converted. It needs base R only.

## Usage

``` r
read_bibtex(file = NULL, text = NULL, cited_by = NULL)
```

## Arguments

- file:

  Path to a `.bib` file.

- text:

  BibTeX as a character string, the other way to supply it, for example
  an entry pasted from a reference database.

- cited_by:

  Optional `cited_by` targets given to every entry read, see
  [`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md).

## Value

A list of `sf_reference` objects, named by citation key. An entry that
fails to parse is skipped with a warning naming it. A key used by more
than one entry is an error that names every repeated key. Entries may be
written `@article{key, ...}` or `@article(key, ...)`.

## See also

Other Plan functions:
[`sframe_add_references()`](https://surveyframe.org/reference/sframe_add_references.md),
[`sframe_bibliography()`](https://surveyframe.org/reference/sframe_bibliography.md),
[`sframe_get_references()`](https://surveyframe.org/reference/sframe_get_references.md),
[`sframe_plan()`](https://surveyframe.org/reference/sframe_plan.md),
[`sframe_plan<-()`](https://surveyframe.org/reference/sframe_plan-set.md),
[`sframe_reference()`](https://surveyframe.org/reference/sframe_reference.md),
[`sframe_sample_size_plan()`](https://surveyframe.org/reference/sframe_sample_size_plan.md)

## Examples

``` r
refs <- read_bibtex(text = "@article{cronbach_1951,
  author  = {Cronbach, Lee J.},
  title   = {Coefficient alpha and the internal structure of tests},
  journal = {Psychometrika},
  year    = {1951},
  volume  = {16},
  number  = {3},
  pages   = {297--334}
}")
names(refs)
```
