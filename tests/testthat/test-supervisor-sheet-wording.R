# tests/testthat/test-supervisor-sheet-wording.R
#
# Host, the export_google_sheet() help and 3 website articles said the
# answers go to "a Google Sheet you own". The Sheet can as well belong to a
# supervisor, who makes it, deploys the collector and gives the student the
# web app address. The student then needs no access to the Sheet to collect,
# since the collector writes with the access of whoever deployed it and the
# Host test sends its answer to the web app address alone. Each place now
# says so, with what it cannot do: stop a person sending invented answers.

sws_has <- function(text, ...) {
  for (s in c(...)) expect_true(grepl(s, text, fixed = TRUE), info = s)
}

test_that("Host says the Sheet can be a supervisor's, and what that cannot stop", {
  app <- sframe_installed_text("shiny", "app.R")
  expect_false(grepl("a Google Sheet you own", app, fixed = TRUE))
  sws_has(app,
    "The Sheet can belong to you or to your supervisor.",
    "If your supervisor owns it, download the Apps Script in step 1 with the URL left empty and send it to them.",
    "They make the Sheet, deploy the collector and give you the web app address, and you go on at step 7.",
    "You need no access to the Sheet to collect, and the test below needs only the address.",
    "For analysis, your supervisor sends you a CSV copy or gives you view access.",
    "This keeps you from editing the stored rows. It cannot stop a person sending invented answers through the survey.")
})

test_that("the export_google_sheet() help covers a supervisor's Sheet", {
  src <- sframe_source_text("R", "google_sheets.R")
  doc <- paste(grep("^\\s*#'", strsplit(src, "\n")[[1]], value = TRUE), collapse = " ")
  doc <- gsub("\\s*#'\\s*", " ", doc)
  sws_has(doc,
    "# A supervisor's Sheet",
    "The Sheet can belong to the researcher or to a supervisor.",
    "the supervisor makes the Sheet, deploys the collector and gives the student the web app address.",
    "The student needs no access to the Sheet to collect.",
    "For analysis, the supervisor sends a CSV copy or gives view access.",
    "It cannot stop a person sending invented answers through the survey.")
})

test_that("the 3 learn articles no longer say the Sheet must be the researcher's own", {
  for (f in c("where-surveys-run.Rmd", "faq.Rmd", "choosing-a-survey-tool.Rmd")) {
    txt <- sframe_source_text("vignettes", "articles", "learn", f)
    expect_false(grepl("a Google Sheet you own", txt, fixed = TRUE), info = f)
    expect_true(grepl("supervisor", txt, fixed = TRUE), info = f)
  }
})
