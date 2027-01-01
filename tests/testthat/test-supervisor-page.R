# tests/testthat/test-supervisor-page.R
#
# The page for supervisors covered the plan before collection and the report
# after analysis, with nothing between. It now says who holds the Sheet and
# the file, what to check each week during collection, and how to hand the
# data over and compare its fingerprint with the version the supervisor
# kept. The page is a website article, so it stays out of the CRAN file.

test_that("the supervisor page covers collection and the handover", {
  page <- gsub("\\s+", " ", sframe_source_text("vignettes", "articles", "learn", "for-supervisors.Rmd"))
  for (s in c(
    "## Who holds the Sheet and the file",
    "## During collection: a weekly check",
    "## Handing over the data",
    "The student needs no access to the Sheet to collect.",
    "It cannot stop a person sending invented answers through the survey",
    "the number of answers, against the number the plan expects;",
    "a sudden burst, many answers in a few minutes.",
    "very fast answers, which the Quality screen flags as too fast;",
    "answers that repeat an earlier answer, which it flags as duplicates;",
    "failed attention checks, where the questionnaire has them.",
    "Where the ethics approval and the consent form allow it, the student can contact a few respondents",
    "Put the date in the file name",
    "`sframe_plan_fingerprint`",
    "`sframe_plan_note()`")) {
    expect_true(grepl(s, page, fixed = TRUE), info = s)
  }
  # Sections in the order a study runs.
  at <- function(h) regexpr(h, page, fixed = TRUE)[[1]]
  expect_true(at("## Before collection") < at("## During collection") &&
                at("## During collection") < at("## Handing over the data") &&
                at("## Handing over the data") < at("## After analysis"))
})

test_that("the supervisor page names only screens and buttons that exist", {
  app <- sframe_installed_text("shiny", "app.R")
  for (s in c('"Responses"', '"Quality"', '"Host"', '"Browse CSV file"', '"Load responses"')) {
    expect_true(grepl(s, app, fixed = TRUE), info = s)
  }
})

test_that("the supervisor page stays out of the CRAN file", {
  ignore <- sframe_source_text(".Rbuildignore")
  expect_true(grepl("^\\^vignettes/articles\\$$", strsplit(ignore, "\n")[[1]]) |> any())
})

test_that("the fingerprint the page names is the one the survey page sends", {
  ins <- sframe_demo("two_group", preview = FALSE)$instrument
  ins$render$google_sheets_endpoint <- "https://script.google.com/macros/s/EXAMPLE/exec"
  note <- strsplit(sframe_plan_note(ins), "\n")[[1]][2]
  f <- tempfile(fileext = ".html")
  on.exit(unlink(f), add = TRUE)
  export_survey(ins, f)
  html <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "")
  expect_true(grepl(paste0('data-plan="', sub("^.*: ", "", note), '"'), html, fixed = TRUE))
})
