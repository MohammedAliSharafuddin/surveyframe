# tests/testthat/test-survey-ui-language.R
#
# The survey page's own wording (consent box, progress, required tag, buttons,
# errors, thank-you screen) follows the survey's language. The page picks its
# set from <html lang>, which comes from meta$languages, with Arabic as the
# first set beside English. English output is unchanged, and wording the
# researcher wrote in the instrument wins over the set.

# The Unicode isolates the page wraps around each value, written as escapes
# because R refuses bidi controls typed literally in its source.
fsi <- "\u2068"
pdi <- "\u2069"

# 3 pages, so Back, Next and Submit all show.
ui_instrument <- function(languages, render = NULL) {
  inst <- sframe_instrument("Language", components = list(
    sframe_item("q1", "First", type = "text", required = TRUE, page = 1),
    sframe_item("q2", "Second", type = "text", page = 2),
    sframe_item("q3", "Third", type = "text", page = 3)))
  inst$meta$languages <- languages
  inst$render <- render %||% list(welcome = list(intro_text = "Hello",
                                                 consent_required = TRUE))
  inst
}

ui_export <- function(languages, render = NULL) {
  out <- tempfile(fileext = ".html")
  suppressMessages(export_survey(ui_instrument(languages, render), out))
  paste(readLines(out, encoding = "UTF-8", warn = FALSE), collapse = "\n")
}

# Arabic strings, written as escapes so this file stays ASCII.
ar_submit  <- "إرسال"
ar_thanks  <- "شكرًا لك"
ar_consent <- paste0("قرأتُ المعلومات ",
                     "أعلاه وأوافق على ",
                     "المشاركة.")
ar_back    <- "السابق"

test_that("an Arabic survey carries the Arabic wording, intact as UTF-8", {
  html <- ui_export("ar")
  expect_match(html, '<html lang="ar" dir="rtl">', fixed = TRUE)
  expect_match(html, "var SF_UI={", fixed = TRUE)
  expect_match(html, "\nar:{", fixed = TRUE)
  expect_true(grepl(ar_submit, html, fixed = TRUE))
  expect_true(grepl(ar_thanks, html, fixed = TRUE))
  expect_true(grepl(ar_consent, html, fixed = TRUE))
  # Written as UTF-8 bytes whatever the session's locale.
  expect_false(grepl("<U+06", html, fixed = TRUE))
})

test_that("the page picks its wording set from <html lang>", {
  html <- ui_export("en")
  expect_match(html, "var de=document.documentElement||{};", fixed = TRUE)
  expect_match(html, "code=code.split(/[-_]/)[0].toLowerCase();", fixed = TRUE)
  expect_match(html, "Object.prototype.hasOwnProperty.call(SF_UI,code)?code:'en'", fixed = TRUE)
})

test_that("English wording stays as it was", {
  html <- ui_export("en")
  for (s in c("I have read and consent to participate.",
              "{done} of {total} answered",
              "'(required)'",
              "This question is required.",
              "Please answer all required questions before continuing.",
              "Download my response (CSV)",
              "Submit another response",
              "Sending your answers",
              "Try sending again",
              "Thank you for participating.")) {
    expect_match(html, s, fixed = TRUE, info = s)
  }
  # The footer stays in the page as English, reworded only for another set.
  expect_match(html, '<div class="sf-footer">Built with <a href=', fixed = TRUE)
})

# Runs the exported script under V8 with <html lang> and dir set as the page
# would set them.
ui_context <- function(languages, render = NULL, lang = languages, dir = "ltr") {
  pre <- sprintf("document.documentElement.lang=%s;document.documentElement.dir=%s;",
                 jsonlite::toJSON(lang, auto_unbox = TRUE),
                 jsonlite::toJSON(dir, auto_unbox = TRUE))
  static_survey_context(ui_instrument(languages, render), pre = pre)
}

test_that("under lang ar the page speaks Arabic, with English for a missing key", {
  ctx <- ui_context("ar", dir = "rtl")
  expect_identical(ctx$get("UI_LANG"), "ar")
  expect_identical(ctx$eval("t('submit')"), ar_submit)
  expect_identical(ctx$eval("t('thanks')"), ar_thanks)
  # Values are isolated, so a number or a Latin label keeps its own order.
  expect_identical(ctx$eval("t('answered',{done:2,total:5})"),
                   paste0("تمت الإجابة عن ", fsi, "2", pdi, " من ", fsi, "5", pdi))
  expect_identical(ctx$eval("t('no_such_key')"), "no_such_key")
  ctx$eval("SF_UI.ar.submit=undefined;delete SF_UI.ar.submit;")
  expect_identical(ctx$eval("t('submit')"), "Submit")
})

