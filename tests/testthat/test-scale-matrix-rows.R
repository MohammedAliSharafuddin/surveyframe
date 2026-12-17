# tests/testthat/test-scale-matrix-rows.R
# A scale scores a matrix question through its rows. Each row is a column of
# its own, <matrix id>__<row>, answered with 1 number on the matrix's choice
# set, so a scale lists the row columns it scores. The bare matrix id has no
# single number and is still refused, with the rows to list instead.

matrix_rows <- c("session__Lectures", "session__Seminars",
                 "session__Assessment", "session__Reading materials")

matrix_demo <- function() sframe_demo("matrix_likert", preview = FALSE)

with_scale <- function(instrument, scale) {
  instrument$scales <- list(scale)
  instrument
}

test_that("a scale listing matrix rows validates", {
  dm <- matrix_demo()
  ins <- with_scale(dm$instrument, sframe_scale("course", "Course rating", items = matrix_rows))
  v <- validate_sframe(ins, strict = FALSE)
  expect_true(sframe_is_valid(v), info = paste(unlist(sframe_problems(v)), collapse = " "))
})

test_that("sframe_instrument() accepts a scale listing matrix rows", {
  dm <- matrix_demo()
  comps <- c(dm$instrument$choices, dm$instrument$items,
             list(sframe_scale("course", "Course rating", items = matrix_rows)))
  ins <- sframe_instrument("Matrix scale", components = comps)
  expect_identical(ins$scales[[1]]$items, matrix_rows)
})

test_that("score_scales() scores matrix rows from the demo responses", {
  dm <- matrix_demo()
  ins <- with_scale(dm$instrument, sframe_scale("course", "Course rating", items = matrix_rows))
  resp <- dm$responses
  scored <- score_scales(resp, ins)
  expect_equal(scored$course, unname(rowMeans(as.matrix(resp[, matrix_rows]))))

  ins3 <- with_scale(dm$instrument,
                     sframe_scale("course", "Course rating", items = matrix_rows, min_valid = 3L))
  m <- as.matrix(resp[, matrix_rows])
  expected <- rowMeans(m, na.rm = TRUE)
  expected[rowSums(!is.na(m)) < 3] <- NA
  expect_equal(score_scales(resp, ins3)$course, unname(expected))
})

test_that("a matrix row reverses on the matrix's choice set", {
  dm <- matrix_demo()
  ins <- with_scale(dm$instrument,
                    sframe_scale("course", "Course rating", items = matrix_rows,
                                 reverse_items = "session__Assessment"))
  expect_true(sframe_is_valid(validate_sframe(ins, strict = FALSE)))
  resp <- dm$responses
  m <- as.matrix(resp[, matrix_rows])
  m[, "session__Assessment"] <- 6 - m[, "session__Assessment"]
  expect_equal(score_scales(resp, ins)$course, unname(rowMeans(m)))
})

test_that("reliability and item results read matrix rows", {
  dm <- matrix_demo()
  ins <- with_scale(dm$instrument,
                    sframe_scale("course", "Course rating", items = matrix_rows,
                                 reverse_items = "session__Assessment"))
  rel <- sframe_reliability_results(dm$responses, ins)
  expect_true(is.data.frame(rel) || is.list(rel))
  it <- as.data.frame(sframe_item_results(dm$responses, ins))
  expect_setequal(as.character(it$item_id[it$scale_id == "course"]), matrix_rows)
  # The floor and ceiling read the matrix's choice set, 1 to 5.
  expect_false(anyNA(it$floor_prop))
  expect_false(anyNA(it$ceiling_prop))
})

test_that("a bare matrix id in a scale is refused and the rows are named", {
  dm <- matrix_demo()
  bad <- with_scale(dm$instrument, sframe_scale("course", "Course rating",
                                                items = c("session", "attention")))
  v <- validate_sframe(bad, strict = FALSE)
  expect_false(sframe_is_valid(v))
  msg <- paste(unlist(sframe_problems(v)), collapse = " ")
  expect_match(msg, "lists item 'session', a matrix item", fixed = TRUE)
  expect_match(msg, "'session__Lectures'", fixed = TRUE)
  expect_match(msg, "'session__Reading materials'", fixed = TRUE)
})

