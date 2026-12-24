# tests/testthat/test-studio-collect-steps.R
#
# SurveyStudio's Host stage sets out the Google Sheet route as 8
# numbered steps, with a Copy button on the Apps Script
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
  # Collect points to Host until Host has somewhere to send the answers: a
  # web app address on the sheet route, a server and table on PostgreSQL.
  first <- xml2::xml_find_first(page, "//div[@id='screen-collect']//div[contains(@class,'sf-host-first')]")
  expect_false(inherits(first, "xml_missing"))
  cond <- xml2::xml_find_first(first, "ancestor::div[@data-display-if]")
  expect_identical(xml2::xml_attr(cond, "data-display-if"), "!output.host_has_target")
  expect_length(xml2::xml_find_all(first, ".//a[@data-tab='host']"), 1)
})

test_that("the Host screen sets out the sheet route as 8 numbered steps", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- studio_page(FALSE)
  steps <- xml2::xml_find_all(page, "//div[@id='host-sheet-card']//ol[contains(@class,'sf-stepper')]/li")
  expect_length(steps, 8)
  # The PostgreSQL route sits beside it in its own card of 5 steps.
  pg <- xml2::xml_find_all(page, "//div[@id='host-pg-card']//ol[contains(@class,'sf-stepper')]/li")
  expect_length(pg, 5)
  nums <- xml2::xml_text(xml2::xml_find_all(steps, ".//span[contains(@class,'sf-step-n')]"))
  expect_identical(nums, as.character(1:8))

  copy_targets <- function(screen) {
    copy <- xml2::xml_find_all(page, paste0("//div[@id='screen-", screen, "']//button[contains(@class,'sf-copy')]"))
    vapply(copy, function(b) {
      a <- xml2::xml_attr(b, "data-copy-input")
      if (is.na(a)) xml2::xml_attr(b, "data-copy-href") else a
    }, character(1))
  }
  expect_setequal(copy_targets("host"), c("collect_gs_dl", "collect_endpoint"))
  expect_setequal(copy_targets("collect"), c("collect_survey_link", "collect_app_link"))

  # The survey link shows once a Host test has passed.
  link <- xml2::xml_find_first(page, "//div[@id='screen-collect']//*[@id='collect_survey_link']")
  expect_false(inherits(link, "xml_missing"))
  cond <- xml2::xml_find_first(link, "ancestor::div[@data-display-if]")
  expect_match(xml2::xml_attr(cond, "data-display-if"), "host_passed", fixed = TRUE)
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

test_that("Host has somewhere to send the answers once the sheet's web app address is in", {
  skip_if_not_installed("shiny")
  ins <- read_sframe(system.file("extdata", "demos", "two_group.sframe", package = "surveyframe"))
  studio_save_server({
    expect_false(isTRUE(srv$host_has_target_state()))
    session$setInputs(collect_endpoint = "https://script.google.com/macros/s/TESTDEPLOYMENT/exec")
    expect_true(isTRUE(srv$host_has_target_state()))
    # On the PostgreSQL route the web app address counts for nothing, and a
    # server and a table name are needed.
    session$setInputs(host_route = "postgres", pg_host = "", pg_table = "survey_responses")
    expect_false(isTRUE(srv$host_has_target_state()))
    session$setInputs(pg_host = "db.example.org")
    expect_true(isTRUE(srv$host_has_target_state()))
  }, instrument = ins, screen = "host")
})
