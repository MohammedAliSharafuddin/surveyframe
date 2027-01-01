# SurveyStudio's References screen lists the works a report cites without
# their being added: surveyframe, R and each planned method's reference, so
# an instrument with no references of its own does not show an empty page.

test_that("the automatic references are surveyframe, R and the planned methods'", {
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  auto <- surveyframe:::sframe_auto_references(ins)
  expect_identical(auto$key[1:2], c("surveyframe", "r_core"))
  method_keys <- surveyframe:::sframe_plan_method_keys(ins)
  expect_true(length(method_keys) > 0)
  expect_true(all(method_keys %in% auto$key))
  expect_match(auto$apa[1], "https://doi.org/10.32614/CRAN.package.surveyframe", fixed = TRUE)
  expect_false(any(grepl("{version}|{year}", auto$apa, fixed = FALSE, perl = TRUE)))
  expect_identical(auto$cited_for[1], "Every report and plan")
  expect_true(all(nzchar(auto$cited_for)))
})

test_that("the plan and the References screen cite what the report cites", {
  # Mediation's key was spelled with a small k in 1 place and a capital in
  # another, and crosstab was in no source's list, so the report printed
  # sources that the plan and the References screen left out.
  cits <- surveyframe:::.sframe_citations
  expect_identical(unname(vapply(cits, function(x) x$key, character(1))), names(cits))
  expect_true(all(names(cits) %in% names(surveyframe:::.sframe_citation_csl)))
  expect_identical(surveyframe:::sframe_method_citation_keys("mediation"), "macKinnon_2008")
  expect_setequal(surveyframe:::sframe_method_citation_keys("crosstab"), c("field_2018", "cohen_1988"))

  # Every planned method that ran cites the same works in both places.
  for (name in c("mediation", "crosstab")) {
    keys <- names(surveyframe:::sframe_citations_for_test(name))
    expect_setequal(setdiff(keys, c("surveyframe", "r_core")),
                    surveyframe:::sframe_method_citation_keys(name))
  }
})
