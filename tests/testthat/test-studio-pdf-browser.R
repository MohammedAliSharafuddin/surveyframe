# tests/testthat/test-studio-pdf-browser.R
#
# In the browser build (webR) no PDF can be made: Quarto, pagedown and
# Chrome do not run there. A PDF choice on the Finished report used to fail
# every time with an R error naming pagedown and a second message to press
# the button again. Now the choice shows 1 message that PDF is not available
# in the browser, with a button for the HTML report, and Export report
# writes HTML.

test_that("in the browser a PDF choice writes HTML and says why", {
  f <- surveyframe:::sframe_studio_report_format
  expect_identical(f("pdf", webr = TRUE), "html")
  expect_identical(f("pdf", webr = FALSE), "pdf")
  expect_identical(f("docx", webr = TRUE), "docx")
  expect_identical(f(NULL, webr = TRUE), "html")
  note <- surveyframe:::sframe_studio_pdf_note
  expect_match(note("pdf", webr = TRUE), "^PDF is not available in the browser\\.")
  expect_null(note("html", webr = TRUE))
  expect_null(note("pdf", webr = FALSE))
  formats <- surveyframe:::sframe_studio_report_formats(FALSE, webr = TRUE)
  expect_identical(formats, c("HTML" = "html", "PDF" = "pdf"))
  expect_identical(unname(surveyframe:::sframe_studio_report_formats(FALSE, webr = FALSE)),
                   c("html", "pdf"))
})

test_that("Studio in the browser shows the note and exports the report as HTML", {
  skip_if_not_installed("shiny")
  old <- options(surveyframe.webr = TRUE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    session$setInputs(rpt_format = "pdf")
    note <- output$rpt_pdf_note
    expect_match(note$html, "PDF is not available in the browser.", fixed = TRUE)
    expect_match(note$html, "download_report_btn_html", fixed = TRUE)
    expect_match(note$html, "Export report as HTML", fixed = TRUE)
    path <- output$download_report_btn
    expect_true(file.exists(path))
    expect_match(basename(path), "_report\\.html$")
    doc <- paste(readLines(path, warn = FALSE), collapse = "\n")
    expect_match(doc, "^<!DOCTYPE html>", ignore.case = TRUE)
    path2 <- output$download_report_btn_html
    expect_true(file.exists(path2))
    session$setInputs(rpt_format = "html")
    expect_null(output$rpt_pdf_note)
  }, instrument = d$instrument, responses = d$responses, screen = "export")
})
