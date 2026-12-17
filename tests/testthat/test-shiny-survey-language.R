# tests/testthat/test-shiny-survey-language.R
#
# A survey run inside R, through run_survey() or the Shiny survey module,
# showed English buttons and messages whatever the survey's language. Only
# the exported page followed meta$languages. Both Shiny routes now read their
# wording from the exported page's own table (SF_UI in
# inst/static_survey/template.html), pick the set the same way, and mark the
# page with its lang and dir. Wording the researcher set still wins.
#
# run_survey() also read a collected file's header in the session's own
# encoding, so an Arabic column name failed its check in a session that is
# not UTF-8. The header is now read as UTF-8 from the file's bytes, and a row
# is written as UTF-8 bytes.

skip_if_not_installed("shiny")

# Arabic wording from the table, written as escapes so this file stays ASCII.
ar_submit  <- "\u0625\u0631\u0633\u0627\u0644"
ar_start   <- "\u0628\u062f\u0621 \u0627\u0644\u0627\u0633\u062a\u0628\u064a\u0627\u0646"
ar_thanks  <- "\u0634\u0643\u0631\u064b\u0627 \u0644\u0643"
ar_back    <- "\u0627\u0644\u0633\u0627\u0628\u0642"
ar_next    <- "\u0627\u0644\u062a\u0627\u0644\u064a"
ar_consent <- paste0("\u0642\u0631\u0623\u062a\u064f \u0627\u0644\u0645\u0639\u0644\u0648\u0645\u0627\u062a ",
                     "\u0623\u0639\u0644\u0627\u0647 \u0648\u0623\u0648\u0627\u0641\u0642 \u0639\u0644\u0649 ",
                     "\u0627\u0644\u0645\u0634\u0627\u0631\u0643\u0629.")
ar_ty_msg  <- "\u0634\u0643\u0631\u064b\u0627 \u0644\u0645\u0634\u0627\u0631\u0643\u062a\u0643."
ar_other   <- "\u0623\u062e\u0631\u0649 (\u064a\u0631\u062c\u0649 \u0627\u0644\u062a\u062d\u062f\u064a\u062f)"
ar_keep    <- "\u0627\u0644\u0625\u0628\u0642\u0627\u0621 \u0639\u0644\u0649 \u0647\u0630\u0627 \u0627\u0644\u062a\u0631\u062a\u064a\u0628"
fsi <- "\u2068"
pdi <- "\u2069"
ar_page_of <- paste0("\u0627\u0644\u0635\u0641\u062d\u0629 ", fsi, "1", pdi,
                     " \u0645\u0646 ", fsi, "2", pdi)
ar_banner  <- paste0("\u064a\u0631\u062c\u0649 \u0627\u0644\u0625\u062c\u0627\u0628\u0629 \u0639\u0646 ",
                     "\u062c\u0645\u064a\u0639 \u0627\u0644\u0623\u0633\u0626\u0644\u0629 ",
                     "\u0627\u0644\u0625\u0644\u0632\u0627\u0645\u064a\u0629 \u0642\u0628\u0644 ",
                     "\u0627\u0644\u0645\u062a\u0627\u0628\u0639\u0629.")

lang_instrument <- function(languages = "ar", render = NULL) {
  ins <- sframe_instrument("Language", components = list(
    sframe_choice_set("src", c("web", "tv"), c("Web", "TV")),
    sframe_item("q1", "First", type = "text", required = TRUE, page = 1),
    sframe_item("q2", "Second", type = "single_choice", choice_set = "src",
                page = 2)))
  ins$meta$languages <- languages
  ins$render <- render %||% list(welcome = list(intro_text = "Hello",
                                                consent_required = TRUE))
  ins
}

non_ascii <- function(x) {
  vapply(x, function(s) any(utf8ToInt(s) > 127L), logical(1))
}

