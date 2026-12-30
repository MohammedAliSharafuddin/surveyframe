# tests/testthat/test-plan-text-semicolons.R
#
# Plan guidance and the registration joined clauses with semicolons. Each
# clause is now its own sentence, and a model lists each construct with its
# items in brackets.

plan_roles_env <- function() {
  app <- system.file("shiny", "app.R", package = "surveyframe")
  skip_if(!nzchar(app) || !file.exists(app), "studio app not available")
  txt <- readLines(app, warn = FALSE)
  from <- grep("^studio_level_meta <- function", txt)[1]
  to   <- grep("^studio_next_plan_id <- function", txt)[1]
  skip_if(is.na(from) || is.na(to), "studio helpers not found")
  env <- new.env()
  # The guidance does not depend on the registry, so an empty one will do.
  env$analysis_registry <- list()
  eval(parse(text = paste(txt[from:(to - 1)], collapse = "\n")), envir = env)
  env
}

test_that("Studio's CFA guidance has no semicolon", {
  g <- plan_roles_env()$studio_validate_plan_roles("cfa_lavaan_syntax", list())$guidance
  expect_identical(g, paste("CFA requires a saved model or construct plan.",
                            "Justify any construct with fewer than three indicators."))
})

test_that("the builder's sample rules and CFA hint have no semicolon", {
  ctx <- builder_context()
  rules <- ctx$eval("Object.keys(DR_BY_FAMILY).map(function(k){return DR_BY_FAMILY[k];}).concat([DR_NONE]).join(' ')")
  expect_true(nchar(rules) > 0)
  expect_false(grepl(";", rules, fixed = TRUE))
  src <- builder_script()
  expect_true(grepl("Justify any construct with fewer than three.", src, fixed = TRUE))
  expect_false(grepl("indicators; fewer than three", src, fixed = TRUE))
})

test_that("the registration's analyses and models read in sentences", {
  models <- surveyframe:::sframe_registration_concepts(sframe_demo("first_survey")$instrument)$models
  expect_true(any(grepl("Group: attendee_type", models, fixed = TRUE)))
  expect_true(any(grepl(". Outcome: age", models, fixed = TRUE)))
  expect_false(any(grepl(";", models, fixed = TRUE)))

  sem <- sframe_demo("sem_pls")$instrument
  words <- surveyframe:::sframe_model_words(sem$models[[1]])
  expect_match(words, paste("Constructs: content_quality (cq_1, cq_2 and cq_3),",
                            "satisfaction (sa_1, sa_2 and sa_3) and intention (it_1, it_2 and it_3)."),
               fixed = TRUE)
  expect_false(grepl(";", words, fixed = TRUE))
})
