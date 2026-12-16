# tests/testthat/test-authors-credit.R
#
# An author's CRediT roles (Contributor Roles Taxonomy, ANSI/NISO
# Z39.104-2022), new in 0.4.4. They are optional, saved as a JSON array of
# role ids, checked against the 14 roles, and printed in the plan. A file
# without roles keeps the content and hash it had.

roles_instrument <- function(roles = c("methodology", "conceptualization")) {
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  ins$meta$version <- "1.0.1"
  ins$meta$authors <- list(
    sframe_author("Josiah Carberry", orcid = "0000-0002-1825-0097",
                  affiliation = "Brown University", credit_roles = roles),
    "Second Author")
  ins
}

test_that("sframe_author() keeps roles in the standard's order and refuses unknown ones", {
  a <- sframe_author("A. Rahman", credit_roles = c("writing_original_draft", "conceptualization"))
  expect_identical(a$credit_roles, c("conceptualization", "writing_original_draft"))
  expect_error(sframe_author("A. Rahman", credit_roles = "coding"), "CRediT does not name: coding")
  expect_null(sframe_author("A. Rahman")$credit_roles)
  expect_length(surveyframe:::SFRAME_CREDIT_ROLES, 14)
})

test_that("roles survive write and read, a single role stays an array, and the hash verifies", {
  ins <- roles_instrument("methodology")
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins, path, new_instrument = TRUE)
  json <- jsonlite::fromJSON(path, simplifyVector = FALSE)
  expect_identical(json$meta$authors[[1]]$credit_roles, list("methodology"))
  back <- read_sframe(path)
  expect_identical(as.character(unlist(back$meta$authors[[1]]$credit_roles)), "methodology")
  expect_true(validate_sframe(back)$valid)

  ins2 <- roles_instrument()
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins2, path, new_instrument = TRUE)
  back2 <- read_sframe(path)
  expect_identical(as.character(unlist(back2$meta$authors[[1]]$credit_roles)),
                   c("conceptualization", "methodology"))
  # Rewriting what was read gives the same content hash.
  expect_identical(sframe_content_hash(back2), sframe_content_hash(ins2))
})

test_that("the validator names an unknown or repeated role", {
  ins <- roles_instrument()
  ins$meta$authors[[1]]$credit_roles <- c("methodology", "coding")
  expect_error(validate_sframe(ins), "CRediT does not name: coding", fixed = TRUE)
  ins$meta$authors[[1]]$credit_roles <- c("methodology", "methodology")
  expect_error(validate_sframe(ins), "Author 1", fixed = TRUE)
})

test_that("an author without roles is written as before", {
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  ins$meta$version <- "1.0.1"
  ins$meta$authors <- list(sframe_author("Josiah Carberry", orcid = "0000-0002-1825-0097"))
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins, path, new_instrument = TRUE)
  json <- jsonlite::fromJSON(path, simplifyVector = FALSE)
  expect_identical(names(json$meta$authors[[1]]), c("name", "orcid"))
  expect_true(validate_sframe(read_sframe(path))$valid)
})

test_that("the bundled schema accepts roles and refuses an unknown one", {
  schema <- system.file("schema", "sframe_schema.json", package = "surveyframe")
  sch <- jsonlite::fromJSON(schema, simplifyVector = FALSE)
  author <- sch$properties$meta$properties$authors$items$anyOf[[2]]
  expect_setequal(unlist(author$properties$credit_roles$items$enum),
                  names(surveyframe:::SFRAME_CREDIT_ROLES))
})

test_that("the author lines and the plan print each author's roles", {
  lines <- surveyframe:::sframe_author_lines(roles_instrument()$meta$authors)
  expect_match(lines[[1]], "CRediT roles: Conceptualization and Methodology", fixed = TRUE)
  expect_false(grepl("CRediT", lines[[2]], fixed = TRUE))
  md <- paste(surveyframe:::sframe_plan_md(surveyframe:::sframe_plan_blocks(roles_instrument())),
              collapse = "\n")
  expect_match(gsub("\\", "", md, fixed = TRUE), "Conceptualization and Methodology", fixed = TRUE)
})