# TRUE when this platform can set LC_CTYPE to C, a locale that is not UTF-8.
c_locale_available <- function() {
  old <- Sys.getlocale("LC_CTYPE")
  on.exit(suppressWarnings(Sys.setlocale("LC_CTYPE", old)), add = TRUE)
  ok <- suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  nzchar(ok) && !isTRUE(l10n_info()[["UTF-8"]])
}

in_c_locale <- function(expr) {
  old <- Sys.getlocale("LC_CTYPE")
  on.exit(suppressWarnings(Sys.setlocale("LC_CTYPE", old)), add = TRUE)
  suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  force(expr)
}

test_that("the Shiny wording comes from the exported page's own table", {
  tpl <- readLines(system.file("static_survey", "template.html",
                               package = "surveyframe"),
                   encoding = "UTF-8", warn = FALSE)
  # Every key of the page's English set, the one-line inf_ keys included.
  block <- tpl[seq(grep("^var SF_UI=\\{", tpl), grep("^ar:\\{", tpl))]
  en_keys <- unlist(regmatches(block, gregexpr("[a-z_0-9]+(?=:')", block, perl = TRUE)))
  en <- sframe_ui_strings("en")
  ar <- sframe_ui_strings("ar")
  expect_setequal(names(en), en_keys)
  expect_setequal(names(ar), names(en))
  expect_identical(en[["submit"]], "Submit")
  expect_identical(en[["start"]], "Start Survey")
  expect_identical(ar[["submit"]], ar_submit)
  expect_identical(ar[["start"]], ar_start)
  expect_true(all(Encoding(ar[non_ascii(ar)]) == "UTF-8"))
  # A language with no set of its own reads English.
  expect_identical(sframe_ui_strings("fr"), en)
})

test_that("a value in an Arabic string is isolated, as on the exported page", {
  expect_identical(sframe_ui_text("ar", "page_of", n = 1, total = 2), ar_page_of)
  expect_identical(sframe_ui_text("en", "page_of", n = 1, total = 2), "Page 1 of 2")
  # The page writes this one as HTML. R shows it as text.
  expect_identical(sframe_ui_text("en", "pw_choose"), "Choose an answer\u2026")
})

test_that("the table reads the same in a session that is not UTF-8", {
  skip_if_not(c_locale_available(), "LC_CTYPE cannot be set to C here")
  ar <- in_c_locale(sframe_ui_strings("ar", refresh = TRUE))
  expect_identical(ar[["submit"]], ar_submit)
  expect_true(all(Encoding(ar[non_ascii(ar)]) == "UTF-8"))
})

app_screens <- function(ins) {
  app <- run_survey(ins)
  out <- list()
  shiny::testServer(app, {
    out$welcome <<- as.character(output$survey_ui$html)
    session$setInputs(consent_check = TRUE, start_btn = 1)
    out$survey <<- as.character(output$survey_ui$html)
    out$progress <<- as.character(output$sf_progress$html)
    session$setInputs(q1 = "x", submit_btn = 1)
    out$thankyou <<- as.character(output$survey_ui$html)
  })
  out
}

test_that("run_survey() shows an Arabic survey's own wording in Arabic", {
  s <- app_screens(lang_instrument("ar"))
  expect_match(s$welcome, 'lang="ar"', fixed = TRUE)
  expect_match(s$welcome, 'dir="rtl"', fixed = TRUE)
  expect_true(grepl(ar_start, s$welcome, fixed = TRUE))
  expect_true(grepl(ar_consent, s$welcome, fixed = TRUE))
  expect_false(grepl("Start Survey", s$welcome, fixed = TRUE))

  expect_match(s$survey, 'dir="rtl"', fixed = TRUE)
  expect_true(grepl(ar_submit, s$survey, fixed = TRUE))
  expect_false(grepl(">Submit<", s$survey, fixed = TRUE))
  expect_false(grepl("answered", s$progress, fixed = TRUE))

  expect_true(grepl(ar_thanks, s$thankyou, fixed = TRUE))
  expect_true(grepl(ar_ty_msg, s$thankyou, fixed = TRUE))
  expect_false(grepl("Thank you", s$thankyou, ignore.case = TRUE))
  expect_false(grepl("not been saved", s$thankyou, fixed = TRUE))
})

