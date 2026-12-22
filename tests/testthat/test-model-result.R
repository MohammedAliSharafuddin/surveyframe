# tests/testthat/test-model-result.R

# The result shape every model family shares: declared thresholds, the
# checks table, the status of a result that is not usable, and the fitted
# object kept out of the plain data.

test_that("a block's declared thresholds replace the family defaults", {
  th <- sframe_model_thresholds("cfa", list(cfi = 0.90, rmsea = list(value = 0.08)))
  expect_identical(th$cfi$value, 0.90)
  expect_true(th$cfi$declared)
  expect_identical(th$rmsea$value, 0.08)
  expect_identical(th$srmr$value, 0.08)
  expect_null(th$srmr$declared)
  expect_error(sframe_model_thresholds("cfa", list(cfi = "high")), "1 number",
               class = "sframe_validation_error")
  expect_error(sframe_model_thresholds("cfa", list(r2 = 0.2)), "no threshold 'r2'",
               class = "sframe_validation_error")
  expect_identical(sframe_model_thresholds("pls_sem")$loading$value, 0.708)
})

test_that("a check reads met, missed or not applicable, never met for a missing value", {
  th <- sframe_model_thresholds("cfa")
  expect_identical(sframe_model_check_row("cfi", "", 0.96, th$cfi)$status, "met")
  expect_identical(sframe_model_check_row("cfi", "", 0.94, th$cfi)$status, "missed")
  expect_identical(sframe_model_check_row("rmsea", "", 0.06, th$rmsea)$status, "met")
  expect_identical(sframe_model_check_row("htmt", "a, b", 0.85, th$htmt)$status, "missed")
  expect_identical(sframe_model_check_row("cfi", "", NA, th$cfi)$status, "not applicable")
  expect_identical(sframe_model_check_row("cfi", "", NULL, th$cfi)$status, "not applicable")
})

test_that("a result keeps its fitted object out of the plain data", {
  fit <- structure(list(big = 1:10), class = "some_fit")
  r <- sframe_new_model_result("cfa", "m1", fit = fit,
                               apa = "CFI = .96")
  expect_s3_class(r, c("sframe_cfa_result", "sframe_model_result"))
  expect_identical(sframe_runtime(r, "fit"), fit)
  json <- jsonlite::toJSON(unclass(r), auto_unbox = TRUE, null = "null")
  expect_false(grepl("big", json))
  expect_output(print(r), "Confirmatory factor analysis 'm1'")
})

test_that("a result that is not usable says why and prints no estimates", {
  r <- sframe_new_model_result("cfa", "m1", status = "not_converged",
                               diagnostics = list(error = "lavaan did not converge."),
                               apa = "chi-square = 3")
  out <- capture.output(print(r))
  expect_true(any(grepl("Not a usable result \\(not converged\\): lavaan did not converge", out)))
  expect_false(any(grepl("chi-square", out)))
  expect_error(sframe_new_model_result("cfa", status = "fine"))
})
