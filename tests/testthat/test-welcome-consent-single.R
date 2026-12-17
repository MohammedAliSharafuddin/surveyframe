# tests/testthat/test-welcome-consent-single.R
#
# The welcome page carried 2 consent wordings: the study's own statement in a
# box and a fixed checkbox "I have read and consent to participate." Each
# page now shows 1 statement. When the study sets one, its checkbox is
# labelled with that statement. When none is set, the checkbox carries 1
# default wording, from the page's language set in the exported survey.
# A survey that requires consent with no introduction and no statement now
# shows the welcome page with that checkbox. The exported survey opened on
# an empty page, and run_survey() skipped consent.

default_en <- "I have read and consent to participate."
study_statement <- "I understand the study and agree to take part."

consent_instrument <- function(consent_text = study_statement,
                               consent_required = TRUE,
                               intro_text = "Welcome.",
                               languages = "en") {
  ins <- sframe_instrument("Consent", components = list(
    sframe_item("q1", "Anything to add?", type = "text")))
  ins$meta$languages <- languages
  welcome <- list(title = "Hi", intro_text = intro_text,
                  consent_text = consent_text,
                  consent_required = consent_required)
  ins$render <- list(welcome = Filter(Negate(is.null), welcome))
  ins
}

count_fixed <- function(html, s) {
  lengths(regmatches(html, gregexpr(s, html, fixed = TRUE)))
}

static_welcome <- function(ins) {
  ctx <- static_survey_context(ins)
  ctx$eval("renderWelcome();")
  list(ctx = ctx, html = ctx$get("document.getElementById('app').innerHTML"))
}

# ---- Exported survey (and SurveyBuilder's preview, which runs it) --------

test_that("exported survey: the study's statement is the one consent wording", {
  w <- static_welcome(consent_instrument())
  expect_identical(count_fixed(w$html, study_statement), 1L)
  expect_identical(count_fixed(w$html, default_en), 0L)
  label <- regmatches(w$html, regexpr("<label[^>]*>.*?</label>", w$html, perl = TRUE))
  expect_match(label, 'id="consent-chk"', fixed = TRUE)
  expect_match(label, study_statement, fixed = TRUE)
})

test_that("exported survey: an unrequired statement shows once with no checkbox", {
  w <- static_welcome(consent_instrument(consent_required = FALSE))
  expect_identical(count_fixed(w$html, study_statement), 1L)
  expect_identical(count_fixed(w$html, 'id="consent-chk"'), 0L)
  expect_identical(count_fixed(w$html, default_en), 0L)
})

test_that("exported survey: with no statement the checkbox carries the default once", {
  w <- static_welcome(consent_instrument(consent_text = NULL))
  expect_identical(count_fixed(w$html, default_en), 1L)
  expect_identical(count_fixed(w$html, 'id="consent-chk"'), 1L)
})

test_that("exported survey: the default wording follows the language set", {
  ar_default <- paste0("\u0642\u0631\u0623\u062A\u064F \u0627\u0644\u0645\u0639\u0644\u0648\u0645\u0627\u062A ",
                       "\u0623\u0639\u0644\u0627\u0647 \u0648\u0623\u0648\u0627\u0641\u0642 \u0639\u0644\u0649 ",
                       "\u0627\u0644\u0645\u0634\u0627\u0631\u0643\u0629.")
  ins <- consent_instrument(consent_text = NULL, languages = "ar")
  ctx <- static_survey_context(ins, pre = paste0(
    "document.documentElement.lang='ar';document.documentElement.dir='rtl';"))
  ctx$eval("renderWelcome();")
  html <- ctx$get("document.getElementById('app').innerHTML")
  expect_identical(count_fixed(html, ar_default), 1L)
  expect_identical(count_fixed(html, default_en), 0L)
})

test_that("exported survey: required consent alone still shows the welcome page", {
  ins <- consent_instrument(consent_text = NULL, intro_text = NULL)
  ctx <- static_survey_context(ins)
  ctx$eval("renderScreen();")
  html <- ctx$get("document.getElementById('app').innerHTML")
  expect_identical(count_fixed(html, 'id="consent-chk"'), 1L)
  expect_identical(count_fixed(html, default_en), 1L)
  expect_identical(ctx$get("screen"), "welcome")
})

test_that("exported survey: the consent check still guards the start", {
  ctx <- static_welcome(consent_instrument())$ctx
  ctx$eval("startSurvey();")
  expect_identical(ctx$get("screen"), "welcome")
  ctx$eval("document.getElementById('consent-chk').checked = true; startSurvey();")
  expect_identical(ctx$get("screen"), "survey")
})

test_that("SurveyBuilder carries the same single-statement welcome page", {
  b <- paste(readLines(system.file("builder", "survey_builder.html", package = "surveyframe"),
                       warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  tpl <- paste(readLines(system.file("static_survey", "template.html", package = "surveyframe"),
                         warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  line <- regmatches(tpl, regexpr("function consentHtml\\(\\)\\{[^\n]*", tpl))
  expect_length(line, 1L)
  expect_true(grepl(line, b, fixed = TRUE))
})

# ---- run_survey() ----------------------------------------------------------

run_survey_welcome <- function(ins) {
  skip_if_not_installed("shiny")
  app <- run_survey(ins)
  html <- NULL
  shiny::testServer(app, {
    html <<- as.character(output$survey_ui$html)
  })
  html
}

test_that("run_survey(): the study's statement is the one consent wording", {
  html <- run_survey_welcome(consent_instrument())
  expect_identical(count_fixed(html, study_statement), 1L)
  expect_identical(count_fixed(html, default_en), 0L)
  expect_identical(count_fixed(html, 'id="consent_check"'), 1L)
})

test_that("run_survey(): with no statement the checkbox carries the default once", {
  html <- run_survey_welcome(consent_instrument(consent_text = NULL))
  expect_identical(count_fixed(html, default_en), 1L)
  expect_identical(count_fixed(html, 'id="consent_check"'), 1L)
})

test_that("run_survey(): required consent alone still shows the welcome page", {
  html <- run_survey_welcome(consent_instrument(consent_text = NULL, intro_text = NULL))
  expect_identical(count_fixed(html, 'id="consent_check"'), 1L)
  expect_identical(count_fixed(html, default_en), 1L)
})

# ---- sframe_survey_ui() / sframe_survey_server() ---------------------------

module_welcome <- function(ins) {
  skip_if_not_installed("shiny")
  as.character(sf_mod_welcome(ins, identity, ""))
}

test_that("survey module: the study's statement is the one consent wording", {
  html <- module_welcome(consent_instrument())
  expect_identical(count_fixed(html, study_statement), 1L)
  expect_identical(count_fixed(html, "consent to participate"), 0L)
  label <- regmatches(html, regexpr('<input id="consent"[^>]*>\\s*<span>[^<]*</span>', html))
  expect_match(label, study_statement, fixed = TRUE)
})

test_that("survey module: an unrequired statement shows once with no checkbox", {
  html <- module_welcome(consent_instrument(consent_required = FALSE))
  expect_identical(count_fixed(html, study_statement), 1L)
  expect_identical(count_fixed(html, 'type="checkbox"'), 0L)
})

test_that("survey module: with no statement the checkbox carries the default once", {
  html <- module_welcome(consent_instrument(consent_text = NULL))
  expect_identical(count_fixed(html, default_en), 1L)
  expect_identical(count_fixed(html, 'type="checkbox"'), 1L)
})