test_that("run_survey() keeps its English wording for an English survey", {
  s <- app_screens(lang_instrument("en"))
  expect_match(s$welcome, 'dir="ltr"', fixed = TRUE)
  expect_match(s$welcome, "Start Survey", fixed = TRUE)
  expect_match(s$welcome, "I have read and consent to participate.", fixed = TRUE)
  expect_match(s$survey, ">Submit<", fixed = TRUE)
  expect_match(s$progress, "0 of 2 answered", fixed = TRUE)
  expect_match(s$thankyou, ">Thank you<", fixed = TRUE)
  expect_match(s$thankyou, "Thank you for participating.", fixed = TRUE)
})

test_that("wording the researcher set wins in Arabic", {
  ins <- lang_instrument("ar", list(
    submit_label = "Send it",
    welcome = list(intro_text = "Hello", start_label = "Begin"),
    thankyou = list(message = "Debrief text.")))
  s <- app_screens(ins)
  expect_match(s$welcome, "Begin", fixed = TRUE)
  expect_match(s$survey, "Send it", fixed = TRUE)
  expect_match(s$thankyou, "Debrief text.", fixed = TRUE)
})

module_screens <- function(ins, on_submit = NULL) {
  out <- list()
  shiny::testServer(sframe_survey_server,
                    args = list(instrument = ins, on_submit = on_submit), {
    out$welcome <<- as.character(output$survey_ui$html)
    session$setInputs(sf1_consent = TRUE)
    session$setInputs(sf_start = 1)
    out$page1 <<- as.character(output$survey_ui$html)
    session$setInputs(sf1_q1 = "x")
    session$setInputs(sf_next = 1)
    out$page2 <<- as.character(output$survey_ui$html)
    session$setInputs(sf_next = 2)
    out$thankyou <<- as.character(output$survey_ui$html)
  })
  out
}

test_that("the survey module shows an Arabic survey's own wording in Arabic", {
  s <- module_screens(lang_instrument("ar"))
  expect_match(s$welcome, 'class="sf-mod" lang="ar" dir="rtl"', fixed = TRUE)
  expect_true(grepl(ar_start, s$welcome, fixed = TRUE))
  expect_true(grepl(ar_consent, s$welcome, fixed = TRUE))

  expect_true(grepl(ar_next, s$page1, fixed = TRUE))
  expect_true(grepl(ar_page_of, s$page1, fixed = TRUE))
  expect_false(grepl("Page 1 of 2", s$page1, fixed = TRUE))
  # Arrows point the way the page reads.
  expect_true(grepl(paste(ar_next, "\u2190"), s$page1, fixed = TRUE))

  expect_true(grepl(ar_back, s$page2, fixed = TRUE))
  expect_true(grepl(paste("\u2192", ar_back), s$page2, fixed = TRUE))
  expect_true(grepl(ar_submit, s$page2, fixed = TRUE))

  expect_true(grepl(ar_thanks, s$thankyou, fixed = TRUE))
  expect_true(grepl(ar_ty_msg, s$thankyou, fixed = TRUE))
  expect_false(grepl("not been saved", s$thankyou, fixed = TRUE))
})

test_that("the survey module keeps its English wording for an English survey", {
  s <- module_screens(lang_instrument("en"))
  expect_match(s$welcome, 'class="sf-mod" lang="en" dir="ltr"', fixed = TRUE)
  expect_match(s$page1, "Page 1 of 2", fixed = TRUE)
  expect_match(s$page1, "Next \u2192", fixed = TRUE)
  expect_match(s$page2, "\u2190 Back", fixed = TRUE)
  expect_match(s$thankyou, "Your answers have not been saved.", fixed = TRUE)
})

