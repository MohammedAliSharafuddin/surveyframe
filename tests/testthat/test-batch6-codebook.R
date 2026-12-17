# tests/testthat/test-batch6-codebook.R
# Walkthrough finding 94: the Codebook screen printed Reverse and Required as
# FALSE and listed a matrix question without the 4 rows a data file holds.

test_that("the codebook names each matrix row's data column", {
  d <- sframe_demo("matrix_likert", preview = FALSE)
  cb <- sframe_codebook(d$instrument)
  m <- Filter(function(i) identical(i$type, "matrix"), d$instrument$items)[[1]]
  expect_identical(cb$matrix_rows$column, sframe_matrix_row_columns(m))
  expect_identical(cb$matrix_rows$row_label, sframe_matrix_row_text(m))
  shown <- sframe_codebook_items_display(cb)
  at <- which(shown$id == m$id)
  expect_identical(shown$id[at + seq_along(m$matrix_items)],
                   sframe_matrix_row_columns(m))
  expect_true(all(shown$type[at + seq_along(m$matrix_items)] == "Matrix row"))
  expect_identical(nrow(shown), nrow(cb$items_table) + length(m$matrix_items))
})

test_that("Reverse and Required read Yes or No", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  shown <- sframe_codebook_items_display(sframe_codebook(d$instrument))
  expect_true(all(shown$reverse %in% c("Yes", "No")))
  expect_true(all(shown$required %in% c("Yes", "No")))
  expect_true(any(shown$reverse == "Yes"))
})

test_that("an instrument with no matrix has an empty matrix_rows table", {
  cb <- sframe_codebook(sframe_demo("two_group", preview = FALSE)$instrument)
  expect_identical(nrow(cb$matrix_rows), 0L)
  expect_named(cb$matrix_rows, c("item_id", "column", "row_label"))
})

test_that("the Quarto codebook spells Reverse and Required as the built-in one does", {
  d <- sframe_demo("two_group")
  q <- sframe_report_content(d$instrument)$codebook_items
  b <- sframe_codebook_items_display(sframe_codebook(d$instrument))
  expect_false(anyNA(q$Reverse))
  expect_false(anyNA(q$Required))
  expect_identical(q$Reverse, b$reverse)
  expect_identical(q$Required, b$required)
  expect_true(all(q$Required %in% c("Yes", "No")))
})
