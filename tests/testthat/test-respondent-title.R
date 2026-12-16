# tests/testthat/test-respondent-title.R
#
# Respondents saw the study's working title and its research description,
# citation included, above the questions, under another title from the
# welcome page. Every respondent page now shows the respondent title only.

working_title <- "Using AI tools for study"
respondent_title <- "AI tools in your studies"
research_description <- paste(
  "A short survey of how university students use AI tools in their studies,",
  "built on the Technology Acceptance Model (Davis, 1989).")

titled_instrument <- function(intro = "") {
  ins <- sframe_instrument(working_title, components = list(
    sframe_choice_set("agree", values = 1:3,
                      labels = c("Disagree", "Neutral", "Agree")),
    sframe_item("q1", "AI tools help me learn.", "likert", choice_set = "agree")))
  ins$meta$description <- research_description
  ins$render$welcome <- list(title = respondent_title, intro_text = intro)
  ins
}

test_that("the respondent title is the welcome title, else the survey title", {
  ins <- titled_instrument()
  expect_identical(sframe_respondent_title(ins), respondent_title)
  ins$render$welcome$title <- "  "
  expect_identical(sframe_respondent_title(ins), working_title)
})

test_that("run_survey() shows the respondent title and no description", {
  skip_if_not_installed("shiny")
  app <- run_survey(titled_instrument())
  html <- NULL
  shiny::testServer(app, {
    html <<- as.character(output$survey_ui$html)
  })
  expect_match(html, respondent_title, fixed = TRUE)
  expect_no_match(html, working_title, fixed = TRUE)
  expect_no_match(html, "Davis, 1989", fixed = TRUE)
})

test_that("the survey module shows the respondent title and no description", {
  skip_if_not_installed("shiny")
  ins <- titled_instrument(intro = "Taking part is voluntary.")
  page <- as.character(sf_mod_survey(ins, 1L, list(), identity, ""))
  expect_match(page, respondent_title, fixed = TRUE)
  expect_no_match(page, working_title, fixed = TRUE)
  expect_no_match(page, "Davis, 1989", fixed = TRUE)
  welcome <- as.character(sf_mod_welcome(ins, identity, ""))
  expect_match(welcome, respondent_title, fixed = TRUE)
})

test_that("an exported survey shows the respondent title and ships no description", {
  ins <- titled_instrument(intro = "Taking part is voluntary.")
  path <- tempfile(fileext = ".html")
  on.exit(unlink(path), add = TRUE)
  suppressMessages(export_survey(ins, output_path = path, open = FALSE))
  html <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_match(html, paste0("<title>", respondent_title, "</title>"), fixed = TRUE)
  expect_no_match(html, "Davis, 1989", fixed = TRUE)

  ctx <- static_survey_context(ins)
  welcome <- ctx$eval("renderWelcome(); document.getElementById('app').innerHTML")
  expect_match(welcome, respondent_title, fixed = TRUE)
  page <- ctx$eval("renderSurvey(); document.getElementById('app').innerHTML")
  expect_match(page, respondent_title, fixed = TRUE)
  expect_no_match(page, working_title, fixed = TRUE)
  expect_no_match(page, "Davis", fixed = TRUE)
})

test_that("the builder's survey page uses the respondent title and leaves the description out", {
  ctx <- builder_context()
  builder_open(ctx, titled_instrument(intro = "Taking part is voluntary."),
               new_instrument = TRUE)
  # The stub page holds no template, so the builder's inlined copy is given
  # to it as the page would.
  lines <- readLines(system.file("builder", "survey_builder.html",
                                 package = "surveyframe"), warn = FALSE)
  from <- grep('id="staticSurveyTpl"', lines, fixed = TRUE)
  to <- grep("STATIC_TEMPLATE_END", lines, fixed = TRUE)
  tpl <- paste(lines[(from + 1):(to - 2)], collapse = "\n")
  ctx$assign("__tpl", tpl)
  ctx$eval("document.getElementById('staticSurveyTpl').textContent = __tpl;")
  html <- ctx$eval("surveyHtml(true)")
  expect_match(html, paste0("<title>", respondent_title, "</title>"), fixed = TRUE)
  expect_no_match(html, "Davis, 1989", fixed = TRUE)
})