test_that("the item controls carry the survey's language", {
  cs <- c(Web = "web", TV = "tv")
  rk <- sframe_item("rk", "Order", type = "ranking", choice_set = "src")
  html <- as.character(sframe_render_input(rk, list(src = cs), lang = "ar"))
  expect_true(grepl(ar_keep, html, fixed = TRUE))
  expect_false(grepl("Keep this order", html, fixed = TRUE))

  sc <- sframe_item("sc", "Source", type = "single_choice", choice_set = "src")
  html <- as.character(sframe_render_input(sc, list(src = cs), allow_other = TRUE,
                                           lang = "ar"))
  expect_true(grepl(ar_other, html, fixed = TRUE))
  expect_false(grepl("Other, please specify", html, fixed = TRUE))
})

test_that("the page's messages are in the survey's language", {
  items <- list(sframe_item("q1", "First", type = "text"))
  msg <- as.character(sframe_required_message(items, "ar"))
  expect_true(grepl(ar_banner, msg, fixed = TRUE))
  expect_match(msg, "First", fixed = TRUE)
  expect_false(grepl("Please answer", msg, fixed = TRUE))
  expect_match(as.character(sframe_required_message(items, "en")),
               "Please answer all required questions before continuing.",
               fixed = TRUE)
})

# The response file is written as raw bytes, so the session's locale plays
# no part in what is on disk.
ar_col <- "\u062a\u0639\u0644\u064a\u0642"
ar_val <- "\u0646\u0639\u0645"

utf8_response_file <- function(bom = FALSE) {
  path <- tempfile(fileext = ".csv")
  text <- paste0("\"respondent_id\",\"", ar_col, "\"\n\"R1\",\"", ar_val, "\"\n")
  writeBin(c(if (bom) as.raw(c(0xef, 0xbb, 0xbf)), charToRaw(enc2utf8(text))), path)
  path
}

test_that("a response file's header is read as UTF-8 from its bytes", {
  path <- utf8_response_file(bom = TRUE)
  header <- sframe_response_file_header(path)
  expect_identical(header, c("respondent_id", ar_col))
  expect_identical(Encoding(header[2]), "UTF-8")
})

test_that("an Arabic column passes its check in a session that is not UTF-8", {
  skip_if_not(c_locale_available(), "LC_CTYPE cannot be set to C here")
  path <- utf8_response_file()
  row <- data.frame(respondent_id = "R2", x = ar_val, check.names = FALSE,
                    stringsAsFactors = FALSE)
  names(row)[2] <- ar_col
  header <- in_c_locale(sframe_response_file_header(path))
  expect_identical(header, c("respondent_id", ar_col))
  expect_identical(Encoding(header[2]), "UTF-8")
  expect_no_error(in_c_locale(sframe_append_response_csv(path, row)))

  bytes <- readBin(path, "raw", file.size(path))
  text <- rawToChar(bytes)
  Encoding(text) <- "UTF-8"
  expect_false(grepl("<U+", text, fixed = TRUE))
  expect_identical(
    text,
    paste0("\"respondent_id\",\"", ar_col, "\"\n\"R1\",\"", ar_val, "\"\n",
           "\"R2\",\"", ar_val, "\"\n"))
})

test_that("a new response file is written as UTF-8 in a session that is not UTF-8", {
  skip_if_not(c_locale_available(), "LC_CTYPE cannot be set to C here")
  path <- tempfile(fileext = ".csv")
  row <- data.frame(respondent_id = "R1", x = ar_val, n = NA_character_,
                    check.names = FALSE, stringsAsFactors = FALSE)
  names(row)[2] <- ar_col
  in_c_locale(sframe_append_response_csv(path, row))
  text <- rawToChar(readBin(path, "raw", file.size(path)))
  Encoding(text) <- "UTF-8"
  expect_identical(
    text,
    paste0("\"respondent_id\",\"", ar_col, "\",\"n\"\n\"R1\",\"", ar_val, "\",\n"))
})
