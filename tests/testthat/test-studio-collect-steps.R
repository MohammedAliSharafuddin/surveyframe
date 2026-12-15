# tests/testthat/test-studio-collect-steps.R
#
# SurveyStudio's Collect screen sets out the Google Sheet route as 6
# numbered steps, with a Copy button on the sheet address, the Apps Script
# file, the web app address and the survey link. In webR the Responses screen leaves out the
# Google Sheet card, which needs googlesheets4, and puts CSV upload first.

studio_page <- function(webr) {
  old <- options(surveyframe.webr = webr)
  on.exit(options(old), add = TRUE)
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  xml2::read_html(as.character(htmltools::renderTags(env$ui)$html))
}

test_that("Host is a stage of its own between Plan and Collect", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- studio_page(FALSE)
  stages <- xml2::xml_attr(xml2::xml_find_all(page, "//a[contains(@class,'studio-tab')]"), "data-stage")
  expect_identical(stages, c("design", "plan", "host", "collect", "responses", "export"))
  expect_false(inherits(xml2::xml_find_first(page, "//div[@id='screen-host']"), "xml_missing"))
  screens <- sframe_studio_screens()
  expect_lt(match("design", screens), match("host", screens))
  expect_lt(match("host", screens), match("collect", screens))
  expect_identical(sframe_studio_screen("host"), "host")
  # Collect points to Host until a web app address is in.
  first <- xml2::xml_find_first(page, "//div[@id='screen-collect']//div[contains(@class,'sf-host-first')]")
  expect_false(inherits(first, "xml_missing"))
  cond <- xml2::xml_find_first(first, "ancestor::div[@data-display-if]")
  expect_match(xml2::xml_attr(cond, "data-display-if"), "collect_endpoint", fixed = TRUE)
  expect_length(xml2::xml_find_all(first, ".//a[@data-tab='host']"), 1)
})

test_that("the Host screen sets out the sheet route as 6 numbered steps", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- studio_page(FALSE)
  steps <- xml2::xml_find_all(page, "//div[@id='screen-host']//ol[contains(@class,'sf-stepper')]/li")
  expect_length(steps, 6)
  nums <- xml2::xml_text(xml2::xml_find_all(steps, ".//span[contains(@class,'sf-step-n')]"))
  expect_identical(nums, as.character(1:6))

  copy_targets <- function(screen) {
    copy <- xml2::xml_find_all(page, paste0("//div[@id='screen-", screen, "']//button[contains(@class,'sf-copy')]"))
    vapply(copy, function(b) {
      a <- xml2::xml_attr(b, "data-copy-input")
      if (is.na(a)) xml2::xml_attr(b, "data-copy-href") else a
    }, character(1))
  }
  expect_setequal(copy_targets("host"), c("collect_sheet_url", "collect_gs_dl", "collect_endpoint"))
  expect_setequal(copy_targets("collect"), "collect_survey_link")

  # The survey link shows once the web app address is filled in.
  link <- xml2::xml_find_first(page, "//div[@id='screen-collect']//*[@id='collect_survey_link']")
  expect_false(inherits(link, "xml_missing"))
  cond <- xml2::xml_find_first(link, "ancestor::div[@data-display-if]")
  expect_match(xml2::xml_attr(cond, "data-display-if"), "collect_endpoint", fixed = TRUE)
})

test_that("the Responses screen in webR puts CSV upload first and names no googlesheets4", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- studio_page(TRUE)
  resp <- xml2::xml_find_first(page, "//div[@id='screen-responses']")
  expect_false(grepl("googlesheets4", xml2::xml_text(resp), fixed = TRUE))
  expect_length(xml2::xml_find_all(resp, ".//*[@id='load_sheet_btn']"), 0)
  first <- xml2::xml_find_first(resp, "./div[contains(@class,'card')]")
  expect_length(xml2::xml_find_all(first, ".//input[@id='resp_file']"), 1)
  expect_match(xml2::xml_text(first), "Download", fixed = TRUE)
  expect_match(xml2::xml_text(first), "(.csv)", fixed = TRUE)
  collect <- xml2::xml_find_first(page, "//div[@id='screen-collect']")
  expect_false(grepl("googlesheets4", xml2::xml_text(collect), fixed = TRUE))
})

test_that("desktop SurveyStudio keeps the Google Sheet card", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- studio_page(FALSE)
  resp <- xml2::xml_find_first(page, "//div[@id='screen-responses']")
  expect_length(xml2::xml_find_all(resp, ".//*[@id='load_sheet_btn']"), 1)
})
