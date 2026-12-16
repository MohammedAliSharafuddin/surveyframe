# tests/testthat/test-studio-text-faults-34.R
#
# 4 small text faults: the thank-you heading read "Thank You" in title case,
# the Questionnaire summary joined its facts with pipes, the Copy button
# beside the Google Sheet URL copied back what had just been pasted, and the
# .gs setup step 4 used a semicolon (checked in test-host-unverified-step.R).

test_that("the static survey's thank-you heading reads Thank you", {
  tpl <- sframe_installed_text("inst", "static_survey", "template.html")
  # The heading comes from the page's wording table, so check its English entry.
  expect_match(tpl, "var title=failed?t('almost'):t('thanks');", fixed = TRUE)
  expect_match(tpl, "thanks:'Thank you'", fixed = TRUE)
  expect_false(grepl("'Thank You'", tpl, fixed = TRUE))
})

test_that("run_survey()'s thank-you heading reads Thank you", {
  src <- sframe_source_text("R", "render_survey.R")
  # The heading comes from the same wording table as the static survey's.
  expect_match(src, 'tags$div(class = "sf-thankyou-title", sframe_ui_text(lang, "thanks"))',
               fixed = TRUE)
  expect_identical(sframe_ui_text("en", "thanks"), "Thank you")
  expect_false(grepl('"Thank You"', src, fixed = TRUE))
})

test_that("the module's thank-you page says Thank you", {
  skip_if_not_installed("shiny")
  ins <- sframe_instrument("Short", components = list(
    sframe_item("q1", "Any comment?", type = "text")))
  shiny::testServer(sframe_survey_server, args = list(instrument = ins), {
    session$setInputs(sf_start = 1)
    session$setInputs(sf_next = 1)
    html <- as.character(output$survey_ui$html)
    expect_match(html, ">Thank you<", fixed = TRUE)
  })
})

test_that("the Questionnaire summary puts each fact on its own line", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("two_group")
  studio_save_server({
    session$setInputs(dashboard_view = "Overview")
    html <- as.character(output$studio_dashboard_content$html)
    expect_match(html, "Questionnaire summary", fixed = TRUE)
    expect_match(html, "<div>Title: ", fixed = TRUE)
    expect_match(html, "<div>Version: ", fixed = TRUE)
    expect_match(html, "<div>Layout: ", fixed = TRUE)
    expect_false(grepl(" | ", html, fixed = TRUE))
  }, instrument = d$instrument, responses = d$responses, demo = "two_group")
})

test_that("the Google Sheet URL has no Copy button", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  page <- xml2::read_html(as.character(htmltools::renderTags(env$ui)$html))
  expect_length(xml2::xml_find_all(page, "//button[@data-copy-input='collect_sheet_url']"), 0)
  expect_length(xml2::xml_find_all(page, "//input[@id='collect_sheet_url']"), 1)
})