test_that("a scale listing a row the matrix does not have is reported", {
  dm <- matrix_demo()
  bad <- with_scale(dm$instrument, sframe_scale("course", "Course rating",
                                                items = c(matrix_rows[1:2], "session__Labs")))
  v <- validate_sframe(bad, strict = FALSE)
  expect_false(sframe_is_valid(v))
  expect_match(paste(unlist(sframe_problems(v)), collapse = " "),
               "references unknown item: session__Labs", fixed = TRUE)
})

test_that("a scale lists rows of a matrix only, never of a ranking or multiple choice", {
  items <- list(
    sframe_item("rk", "Rank these", type = "ranking", choice_set = "opts"),
    sframe_item("mx", "Rate these", type = "matrix", choice_set = "opts",
                matrix_items = c("a", "b")))
  expect_identical(surveyframe:::sframe_scale_entry_ids(items), c("mx__a", "mx__b"))
  expect_null(surveyframe:::sframe_scale_entry_item(items, "rk__1"))
  expect_identical(surveyframe:::sframe_scale_entry_item(items, "mx__b")$id, "mx")
})

test_that("SurveyBuilder offers matrix rows in the scale dialog and saves a valid scale", {
  ctx <- builder_context()
  builder_open(ctx, matrix_demo()$instrument)
  ctx$call("openScaleModal")
  cbs <- ctx$get("document.getElementById('scItemCBs').innerHTML")
  for (r in matrix_rows) expect_match(cbs, paste0("value=\"", r, "\""), fixed = TRUE)
  expect_false(grepl("value=\"session\"", cbs, fixed = TRUE))
  ctx$eval("document.getElementById('sc-id').value = 'course';
            document.getElementById('sc-lbl').value = 'Course rating';")
  ctx$eval(sprintf("__registerSelector('#scItemCBs input:checked', [%s]);",
                   paste0("__mkControl('", matrix_rows, "')", collapse = ", ")))
  ctx$call("saveScale")
  ins <- read_sframe(builder_save(ctx))
  expect_identical(ins$scales[[1]]$items, matrix_rows)
  expect_true(sframe_is_valid(validate_sframe(ins, strict = FALSE)))
})

test_that("SurveyBuilder keeps a scale's matrix rows in step with the matrix", {
  ctx <- builder_context()
  ins <- with_scale(matrix_demo()$instrument,
                    sframe_scale("course", "Course rating", items = matrix_rows,
                                 reverse_items = "session__Assessment"))
  ins$meta$title <- "Course rating scale"
  builder_open(ctx, ins, new_instrument = TRUE)
  ctx$call("renameItemRefs", "session", "grid")
  expect_identical(ctx$get("S.scales[0].items"), sub("^session", "grid", matrix_rows))
  expect_identical(ctx$get("S.scales[0].reverse_items"), "grid__Assessment")
  # A row taken off the matrix leaves the scale.
  ctx$eval("selId = 'grid'; document.getElementById('fi-mrows').value = 'Lectures\\nSeminars\\nReading materials';")
  ctx$call("updF", "fi-mrows")
  expect_identical(ctx$get("S.scales[0].items"),
                   c("grid__Lectures", "grid__Seminars", "grid__Reading materials"))
  expect_length(ctx$get("S.scales[0].reverse_items"), 0)
  # Deleting the matrix takes its rows out of the scale.
  ctx$call("rmItem", "grid")
  expect_length(ctx$get("S.scales[0].items"), 0)
})

test_that("SurveyStudio offers matrix rows, not the bare matrix, for a scale", {
  src <- paste(readLines(system.file("shiny", "app.R", package = "surveyframe"), warn = FALSE),
               collapse = "\n")
  expect_true(grepl("sframe_scale_entry_ids(rv$builder$items)", src, fixed = TRUE))
})

test_that("deleting a matrix in SurveyStudio takes its rows out of the scale", {
  skip_if_not_installed("shiny")
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  state <- list(items = matrix_demo()$instrument$items, branching = list(), checks = list(),
                scales = list(sframe_scale("course", "Course rating",
                                           items = c(matrix_rows, "attention"),
                                           reverse_items = "session__Assessment")))
  out <- env$drop_item_from_builder(state, "session")
  expect_identical(out$scales[[1]]$items, "attention")
  expect_length(out$scales[[1]]$reverse_items, 0)
})
