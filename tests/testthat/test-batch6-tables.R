# tests/testthat/test-batch6-tables.R
#
# Findings 87, 88 and 89 from the preview retest of the matrix_likert demo.
# 87: the report's cross table had no row labels, though Analyse showed them.
# They now head their column with the row question.
# 88: a frequency table ended with a row of 2 under no Value or Code, with
# nothing saying these were the missing answers.
# 89: a kurtosis of -0.0004 widened its column, so every kurtosis printed to
# 4 decimals beside a skewness at 2.

batch6_demo <- function() sframe_demo("matrix_likert", preview = FALSE)

batch6_block <- function(d, id) {
  Filter(function(b) identical(b$id, id), d$instrument$analysis_plan)[[1]]
}

test_that("a cross table keeps its row labels in every report engine", {
  d <- batch6_demo()
  r <- sframe_run_one_block_core(batch6_block(d, "RQ3"), d$responses, d$instrument)
  expect_identical(rownames(r$table), c("In person", "Online"))

  shared <- sframe_report_result_table(r$table)
  # Headed by the row question, since an APA table has no empty heading.
  stub <- attr(r$table, "sframe_stub")
  expect_true(is.character(stub) && nzchar(trimws(stub)))
  expect_identical(names(shared)[1], stub)
  expect_identical(shared[[1]], c("In person", "Online"))

  html <- sframe_format_result(r, d$responses, d$instrument, format = "html")
  expect_match(paste(html$html %||% "", collapse = ""), "In person", fixed = TRUE)
  expect_identical(html$table[[1]], c("In person", "Online"))

  # The Quarto engine prints the table its sections print.
  env <- sframe_report_data(instrument = d$instrument, data = d$responses)
  expect_identical(env$sf_result_table(r$table)[[1]], c("In person", "Online"))

  # Without a recorded row question the heading is Category.
  bare <- data.frame(n = 1:2, row.names = c("p", "q"))
  expect_identical(names(sframe_report_result_table(bare)), c("Category", "n"))
  # A table with plain row numbers gains no column.
  plain <- data.frame(a = 1:2, b = 3:4)
  expect_identical(sframe_report_result_table(plain), plain)
  # Nor does one whose row names repeat a column.
  rep_rows <- data.frame(Scale = c("x", "y"), alpha = c(.8, .9), row.names = c("x", "y"))
  expect_identical(names(sframe_report_result_table(rep_rows)), c("Scale", "alpha"))
})

test_that("the missing row of a frequency table says it is missing", {
  d <- batch6_demo()
  r <- sframe_run_one_block_core(batch6_block(d, "RQ2"), d$responses, d$instrument)
  last <- r$table[nrow(r$table), ]
  expect_identical(last$Value, "Missing")
  expect_true(is.na(last$Code))
  expect_true(is.na(last$Percent))
  expect_identical(last$Frequency, as.integer(r$missing))
  cells <- sframe_apa_cells(sframe_report_result_table(r$table))
  expect_identical(cells$Value[nrow(cells)], "Missing")
  # The answered rows keep their labels.
  expect_identical(r$table$Value[1], "Poor")
})

test_that("skewness and kurtosis keep 2 decimals when a value rounds to 0", {
  tbl <- data.frame(Variable = c("Lectures", "Seminars"),
                    Mean = c(3.9, 3.2),
                    Skewness = c(-0.6444, -0.247516),
                    Kurtosis = c(-0.418756, -0.000402941))
  cells <- sframe_apa_cells(tbl)
  expect_identical(cells$Kurtosis, c("-0.42", "0.00"))
  expect_identical(cells$Skewness, c("-0.64", "-0.25"))
  # Other columns still widen, so a nonzero value never reads as 0.00.
  other <- sframe_apa_cells(data.frame(Mean = c(1.5, 0.0004)))
  expect_identical(other$Mean, c("1.5000", "0.0004"))
})