test_that("a regional tag uses its language, and an unknown language reads English", {
  expect_identical(ui_context("ar-EG", lang = "ar-EG", dir = "rtl")$get("UI_LANG"), "ar")
  ctx <- ui_context("fr", lang = "fr")
  expect_identical(ctx$get("UI_LANG"), "en")
  expect_identical(ctx$eval("t('answered',{done:2,total:5})"), "2 of 5 answered")
})

test_that("English renders as before, arrows included", {
  ctx <- ui_context("en", render = list())
  ctx$eval("screen='survey';currentPage=1;renderScreen();")
  html <- ctx$get("document.getElementById('app').innerHTML")
  expect_match(html, "Next &#8594;</button>", fixed = TRUE)
  expect_match(html, "Please answer all required questions before continuing.", fixed = TRUE)
  ctx$eval("currentPage=2;renderScreen();")
  html2 <- ctx$get("document.getElementById('app').innerHTML")
  expect_match(html2, "&#8592; Back</button>", fixed = TRUE)
  expect_identical(ctx$get("document.getElementById('progTitle').textContent"), "Page 2 of 3")
  ctx$eval("currentPage=3;renderSurvey();")
  expect_match(ctx$get("document.getElementById('app').innerHTML"), ">Submit</button>", fixed = TRUE)
  ctx$eval("doSubmit();")
  ty <- ctx$get("document.getElementById('app').innerHTML")
  expect_match(ty, ">Thank you</div>", fixed = TRUE)
  expect_match(ty, "Thank you for participating.", fixed = TRUE)
  expect_match(ty, "Your response has not been sent.", fixed = TRUE)
})

test_that("in a right-to-left page Back points right and Next points left", {
  ctx <- ui_context("ar", render = list(), dir = "rtl")
  ctx$eval("screen='survey';currentPage=2;renderScreen();")
  html <- ctx$get("document.getElementById('app').innerHTML")
  expect_true(grepl(paste0("&#8594; ", ar_back, "</button>"), html, fixed = TRUE))
  expect_true(grepl(paste0("التالي &#8592;</button>"), html, fixed = TRUE))
})

test_that("wording the researcher wrote wins over the language set", {
  ctx <- ui_context("ar", dir = "rtl", render = list(
    submit_label = "Send it",
    welcome = list(intro_text = "Hi", start_label = "Go"),
    thankyou = list(message = "Merci.")))
  ctx$eval("renderWelcome();")
  expect_match(ctx$get("document.getElementById('app').innerHTML"), ">Go</button>", fixed = TRUE)
  ctx$eval("screen='survey';currentPage=maxPage;renderSurvey();")
  expect_match(ctx$get("document.getElementById('app').innerHTML"), ">Send it</button>", fixed = TRUE)
  ctx$eval("doSubmit();")
  ty <- ctx$get("document.getElementById('app').innerHTML")
  expect_match(ty, "Merci.", fixed = TRUE)
  expect_true(grepl(ar_thanks, ty, fixed = TRUE))
})

test_that("left empty, the start and submit labels fall to the language set", {
  ctx <- ui_context("ar", dir = "rtl", render = list(welcome = list(intro_text = "Hi")))
  ctx$eval("renderWelcome();")
  expect_true(grepl("بدء الاستبيان",
                    ctx$get("document.getElementById('app').innerHTML"), fixed = TRUE))
  ctx$eval("screen='survey';currentPage=maxPage;renderSurvey();")
  expect_true(grepl(paste0(">", ar_submit, "</button>"),
                    ctx$get("document.getElementById('app').innerHTML"), fixed = TRUE))
})

test_that("the builder leaves an emptied label out, not filled with English", {
  b <- paste(readLines(system.file("builder", "survey_builder.html", package = "surveyframe"),
                       warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_false(grepl("now['s-submit']||'Submit'", b, fixed = TRUE))
  expect_false(grepl("now['s-wsl']||'Start Survey'", b, fixed = TRUE))
  expect_false(grepl("(v||'Start Survey'):v", b, fixed = TRUE))
  expect_false(grepl("submit_label:'Submit'", b, fixed = TRUE))
  expect_match(b, "else delete R.submit_label;", fixed = TRUE)
})

test_that("an Arabic form numbers its choices with Arabic numerals", {
  tpl <- paste(readLines(system.file("static_survey", "template.html", package = "surveyframe"),
                         warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_match(tpl, ":lang(ar) .choice-opt::before{content:counter(opt,arabic-indic)}", fixed = TRUE)
  expect_match(tpl, ".choice-opt::before{content:counter(opt,upper-alpha)", fixed = TRUE)
})
