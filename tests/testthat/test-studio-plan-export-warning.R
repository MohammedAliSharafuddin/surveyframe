# tests/testthat/test-studio-plan-export-warning.R
#
# Until 0.4.4 the first export of the pre-analysis plan fixed the
# questionnaire. Seal survey is now the act that fixes it: a draft plan is
# exported as often as needed and is marked Draft.

# Runs `code` in the Studio server with a draft questionnaire and no
# responses. `modals()` lists the dialogs the server showed, in order.
studio_plan_warn_server <- function(code, env = parent.frame()) {
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  code <- substitute(code)
  box <- new.env()
  box$modals <- list()
  studio_save_server({
    session$sendModal <- function(type, message) {
      if (identical(type, "show"))
        box$modals[[length(box$modals) + 1L]] <- paste(unlist(message), collapse = " ")
    }
    eval(code, list2env(list(session = session, input = input, output = output,
                             srv = srv, modals = function() box$modals), parent = env))
  }, instrument = studio_save_one_question(), screen = "export")
}

test_that("a draft plan exports with no question, reads Draft and stays a draft", {
  skip_if_not_installed("shiny")
  studio_plan_warn_server({
    ui <- output$export_report_ui$html
    expect_match(ui, "id=\"download_report_btn\"", fixed = TRUE)
    expect_match(ui, "the plan is marked Draft", fixed = TRUE)
    path <- output$download_report_btn
    expect_match(basename(path), "_pre_analysis_plan\\.html$")
    expect_match(paste(readLines(path, warn = FALSE), collapse = " "), "This version is not sealed", fixed = TRUE)
    session$flushReact()
    expect_false(srv$studio_locked())
    expect_length(modals(), 0L)
    # Sealed, the same button writes the sealed plan.
    session$setInputs(seal_storage = "google_sheet", seal_retention = "Kept for 1 year.", seal_confirm = 1)
    expect_true(srv$studio_locked())
    page <- paste(readLines(output$download_report_btn, warn = FALSE), collapse = " ")
    expect_match(page, "Sealed as version", fixed = TRUE)
    expect_match(page, "A Google Sheet", fixed = TRUE)
    expect_match(page, "Kept for 1 year.", fixed = TRUE)
    expect_false(grepl("plan is marked Draft", output$export_report_ui$html, fixed = TRUE))
  })
})

test_that("the plan's print view in the browser leaves a draft a draft", {
  skip_if_not_installed("shiny")
  old <- options(surveyframe.webr = TRUE)
  on.exit(options(old), add = TRUE)
  studio_plan_warn_server({
    session$setInputs(rpt_format = "pdf")
    expect_match(output$export_report_ui$html, "id=\"rpt_print_plan\"", fixed = TRUE)
    session$setInputs(rpt_print_plan = 1)
    expect_length(modals(), 1L)
    expect_match(modals()[[1]], "Open print view", fixed = TRUE)
    expect_false(srv$studio_locked())
  })
})

test_that("with responses loaded the report exports with no dialog", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    expect_true(srv$studio_locked())
    ui <- output$export_report_ui$html
    expect_match(ui, "id=\"download_report_btn\"", fixed = TRUE)
    expect_match(ui, "id=\"download_plan_btn\"", fixed = TRUE)
    expect_false(grepl("plan_export_ask", ui, fixed = TRUE))
  }, instrument = d$instrument, responses = d$responses, screen = "export")
})
