# tests/testthat/test-studio-collect-download-lock.R
#
# Collect offered the survey file as its main button before Host was set up
# or tested, and suggested sending the file itself. A file from before the
# test has no web app address and stores nothing, so the Host test could be
# walked round. The download is now a secondary action, locked until the
# test passes, as the link to share is.

collect_lock_page <- function() {
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  xml2::read_html(as.character(htmltools::renderTags(env$ui)$html))
}

test_that("the survey download is secondary and shown only once Host passes", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- collect_lock_page()
  dl <- xml2::xml_find_first(page, "//div[@id='screen-collect']//*[@id='collect_survey_dl']")
  expect_false(inherits(dl, "xml_missing"))
  expect_match(xml2::xml_attr(dl, "class"), "sf-secondary", fixed = TRUE)
  expect_no_match(xml2::xml_attr(dl, "class"), "sf-primary", fixed = TRUE)
  cond <- xml2::xml_find_first(dl, "ancestor::div[@data-display-if]")
  expect_identical(xml2::xml_attr(cond, "data-display-if"), "output.host_passed")

  locked <- xml2::xml_find_first(page, "//div[@id='screen-collect']//button[@id='collect_survey_dl_locked']")
  expect_false(inherits(locked, "xml_missing"))
  expect_false(is.na(xml2::xml_attr(locked, "disabled")))
  cond <- xml2::xml_find_first(locked, "ancestor::div[@data-display-if]")
  expect_identical(xml2::xml_attr(cond, "data-display-if"), "!output.host_passed")

  # 1 primary action in each state: Open Host until the test passes, then
  # reading the responses.
  prim <- xml2::xml_find_all(page, "//div[@id='screen-collect']//*[contains(@class,'sf-primary')]")
  conds <- vapply(prim, function(e) xml2::xml_attr(
    xml2::xml_find_first(e, "ancestor::div[@data-display-if][1]"), "data-display-if"), character(1))
  expect_setequal(xml2::xml_text(prim), c("Open Host", "Open Host", "Read from Google Sheet"))
  expect_identical(sum(grepl("output.host_passed", conds, fixed = TRUE) & !grepl("!output", conds, fixed = TRUE)), 1L)

  collect <- xml2::xml_text(xml2::xml_find_first(page, "//div[@id='screen-collect']"))
  expect_no_match(collect, "file itself", fixed = TRUE)
  expect_match(collect, "hosting the survey yourself", fixed = TRUE)
  expect_match(collect, "offline preview", fixed = TRUE)
})

test_that("the server refuses the survey file until the Host test passes", {
  skip_if_not_installed("shiny")
  endpoint <- "https://script.google.com/macros/s/TEST/exec"
  ins <- read_sframe(system.file("extdata", "demos", "two_group.sframe", package = "surveyframe"))
  studio_save_server(instrument = ins, screen = "collect", {
    session$setInputs(collect_endpoint = endpoint)
    expect_error(output$collect_survey_dl)
    session$setInputs(host_test_result = list(url = endpoint, ok = TRUE,
      reply = list(status = "ok", test = TRUE, literal = TRUE, missing = list(), responses = 0)))
    path <- output$collect_survey_dl
    html <- paste(readLines(path, warn = FALSE), collapse = "\n")
    expect_match(html, endpoint, fixed = TRUE)
  })
})
