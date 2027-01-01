# tests/testthat/test-studio-absent-columns.R
#
# A response file without a question's column. The strict column check on
# Responses says it refuses such a file, so Studio stops and names the
# columns. With the check off, and for a Google Sheet, the file loads and
# Quality says which questions have no column.

absent_app <- function() {
  env <- new.env(parent = asNamespace("surveyframe"))
  exprs <- parse(system.file("shiny", "app.R", package = "surveyframe"))
  for (e in exprs) if (is.call(e) && identical(e[[1]], as.name("<-")) &&
      identical(e[[2]], as.name("studio_read_responses"))) eval(e, env)
  env$studio_read_responses
}

absent_case <- function(drop = character(0)) {
  survey <- read_sframe(system.file("extdata", "demos", "likert_scale.sframe", package = "surveyframe"))
  path <- system.file("extdata", "demos", "likert_scale_responses.csv", package = "surveyframe")
  x <- utils::read.csv(path, colClasses = "character", check.names = FALSE)
  x <- x[setdiff(names(x), drop)]
  function() read_responses(x, survey, respondent_id = "respondent_id",
                            submitted_at = "submitted_at")
}

test_that("the strict check refuses a file without a question's column", {
  read <- absent_app()
  expect_error(read(absent_case("org_2"), refuse = TRUE), "org_2", fixed = TRUE)
  expect_error(read(absent_case(c("org_2", "org_4")), refuse = TRUE), "org_2, org_4", fixed = TRUE)
  expect_error(read(absent_case("org_2"), refuse = TRUE), "untick the strict column check", fixed = TRUE)
})

test_that("with the check off the file loads and names the absent column", {
  read <- absent_app()
  expect_no_warning(got <- read(absent_case("org_2"), refuse = FALSE))
  expect_identical(nrow(got$data), 55L)
  expect_length(got$absent, 1)
  expect_match(got$absent, "org_2", fixed = TRUE)
})

test_that("a whole file loads with nothing to say", {
  read <- absent_app()
  for (refuse in c(TRUE, FALSE)) {
    got <- read(absent_case(), refuse = refuse)
    expect_identical(nrow(got$data), 55L)
    expect_length(got$absent, 0)
  }
})
