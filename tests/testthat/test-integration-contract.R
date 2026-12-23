# tests/testthat/test-integration-contract.R
#
# inst/integration_contract.json names the functions other programs call,
# with their arguments in order and their defaults. A change to any of them
# fails here, so it is made on purpose: regenerate the file with
# data-raw/build_integration_contract.R and say it in NEWS.md.

contract <- function() {
  jsonlite::fromJSON(system.file("integration_contract.json", package = "surveyframe"),
                     simplifyVector = FALSE)
}

test_that("every contract function exists, exported, with the arguments the contract lists", {
  ct <- contract()
  expect_identical(ct$contract, "surveyframe integration contract")
  exports <- getNamespaceExports("surveyframe")
  for (fn in ct$functions) {
    expect_true(fn$name %in% exports, info = fn$name)
    fm <- formals(get(fn$name, envir = asNamespace("surveyframe")))
    expect_identical(names(fm), vapply(fn$arguments, `[[`, "", "name"), info = fn$name)
    live <- lapply(names(fm), function(a) {
      if (identical(fm[[a]], quote(expr = ))) NULL else paste(deparse(fm[[a]]), collapse = " ")
    })
    expect_identical(live, lapply(fn$arguments, `[[`, "default"), info = fn$name)
  }
})

test_that("the contract functions return the classes it lists", {
  ct <- contract()
  ret <- stats::setNames(vapply(ct$functions, `[[`, "", "returns"), vapply(ct$functions, `[[`, "", "name"))
  d <- sframe_demo("two_group")
  expect_s3_class(d$instrument, ret[["read_sframe"]])
  expect_s3_class(validate_sframe(d$instrument, strict = FALSE), ret[["validate_sframe"]])
  res <- run_analysis_plan(d$responses, d$instrument)
  expect_s3_class(res, ret[["run_analysis_plan"]])
  expect_s3_class(sframe_method_registry(), ret[["sframe_method_registry"]])
  expect_s3_class(sframe_number_check("t(58) = 2.10", res), ret[["sframe_number_check"]])
  expect_s3_class(sframe_ai_log(), ret[["sframe_ai_log"]])
  expect_type(sframe_author_declaration(sframe_ai_log()), ret[["sframe_author_declaration"]])
  dir <- tempfile("contract")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  expect_s3_class(sframe_bundle(dir, d$instrument, d$responses), ret[["sframe_bundle"]])
  expect_s3_class(verify_bundle(dir), ret[["verify_bundle"]])
})
