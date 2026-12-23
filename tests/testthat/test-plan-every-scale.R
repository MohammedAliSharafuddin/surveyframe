# tests/testthat/test-plan-every-scale.R
#
# A scale method declared with no variables runs on every scale, and the
# Variables cell of the declared plan was left blank for it, as if the
# question used nothing. The cell now names the scales it covers.

test_that("a scale method with no variables names every scale in the plan table", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  tbl <- sframe_codebook(d$instrument)$plan_table
  m <- tbl$method
  scale_rows <- m %in% c("scale_descriptives", "reliability_alpha", "reliability_omega", "item_diagnostics")
  expect_true(any(scale_rows))
  ids <- vapply(sframe_get_scales(d$instrument), function(s) s$id, character(1))
  for (v in tbl$variables[scale_rows]) {
    expect_true(nzchar(v))
    for (id in ids) expect_match(v, id, fixed = TRUE)
  }
  declared <- surveyframe:::sframe_studio_declared_plan(d$instrument)
  expect_true(all(nzchar(declared$Variables[scale_rows])))
})

test_that("declared variables are shown as before", {
  d <- sframe_demo("two_group", preview = FALSE)
  plan <- sframe_plan(d$instrument)
  tbl <- sframe_codebook(d$instrument)$plan_table
  for (k in seq_along(plan)) {
    v <- surveyframe:::sframe_analysis_vars(plan[[k]])
    if (length(v)) expect_identical(tbl$variables[k], paste(v, collapse = ", "))
  }
})

test_that("the plan document gives the scales too", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  blocks <- surveyframe:::sframe_plan_blocks(d$instrument)
  txt <- paste(unlist(lapply(blocks, function(b) b$text)), collapse = "\n")
  expect_match(txt, "Every scale: ", fixed = TRUE)
})
