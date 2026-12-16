# tests/testthat/test-omega-gparotation.R
#
# psych::omega() stops without GPArotation. The reliability result then
# names the package and how to install it, and the APA line never carries
# psych's own message.

test_that("omega without GPArotation names the package and how to install it", {
  skip_if_not_installed("psych")
  local_mocked_bindings(sframe_has_package = function(package) {
    if (identical(package, "GPArotation")) FALSE else requireNamespace(package, quietly = TRUE)
  })
  d <- sframe_demo("likert_scale", preview = FALSE)
  expect_no_warning(rr <- sframe_reliability_results(d$responses, d$instrument))
  s <- rr[[1]]
  expect_null(s$omega_t)
  expect_match(s$omega_note, "GPArotation package, which is not installed", fixed = TRUE)
  expect_match(s$omega_note, "install.packages(\"GPArotation\")", fixed = TRUE)
  expect_false(grepl("I am sorry", s$omega_note, fixed = TRUE))
  expect_true(is.numeric(s$alpha))
})

test_that("the omega APA line names GPArotation, not psych's message", {
  skip_if_not_installed("psych")
  local_mocked_bindings(sframe_has_package = function(package) {
    if (identical(package, "GPArotation")) FALSE else requireNamespace(package, quietly = TRUE)
  })
  d <- sframe_demo("likert_scale", preview = FALSE)
  rr <- sframe_reliability_results(d$responses, d$instrument)
  apa <- sframe_reliability_apa(sframe_result_from_report(rr, "reliability_omega"))$apa
  expect_match(apa, "GPArotation package", fixed = TRUE)
  expect_false(grepl("I am sorry", apa, fixed = TRUE))
  out <- paste(utils::capture.output(print(rr)), collapse = "\n")
  expect_match(out, "GPArotation", fixed = TRUE)
})

test_that("DESCRIPTION suggests GPArotation", {
  desc <- read.dcf(system.file("DESCRIPTION", package = "surveyframe"))
  expect_match(desc[1, "Suggests"], "GPArotation", fixed = TRUE)
})
