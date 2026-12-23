# tests/testthat/test-static-row-labels.R
#
# A matrix row's text was also its column name, so translating a row renamed
# its column and 2 language versions of 1 instrument stored different
# columns. row_labels, keyed by the row as matrix_items names it, shows the
# row in the survey's language and leaves the key and the column alone. The
# RG4 DEMATEL panel needed it for its Arabic form (2026-12-17). Runs the
# page's own renderItem() under V8.

labelled_instrument <- function(row_labels = NULL) {
  cs <- sframe_choice_set("inf5", 0:4, c("0", "1", "2", "3", "4"))
  mx <- sframe_item("mx", "Influence", type = "matrix", choice_set = "inf5",
                    matrix_items = c("DR1 Cost", "DR2 Speed"))
  inst <- sframe_instrument("Labelled", components = list(cs, mx))
  inst$meta$languages <- "ar"
  k <- which(vapply(inst$items, function(i) identical(i$id, "mx"), logical(1)))
  inst$items[[k]]$row_labels <- row_labels
  inst
}

ar_labels <- list(`DR1 Cost` = "DR1 التكلفة",
                  `DR2 Speed` = "DR2 السرعة")

test_that("a matrix row shows its label and keeps its key as the column", {
  html <- static_render_item(static_survey_context(labelled_instrument(ar_labels)), "mx")
  expect_match(html, paste0("<td class=\"rl\">", ar_labels[[1]], "</td>"), fixed = TRUE)
  expect_match(html, paste0("aria-label=\"", ar_labels[[2]], ": "), fixed = TRUE)
  expect_match(html, "name=\"mx__DR1 Cost\"", fixed = TRUE)
  expect_false(grepl("<td class=\"rl\">DR1 Cost</td>", html, fixed = TRUE))
})

test_that("a row with no label shows its own text", {
  html <- static_render_item(static_survey_context(
    labelled_instrument(ar_labels[1])), "mx")
  expect_match(html, "<td class=\"rl\">DR2 Speed</td>", fixed = TRUE)
})

test_that("2 language versions store the same columns", {
  expect_identical(
    surveyframe:::sframe_item_expansion_columns(labelled_instrument(ar_labels)),
    surveyframe:::sframe_item_expansion_columns(labelled_instrument()))
})

test_that("row_labels survives a write and a read", {
  p <- tempfile(fileext = ".sframe")
  on.exit(unlink(p), add = TRUE)
  write_sframe(labelled_instrument(ar_labels), p)
  back <- read_sframe(p)
  expect_identical(back$items[[1]]$row_labels, ar_labels)
})

test_that("validate_sframe() names a label for a row the matrix lacks", {
  expect_true(validate_sframe(labelled_instrument(ar_labels))$valid)
  v <- validate_sframe(labelled_instrument(list(`DR9 Other` = "x")), strict = FALSE)
  expect_false(v$valid)
  expect_match(paste(unlist(v), collapse = " "), "\"DR9 Other\", which the matrix has no row for",
               fixed = TRUE)
  v <- validate_sframe(labelled_instrument(list(`DR1 Cost` = c("a", "b"))), strict = FALSE)
  expect_match(paste(unlist(v), collapse = " "), "1 piece of text", fixed = TRUE)
})

test_that("row_labels given as a named character vector survives a write and a read", {
  # validate_sframe() accepts the vector form, and write_sframe() wrote it
  # as an array with its names dropped, so read_sframe() refused the file.
  p <- tempfile(fileext = ".sframe")
  on.exit(unlink(p), add = TRUE)
  vec <- unlist(ar_labels)
  inst <- labelled_instrument(vec)
  expect_true(validate_sframe(inst)$valid)
  write_sframe(inst, p)
  back <- read_sframe(p)
  expect_identical(back$items[[1]]$row_labels, ar_labels)
})

test_that("SurveyBuilder drops the label of a matrix row that is renamed or removed", {
  # The builder kept row_labels keyed by the old row text, and R then
  # refused the saved file for a label naming a row the matrix lacks.
  ctx <- builder_context()
  inst <- labelled_instrument(ar_labels)
  inst$meta$title <- "Labelled rows"
  builder_open(ctx, inst, new_instrument = TRUE)
  ctx$eval("selId = 'mx'; document.getElementById('fi-mrows').value = 'DR1 Cost\\nDR2 Pace';")
  ctx$call("updF", "fi-mrows")
  back <- read_sframe(builder_save(ctx))
  k <- which(vapply(back$items, function(i) identical(i$id, "mx"), logical(1)))
  expect_identical(back$items[[k]]$matrix_items, c("DR1 Cost", "DR2 Pace"))
  expect_identical(back$items[[k]]$row_labels, ar_labels[1])
})
