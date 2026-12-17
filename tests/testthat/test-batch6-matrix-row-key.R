# tests/testthat/test-batch6-matrix-row-key.R
# Finding 99. The matrix_likert demo keyed its fourth row "Reading materials",
# so its column held a space and R users had to quote it with backticks. The
# row is now keyed reading and row_labels shows it as Reading materials
# wherever people read it.

ml_demo <- function() sframe_demo("matrix_likert", preview = FALSE)
ml_item <- function(dm) {
  Filter(function(i) identical(i$type, "matrix"), dm$instrument$items)[[1]]
}

test_that("every matrix_likert column is a syntactic R name", {
  dm <- ml_demo()
  cols <- grep("^session__", names(dm$responses), value = TRUE)
  expect_identical(cols, c("session__Lectures", "session__Seminars",
                           "session__Assessment", "session__reading"))
  expect_identical(make.names(names(dm$responses)), names(dm$responses))
})

test_that("the reading row reads as Reading materials", {
  dm <- ml_demo()
  item <- ml_item(dm)
  expect_identical(sframe_matrix_row_text(item),
                   c("Lectures", "Seminars", "Assessment", "Reading materials"))
  lookup <- sframe_label_lookup(dm$instrument)
  expect_match(lookup[["session__reading"]], "Reading materials$")
  expect_match(lookup[["session__Lectures"]], "Lectures$")
})

test_that("a row with no row_labels entry keeps its own key text", {
  item <- list(type = "matrix", matrix_items = c("a_b", "c"),
               row_labels = list(c = "See"))
  expect_identical(sframe_matrix_row_text(item), c("a_b", "See"))
  expect_identical(sframe_matrix_row_text(list(matrix_items = "x")), "x")
})

test_that("the survey, the Studio counts and the matrix chart show the label", {
  dm <- ml_demo()
  item <- ml_item(dm)
  cs <- Filter(function(c) identical(c$id, item$choice_set),
               dm$instrument$choices)[[1]]
  html <- as.character(sframe_render_input(item, stats::setNames(list(cs), cs$id)))
  expect_match(html, ">Reading materials<", fixed = TRUE)
  expect_false(grepl(">reading<", html, fixed = TRUE))
  counts <- sframe_studio_matrix_counts(item, dm$responses, cs)
  expect_identical(unique(counts$row), as.character(item$matrix_items))
  expect_identical(unique(counts$row_label),
                   c("Lectures", "Seminars", "Assessment", "Reading materials"))
  skip_if_not_installed("ggplot2")
  b <- ggplot2::ggplot_build(sframe_plot_likert_matrix(item, dm$responses, cs))
  labs <- unlist(lapply(b$layout$panel_params, function(p) {
    c(p$y$get_labels(), p$x$get_labels())
  }))
  expect_true("Reading materials" %in% labs)
})

test_that("matrix_likert exports to SPSS with no renamed columns", {
  skip_if_not_installed("haven")
  dm <- ml_demo()
  path <- tempfile(fileext = ".sav")
  expect_no_message(out <- export_responses(dm$responses, dm$instrument, path))
  expect_null(attr(out, "renamed"))
})
