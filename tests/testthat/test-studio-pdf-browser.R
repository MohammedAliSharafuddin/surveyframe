# tests/testthat/test-studio-pdf-browser.R
#
# In the browser build (webR) no PDF can be written: Quarto, pagedown and
# Chrome do not run there. A PDF choice on the Finished report used to fail
# every time with an R error naming pagedown, and later wrote HTML with a
# note. Now Export report builds a print view of the HTML report, set for
# A4, and a dialog opens it in a new tab with the browser's print dialog,
# where Save as PDF writes the file. Word (.docx) is offered there too,
# written by surveyframe with no Quarto.

test_that("in the browser the formats are HTML, PDF and Word", {
  f <- surveyframe:::sframe_studio_report_format
  expect_identical(f("pdf", webr = TRUE), "html")
  expect_identical(f("pdf", webr = FALSE), "pdf")
  expect_identical(f("docx", webr = TRUE), "docx")
  expect_identical(f(NULL, webr = TRUE), "html")
  note <- surveyframe:::sframe_studio_pdf_note
  steps <- note("pdf", webr = TRUE)
  expect_match(steps[1], "browser's own print dialog", fixed = TRUE)
  expect_true(any(grepl("Save as PDF", steps, fixed = TRUE)))
  expect_true(any(grepl("Open print view", steps, fixed = TRUE)))
  expect_null(note("html", webr = TRUE))
  expect_null(note("pdf", webr = FALSE))
  formats <- surveyframe:::sframe_studio_report_formats(FALSE, webr = TRUE)
  expect_identical(formats, c("HTML" = "html", "PDF" = "pdf", "Word (.docx)" = "docx"))
  expect_identical(unname(surveyframe:::sframe_studio_report_formats(FALSE, webr = FALSE)),
                   c("html", "pdf"))
  expect_match(surveyframe:::sframe_studio_print_ready(), "Save as PDF", fixed = TRUE)
})

test_that("Studio in the browser opens the report as a print view for PDF", {
  skip_if_not_installed("shiny")
  # Quarto never runs in the browser.
  old <- options(surveyframe.webr = TRUE, surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("two_group", preview = FALSE)
  box <- new.env()
  box$modals <- list()
  studio_save_server({
    session$sendModal <- function(type, message) {
      if (identical(type, "show"))
        box$modals[[length(box$modals) + 1L]] <- paste(unlist(message), collapse = " ")
    }
    session$setInputs(rpt_format = "pdf")
    note <- output$rpt_pdf_note$html
    expect_match(note, "Save as PDF", fixed = TRUE)
    expect_false(grepl("download_report_btn_html", note, fixed = TRUE))
    ui <- output$export_report_ui$html
    expect_match(ui, "id=\"rpt_print_report\"", fixed = TRUE)
    expect_match(ui, "id=\"rpt_print_plan\"", fixed = TRUE)
    expect_false(grepl("id=\"download_report_btn\"", ui, fixed = TRUE))

    session$setInputs(rpt_print_report = 1)
    msgs <- sent("sf-print-view")
    expect_length(msgs, 1L)
    pv <- msgs[[1]]$message$html
    expect_match(pv, "size: A4;", fixed = TRUE)
    expect_match(pv, "window.print()", fixed = TRUE)
    expect_match(pv, "<h2>Study</h2>", fixed = TRUE)
    expect_length(box$modals, 1L)
    expect_match(box$modals[[1]], "Open print view", fixed = TRUE)
    expect_match(box$modals[[1]], "sf-print-open", fixed = TRUE)
    expect_match(box$modals[[1]], "Save as PDF", fixed = TRUE)

    session$setInputs(rpt_print_plan = 1)
    msgs <- sent("sf-print-view")
    expect_length(msgs, 2L)
    expect_match(msgs[[2]]$message$html, "Pre-analysis plan", fixed = TRUE)

    session$setInputs(rpt_format = "html")
    expect_null(output$rpt_pdf_note)
    expect_match(output$export_report_ui$html, "id=\"download_report_btn\"", fixed = TRUE)
  }, instrument = d$instrument, responses = d$responses, screen = "export")
})

test_that("Studio in the browser exports a Word report", {
  skip_if_not_installed("shiny")
  # Quarto never runs in the browser.
  old <- options(surveyframe.webr = TRUE, surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    session$setInputs(rpt_format = "docx")
    expect_null(output$rpt_pdf_note)
    path <- output$download_report_btn
    expect_true(file.exists(path))
    expect_match(basename(path), "_report\\.docx$")
    expect_true("word/document.xml" %in% utils::unzip(path, list = TRUE)$Name)
  }, instrument = d$instrument, responses = d$responses, screen = "export")
})

test_that("Studio shows progress while it builds the print view and the report", {
  skip_if_not_installed("shiny")
  # In the browser the print view took about a minute with no sign of work
  # (finding 80), so a phone user could press Export report again.
  old <- options(surveyframe.webr = TRUE, surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("two_group", preview = FALSE)
  box <- new.env()
  box$progress <- character()
  studio_save_server({
    session$sendProgress <- function(type, message) {
      if (identical(type, "open") || !is.null(message$message))
        box$progress <- c(box$progress, paste(unlist(message), collapse = " "))
    }
    session$setInputs(rpt_format = "pdf")
    session$setInputs(rpt_print_report = 1)
    expect_true(any(grepl("Building the print view", box$progress, fixed = TRUE)))
    box$progress <- character()
    session$setInputs(rpt_format = "docx")
    path <- output$download_report_btn
    expect_true(file.exists(path))
    expect_true(any(grepl("Building the report", box$progress, fixed = TRUE)))
  }, instrument = d$instrument, responses = d$responses, screen = "export")
})
