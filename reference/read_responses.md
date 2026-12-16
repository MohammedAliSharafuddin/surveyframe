# Read and validate survey responses

Loads survey response data and checks that it conforms to the instrument
specification. Column names in the response file must match item IDs
defined in the instrument. Non-item columns are allowed only when
declared through `respondent_id`, `submitted_at` or `meta_cols`.

## Usage

``` r
read_responses(
  x,
  instrument,
  respondent_id = NULL,
  submitted_at = NULL,
  meta_cols = NULL,
  strict = TRUE,
  delim = NULL,
  values = c("warn", "error")
)
```

## Arguments

- x:

  A file path to a delimited text file, a `data.frame` or a `tibble`. An
  SPSS, Stata, SAS or Excel file is read with haven or readxl first and
  passed in as a data frame; a path to one is refused with that advice.

- instrument:

  An `sframe` object created by
  [`sframe_instrument()`](https://surveyframe.org/reference/sframe_instrument.md).

- respondent_id:

  Character or NULL. The name of the column containing unique respondent
  identifiers. If NULL, no respondent ID column is expected.

- submitted_at:

  Character or NULL. The name of the column containing submission
  timestamps. The metadata columns surveyframe's own collectors write,
  `respondent_id`, `response_id`, `started_at` and `submitted_at`, are
  recognised without being declared: a file this package collected reads
  back without naming the columns it wrote. Anything else outside the
  instrument still has to be declared, or `strict = FALSE` used.

- meta_cols:

  Character vector or NULL. Additional column names, outside the item
  IDs, to retain (for example, condition assignment or source URL).

- strict:

  Logical. When `TRUE` (default), a column outside the declared item
  IDs, their expansion columns and the metadata columns is an error,
  naming the columns. When `FALSE`, such columns are kept, placed last,
  with a warning. `strict` concerns the file's columns only. Values are
  governed by `values`.

- delim:

  `NULL` (default), `","`, `";"` or `"\t"`. The field separator of a
  file. When `NULL` it is detected from the header line as a comma,
  semicolon or tab, and a message names the separator when it is not a
  comma. A semicolon file is read the way Excel writes one in a comma
  decimal locale, so a comma is the decimal mark in its numeric columns
  (`3,5` reads as 3.5). A byte order mark is ignored. Not used for data
  frames.

- values:

  `"warn"` (default) or `"error"`. What a value the codebook does not
  accept does (see Codebook check): an undeclared code, a value outside
  the limits, a fraction on a whole-number scale, a label typed as a
  code, a word in a numeric item's column, a repeated respondent id or a
  time that cannot be read. Under `"warn"` the file loads with 1
  warning, the problems are listed in
  `attr(responses, "sframe_problems")`, and every analysis treats those
  values as missing and says how many it set aside. Under `"error"` the
  read stops, naming the first few. Trimmed spaces never stop a read.

## Value

A `data.frame` with columns ordered as: metadata columns first, then
item columns in instrument order, each item followed by its expansion
columns, then any undeclared columns kept under `strict = FALSE`. To
keep an extra column under `strict = TRUE`, name it in `meta_cols` or
select the columns you need before reading.

## Columns

A single-answer item has 1 column named by its ID. A matrix, ranking,
multiple-choice or decision item has 1 column per row, option, pair or
criterion, named `item__sub`, and each is checked: a battery with some
of its columns absent is reported by name. Two columns with the same
name are refused, since one would otherwise be lost.

A choice set with `allow_other` ("Other, please specify") adds
`<id>__other_text` to a single choice item, whose own column then holds
the code `"other"` when Other is chosen, and `<id>__other` (1 or 0) and
`<id>__other_text` to a multiple choice item.

A Qualtrics CSV export is read as it comes. Its 2 rows under the column
names, the question text and the import codes, are dropped with a
message, and Qualtrics's own columns, such as `StartDate` and
`ResponseId`, are kept as metadata. Give each Qualtrics question the
item's ID as its export tag and export numeric values, so the columns
and codes match the instrument.

## Records

Every row of a file must have as many fields as its header. When every
data row has exactly 1 field more and that field is empty in all of
them, as a trailing separator gives, the field is dropped with a
message. Any other row of a different width is refused, naming the
lines, since reading it would move answers into the wrong columns. In a
file of 1 column, a blank line is a respondent who left the question
unanswered, so it is kept as a missing answer, except after the last
line that holds anything.

## Values

A CSV file is read as text, so identifiers such as `001`, dates and text
answers arrive exactly as written, a literal `NA` included. Columns of
items with numeric responses (numeric, slider and rating items, choice
items whose codes are all numbers, and ranking, multiple-choice and
decision expansion columns) are then converted to numbers, with an empty
cell or `NA` read as missing. In the column of a numeric, slider or
rating item, a value that is not a number (`"ten"`) is read as missing
and listed as a problem with its row (see Codebook check). Any other
column that does not convert cleanly is kept as text, with a warning
naming the column and up to 3 of the values. In every column, a blank
answer (an empty cell, or only spaces) is missing, and a factor column
of a data frame becomes text. The column of a single choice item that
allows Other, and every `<id>__other_text` column, stay text. Data
frames go through the same conversion, so a CSV file and a data frame
holding the same responses read the same.

## Codebook check

Every coded value is then checked against the instrument
([`sframe_response_problems()`](https://surveyframe.org/reference/sframe_response_problems.md)):
a code the choice set does not declare, a label typed in place of its
code, a fraction on a scale of whole numbers, a value outside a numeric,
slider or rating item's limits, and a value in such an item's column
that is not a number. A respondent id given more than once, a start or
submission time that cannot be read, and a submission before its start
are checked too. The problems are returned as a table (column, problem,
value, count, rows) in `attr(responses, "sframe_problems")`, with 1
warning summarising them, and the file loads. With `values = "error"`
any of these problems stops the read instead, naming the first few.
Nothing is recoded but spaces around a code (`"online "` is read as
`"online"`, and listed); text answers keep their spaces. Every analysis
treats a value the check names as missing and says how many it set
aside, as
[`score_scales()`](https://surveyframe.org/reference/score_scales.md)
does.

A code declared in a scale's choices is scored as a value. Leave
non-substantive answers out of the scale's choices, or treat them as
missing before scoring.

## See also

[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md),
[`score_scales()`](https://surveyframe.org/reference/score_scales.md)

Other Collect functions:
[`export_google_sheet()`](https://surveyframe.org/reference/export_google_sheet.md),
[`export_responses()`](https://surveyframe.org/reference/export_responses.md),
[`export_survey()`](https://surveyframe.org/reference/export_survey.md),
[`read_sheet_responses()`](https://surveyframe.org/reference/read_sheet_responses.md),
[`sframe_missing_data_results()`](https://surveyframe.org/reference/sframe_missing_data_results.md),
[`sframe_outlier_results()`](https://surveyframe.org/reference/sframe_outlier_results.md),
[`sframe_plan_quality()`](https://surveyframe.org/reference/sframe_plan_quality.md),
[`sframe_quality_results()`](https://surveyframe.org/reference/sframe_quality_results.md),
[`sframe_response_problems()`](https://surveyframe.org/reference/sframe_response_problems.md),
[`sframe_survey_server()`](https://surveyframe.org/reference/sframe_survey_server.md),
[`sframe_survey_ui()`](https://surveyframe.org/reference/sframe_survey_ui.md)

## Examples

``` r
responses <- read_responses(
  x = system.file("extdata", "demos", "two_group_responses.csv",
                  package = "surveyframe"),
  instrument = read_sframe(
    system.file("extdata", "demos", "two_group.sframe",
                package = "surveyframe")
  ),
  respondent_id = "respondent_id",
  submitted_at = "submitted_at",
  meta_cols = "started_at"
)
head(responses[, c("respondent_id", "format", "sessions_attended")])

# Values the codebook does not accept load with a warning and are listed
# here. Read with values = "error" to stop on them instead.
attr(responses, "sframe_problems")
```
