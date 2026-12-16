# tests/testthat/test-report-text-joins.R
#
# Report text joins its parts with "and" and commas, never semicolons: tied
# modes, the codebook's options and the categorical note. The 2 CRediT
# writing roles carry no dash.

test_that("tied modes are joined with and", {
  d <- sframe_demo("two_group", preview = FALSE)
  x <- sframe_report_descriptives(d$instrument, d$responses)
  expect_identical(x$categorical$mode[1], "In person and Online")
  expect_false(grepl(";", x$note_categorical, fixed = TRUE))
})

test_that("codebook options are joined with commas and and", {
  d <- sframe_demo("two_group", preview = FALSE)
  cb <- sframe_codebook_items_display(sframe_codebook(d$instrument))
  opt <- cb$choice_set[cb$id == "format"]
  expect_identical(opt, "in_person = In person and online = Online")
  ls <- sframe_demo("likert_scale", preview = FALSE)
  cb2 <- sframe_codebook_items_display(sframe_codebook(ls$instrument))
  expect_false(any(grepl(";", cb2$choice_set, fixed = TRUE)))
})

test_that("the CRediT writing roles read with no dash", {
  roles <- unname(surveyframe:::SFRAME_CREDIT_ROLES)
  expect_false(any(grepl(" - | – |&", roles)))
  expect_identical(unname(surveyframe:::SFRAME_CREDIT_ROLES[c("writing_original_draft",
                                                             "writing_review_editing")]),
                   c("Writing (original draft)", "Writing (review and editing)"))
  expect_identical(sframe_credit_text(c("methodology", "writing_original_draft", "writing_review_editing")),
                   "Methodology, Writing (original draft) and Writing (review and editing)")
  html <- paste(readLines(system.file("builder", "survey_builder.html", package = "surveyframe"),
                          warn = FALSE), collapse = "\n")
  expect_match(html, "'Writing (original draft)'", fixed = TRUE)
  expect_false(grepl("Writing - ", html, fixed = TRUE))
})
