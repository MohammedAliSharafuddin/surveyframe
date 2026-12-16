# tests/testthat/test-builder-settings-subtitle.R
#
# The Survey settings row read "Title, authors, study, pages and
# references", and its first step offered a welcome page and a thank-you
# page. Neither page is set in Survey settings, and inside Studio the
# References tab only points to Studio's References screen. The row now
# names the tabs the dialog holds, without References inside Studio.

settings_row <- function() {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  regmatches(src, regexpr('<span class="sb-row-sub">.*?</span></span>', src, perl = TRUE))
}

test_that("the Survey settings row names what the dialog holds", {
  row <- settings_row()
  expect_length(row, 1)
  expect_false(grepl("pages", row, fixed = TRUE))
  expect_match(row, '<span class="studio-not">Title, authors, study, header and references</span>', fixed = TRUE)
  expect_match(row, '<span class="studio-only" hidden>Title, authors, study and header</span>', fixed = TRUE)
})

test_that("the first step does not offer a welcome or thank-you page", {
  ctx <- builder_context()
  b <- ctx$eval("promptSteps()[0].b")
  expect_false(grepl("welcome|thank-you", b, ignore.case = TRUE))
  expect_identical(b, "Give the survey its title and authors, and describe the study.")
})

test_that("inside Studio the References tab says where references are added", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_true(grepl("In SurveyStudio, you add and edit references on the References screen.", src, fixed = TRUE))
  expect_false(grepl("managed on its References screen", src, fixed = TRUE))
})
