# tests/testthat/test-survey-rtl.R
#
# The exported survey page takes its lang and dir attributes from the first
# code in meta$languages, so an Arabic, Dhivehi, Hebrew or Urdu questionnaire
# reads right to left. The builder's surveyHtml() applies the same rule.

rtl_instrument <- function(languages) {
  inst <- sframe_demo("first_survey", preview = FALSE)$instrument
  inst$meta$languages <- languages
  inst
}

export_head <- function(languages) {
  out <- tempfile(fileext = ".html")
  suppressMessages(export_survey(rtl_instrument(languages), out))
  html <- paste(readLines(out, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  regmatches(html, regexpr("<html[^>]*>", html))
}

test_that("an Arabic questionnaire exports a right-to-left page", {
  expect_identical(export_head("ar"), '<html lang="ar" dir="rtl">')
  expect_identical(export_head(c("dv", "en")), '<html lang="dv" dir="rtl">')
  expect_identical(export_head("ur_PK"), '<html lang="ur-PK" dir="rtl">')
})

test_that("left-to-right languages keep a left-to-right page", {
  expect_identical(export_head("en"), '<html lang="en" dir="ltr">')
  expect_identical(export_head("fr-CA"), '<html lang="fr-CA" dir="ltr">')
})

test_that("a malformed language code falls back to English", {
  expect_identical(sframe_survey_lang_dir("\"><script>")$lang, "en")
  expect_identical(sframe_survey_lang_dir(NULL), list(lang = "en", dir = "ltr"))
  expect_identical(sframe_survey_lang_dir("ar, en")$dir, "rtl")
})

test_that("no placeholder is left in the exported page", {
  out <- tempfile(fileext = ".html")
  suppressMessages(export_survey(rtl_instrument("ar"), out))
  html <- paste(readLines(out, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  expect_false(grepl("{{LANG}}", html, fixed = TRUE))
  expect_false(grepl("{{DIR}}", html, fixed = TRUE))
})

test_that("the survey CSS uses direction-aware sides", {
  tpl <- paste(readLines(system.file("static_survey", "template.html",
                                     package = "surveyframe"), warn = FALSE),
               collapse = "\n")
  expect_false(grepl("text-align:left", tpl, fixed = TRUE))
  expect_false(grepl("border-left:", tpl, fixed = TRUE))
  expect_false(grepl("margin-left:auto", tpl, fixed = TRUE))
})

test_that("the builder applies the same language rule as R", {
  b <- paste(readLines(system.file("builder", "survey_builder.html",
                                   package = "surveyframe"), warn = FALSE),
             collapse = "\n")
  expect_match(b, "html=sub(html,'{{DIR}}',ld.dir);", fixed = TRUE)
  m <- regmatches(b, regexpr("var RTL_LANGS=\\[[^]]*\\]", b))
  codes <- regmatches(m, gregexpr("[a-z]+(?=')", m, perl = TRUE))[[1]]
  expect_setequal(codes, surveyframe:::sframe_rtl_languages)
})
