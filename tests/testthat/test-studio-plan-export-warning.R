# tests/testthat/test-studio-plan-export-warning.R
#
# The first export of the pre-analysis plan fixes the questionnaire: from
# then on a changed save is recorded as an amendment. Studio said so only
# after the export. Now the first export asks first, in a dialog with
# Export and Not yet, and an export once the questionnaire is fixed goes
# straight through. A download cannot open a dialog part way, so until
# the questionnaire is fixed the Export button opens the dialog and the
# dialog's Export button is the download.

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

test_that("the first plan export asks first, and says the questionnaire is then fixed", {
  skip_if_not_installed("shiny")
  studio_plan_warn_server({
    expect_false(srv$studio_locked())
    ui <- output$export_report_ui$html
    # Until the questionnaire is fixed the button opens the dialog.
    expect_match(ui, "id=\"plan_export_ask\"", fixed = TRUE)
    expect_false(grepl("id=\"download_report_btn\"", ui, fixed = TRUE))
    expect_match(ui, "Export pre-analysis plan", fixed = TRUE)

    session$setInputs(plan_export_ask = 1)
    expect_length(modals(), 1L)
    m <- modals()[[1]]
    expect_match(m, "Export the pre-analysis plan?", fixed = TRUE)
    expect_match(m, "fixes this questionnaire", fixed = TRUE)
    expect_match(m, "recorded as an amendment", fixed = TRUE)
    expect_match(m, "Not yet", fixed = TRUE)
    expect_match(m, "plan_export_confirm", fixed = TRUE)
    # Asking changes nothing: Not yet leaves the draft as it was.
    expect_false(srv$studio_locked())

    path <- output$plan_export_confirm
    expect_true(file.exists(path))
    expect_match(basename(path), "_pre_analysis_plan\\.html$")
    expect_true(srv$studio_locked())
    # Shiny flushes once a download ends.
    session$flushReact()

    # Once fixed, the export goes straight through.
    ui <- output$export_report_ui$html
    expect_match(ui, "id=\"download_report_btn\"", fixed = TRUE)
    expect_false(grepl("plan_export_ask", ui, fixed = TRUE))
    path2 <- output$download_report_btn
    expect_true(file.exists(path2))
    expect_length(modals(), 1L)
  })
})

test_that("the HTML button under the browser's PDF note asks first too", {
  skip_if_not_installed("shiny")
  old <- options(surveyframe.webr = TRUE)
  on.exit(options(old), add = TRUE)
  studio_plan_warn_server({
    session$setInputs(rpt_format = "pdf")
    note <- output$rpt_pdf_note$html
    expect_match(note, "id=\"plan_export_ask_html\"", fixed = TRUE)
    expect_false(grepl("id=\"download_report_btn_html\"", note, fixed = TRUE))
    session$setInputs(plan_export_ask_html = 1)
    expect_length(modals(), 1L)
    expect_match(modals()[[1]], "fixes this questionnaire", fixed = TRUE)
    path <- output$plan_export_confirm
    expect_match(basename(path), "_pre_analysis_plan\\.html$")
    expect_true(srv$studio_locked())
    session$flushReact()
    note <- output$rpt_pdf_note$html
    expect_match(note, "id=\"download_report_btn_html\"", fixed = TRUE)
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
