# tests/testthat/test-studio-host-test.R
#
# The Host stage sends 1 test answer to the web app with the survey's
# columns and says in plain words what came back. Collect shows the link to
# share only after a test has passed for the web app address in Host, and
# the passed state stays outside the .sframe file.

host_endpoint <- "https://script.google.com/macros/s/TEST/exec"

host_test_page <- function() {
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  xml2::read_html(as.character(htmltools::renderTags(env$ui)$html))
}

host_demo <- function() {
  read_sframe(system.file("extdata", "demos", "two_group.sframe", package = "surveyframe"))
}

test_that("Host offers a test answer once a web app address is in, and Collect shares only after it passes", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  page <- host_test_page()
  btn <- xml2::xml_find_first(page, "//div[@id='screen-host']//button[@id='host_test_btn']")
  expect_false(inherits(btn, "xml_missing"))
  cond <- xml2::xml_find_first(btn, "ancestor::div[@data-display-if]")
  expect_match(xml2::xml_attr(cond, "data-display-if"), "collect_endpoint", fixed = TRUE)
  expect_false(inherits(xml2::xml_find_first(page, "//div[@id='screen-host']//*[@id='host_test_status']"),
                        "xml_missing"))
  link <- xml2::xml_find_first(page, "//div[@id='screen-collect']//*[@id='collect_survey_link']")
  cond <- xml2::xml_find_first(link, "ancestor::div[@data-display-if]")
  expect_match(xml2::xml_attr(cond, "data-display-if"), "output.host_passed", fixed = TRUE)
  wait <- xml2::xml_find_first(page, "//div[@id='screen-collect']//div[contains(@class,'sf-test-first')]")
  expect_false(inherits(wait, "xml_missing"))
  expect_length(xml2::xml_find_all(wait, ".//a[@data-tab='host']"), 1)
})

test_that("a test sends the survey's columns to the web app address", {
  skip_if_not_installed("shiny")
  ins <- host_demo()
  studio_save_server(instrument = ins, screen = "host", {
    session$setInputs(collect_endpoint = host_endpoint)
    session$setInputs(host_test_btn = 1)
    m <- sent("sf_host_test")
    expect_length(m, 1)
    expect_identical(m[[1]]$message$url, host_endpoint)
    expect_identical(unlist(m[[1]]$message$columns), sframe_response_template_columns(ins))
    expect_identical(m[[1]]$message$body[["__surveyframe_action"]], "test")
  })
})

test_that("a passed test unlocks sharing until the address changes", {
  skip_if_not_installed("shiny")
  studio_save_server(instrument = host_demo(), screen = "host", {
    session$setInputs(collect_endpoint = host_endpoint)
    expect_false(isTRUE(srv$host_passed_state()))
    session$setInputs(host_test_result = list(url = host_endpoint, ok = TRUE,
      reply = list(status = "ok", test = TRUE, literal = TRUE, missing = list(), responses = 0)))
    expect_true(isTRUE(srv$host_passed_state()))
    expect_match(paste(output$host_test_status$html), "passed", fixed = TRUE)
    session$setInputs(collect_endpoint = "https://script.google.com/macros/s/OTHER/exec")
    expect_false(isTRUE(srv$host_passed_state()))
  })
})

test_that("a test that finds a problem keeps sharing locked and names the problem", {
  skip_if_not_installed("shiny")
  studio_save_server(instrument = host_demo(), screen = "host", {
    session$setInputs(collect_endpoint = host_endpoint)
    session$setInputs(host_test_result = list(url = host_endpoint, ok = TRUE,
      reply = list(status = "ok", test = TRUE, literal = FALSE, missing = list(), responses = 0)))
    expect_false(isTRUE(srv$host_passed_state()))
    expect_match(paste(output$host_test_status$html), "Google Sheets API", fixed = TRUE)
    session$setInputs(host_test_result = list(url = host_endpoint, ok = TRUE,
      reply = list(status = "ok", test = TRUE, literal = TRUE, missing = list("q9"), responses = 3)))
    expect_false(isTRUE(srv$host_passed_state()))
    expect_match(paste(output$host_test_status$html), "q9", fixed = TRUE)
    session$setInputs(host_test_result = list(url = host_endpoint, ok = FALSE,
      error = "Failed to fetch"))
    expect_false(isTRUE(srv$host_passed_state()))
    expect_match(paste(output$host_test_status$html), "Anyone", fixed = TRUE)
  })
})
