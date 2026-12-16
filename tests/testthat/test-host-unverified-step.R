# tests/testthat/test-host-unverified-step.R
#
# Host's steps left out the authorise step and Google's warning that the app
# is not verified, which the .gs file's own header explains, and did not say
# where the Apps Script steps are easiest. Host, the builder's Google Sheets
# tab and the .gs header now say what the warning is and how to go on, and
# that a computer is easiest.

host_page <- function() {
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  xml2::read_html(as.character(htmltools::renderTags(env$ui)$html))
}

test_that("Host has a step for Google's unverified app warning", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- host_page()
  steps <- xml2::xml_text(xml2::xml_find_all(page,
    "//div[@id='screen-host']//ol[contains(@class,'sf-stepper')]/li//div[contains(@class,'sf-step-body')]/p"))
  warn <- grep("not verified the app", steps, fixed = TRUE)
  expect_length(warn, 1)
  expect_match(steps[warn], "Choose Advanced, then Go to the project, then Allow.", fixed = TRUE)
  # It comes after Who has access and before the web app address is copied.
  expect_lt(grep("Who has access", steps, fixed = TRUE), warn)
  expect_lt(warn, grep("Copy the Web app URL", steps, fixed = TRUE))
  host <- xml2::xml_text(xml2::xml_find_first(page, "//div[@id='screen-host']"))
  expect_match(host, "A computer is easiest for these steps", fixed = TRUE)
})

test_that("the .gs header and the builder's steps say the same, with no semicolon", {
  gs <- sframe_installed_text("inst", "static_survey", "collector_template.gs")
  setup <- sub("(?s)\nconst SHEET_NAME.*$", "", gs, perl = TRUE)
  expect_false(grepl(";", setup, fixed = TRUE))
  expect_match(setup, "Advanced, then Go to the project, then Allow", fixed = TRUE)
  expect_match(setup, "a computer is easiest", fixed = TRUE)
  builder <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(builder, "Choose <strong>Advanced</strong>, then <strong>Go to the project</strong>, then <strong>Allow</strong>.",
               fixed = TRUE)
})

test_that("both vignettes that walk through the collector name Google's unverified app warning", {
  for (f in c("surveyframe.Rmd", "deploying-and-collecting.Rmd")) {
    p <- test_path("..", "..", "vignettes", f)
    skip_if_not(file.exists(p), "vignettes are not in the installed package")
    txt <- paste(readLines(p, encoding = "UTF-8", warn = FALSE), collapse = "\n")
    expect_match(txt, "Google\n   warns that the app has not been verified", fixed = TRUE, info = f)
  }
})
