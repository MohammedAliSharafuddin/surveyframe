# tests/testthat/test-method-sources.R
# Every planned method names its source, or is on the list of methods that
# need none, and the plan, the References screen and the report cite the
# same works.

test_that("every method has a source or is on the list that needs none", {
  methods <- surveyframe:::sframe_dispatch_methods()
  none <- surveyframe:::.sframe_no_source_methods
  sourced <- vapply(methods, function(m) {
    length(surveyframe:::sframe_method_citation_keys(m)) > 0
  }, logical(1))
  expect_identical(methods[!sourced & !methods %in% none], character(0))
  # The list holds methods that exist, and none that has a source.
  expect_identical(setdiff(none, methods), character(0))
  expect_identical(intersect(none, methods[sourced]), character(0))
})

test_that("a work names only methods that exist, and a condition only methods it is used for", {
  known <- c(surveyframe:::sframe_dispatch_methods(), "scale_validity", "all")
  for (cit in surveyframe:::.sframe_citations) {
    expect_identical(setdiff(cit$use, known), character(0), info = cit$key)
    expect_identical(setdiff(names(cit$when) %||% character(0), cit$use), character(0), info = cit$key)
  }
})

test_that("a work tied to an option or a result is cited only when it applies", {
  keys <- surveyframe:::sframe_method_citation_keys
  expect_true("horn_1965" %in% keys("efa_solution"))
  expect_false("horn_1965" %in% keys("efa_solution", list(nfactors = 2)))
  expect_true("horn_1965" %in% keys("efa_readiness", list(nfactors = 2)))
  expect_true(all(c("harman_1966", "jennrich_1966") %in% keys("efa")))
  expect_false("harman_1966" %in% keys("efa", list(extraction = "ml")))
  expect_false("jennrich_1966" %in% keys("efa", list(rotation = "varimax")))
  expect_true("kaiser_1958" %in% keys("efa", list(rotation = "varimax")))
  expect_false("kaiser_1958" %in% keys("pca"))

  # Little's test is planned with the missing data method, and the report
  # cites it only when it ran.
  cited <- function(result) names(surveyframe:::sframe_citations_for_test("missing_data", list(), result))
  expect_true("little_1988" %in% keys("missing_data"))
  expect_true("little_1988" %in% cited(list(mcar = list(available = TRUE))))
  expect_false("little_1988" %in% cited(list(mcar = list(available = FALSE))))
})

test_that("the demos' reports cite the works their plans name", {
  always <- c("r_core", "surveyframe")
  demos <- surveyframe:::sframe_demo_index()
  demos <- demos$name[is.na(demos$reuse)]
  for (name in demos) {
    d <- suppressMessages(sframe_demo(name, preview = FALSE))
    res <- suppressWarnings(suppressMessages(run_analysis_plan(d$responses, d$instrument)))
    for (r in res) {
      planned <- surveyframe:::sframe_method_citation_keys(r$test, r$options)
      if (identical(r$test, "missing_data") && !isTRUE(r$mcar$available)) {
        planned <- setdiff(planned, "little_1988")
      }
      expect_setequal(setdiff(names(r$citations), always), planned)
    }
    # The report prints the works by key from the results, the References
    # screen from the plan.
    listed <- surveyframe:::sframe_auto_references(d$instrument)$key
    expect_identical(setdiff(surveyframe:::sframe_method_reference_keys(res), listed), character(0), info = name)
  }
})
