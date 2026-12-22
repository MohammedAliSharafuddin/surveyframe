# tests/testthat/test-report-browser-formats.R
#
# The browser build (webR) has no Quarto, no pagedown and no zip program,
# so a report there came as HTML alone. Now a Word report is written by
# surveyframe itself, as a .docx zipped in base R, and a PDF comes from a
# print view of the HTML report that opens the browser's own print dialog.

docx_parts <- function(path) utils::unzip(path, list = TRUE)$Name

docx_part <- function(path, part) {
  dir <- tempfile("docx-")
  utils::unzip(path, files = part, exdir = dir)
  paste(readLines(file.path(dir, part), warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}

# The unzip program checks every entry's CRC-32 and sizes.
expect_zip_tests_clean <- function(path) {
  unzip_bin <- Sys.which("unzip")
  if (!nzchar(unzip_bin)) return(invisible())
  out <- suppressWarnings(system2(unzip_bin, c("-t", shQuote(path)), stdout = TRUE, stderr = TRUE))
  expect_null(attr(out, "status"))
  expect_match(paste(out, collapse = "\n"), "No errors detected", fixed = TRUE)
}

expect_xml_parses <- function(path, parts) {
  if (!requireNamespace("xml2", quietly = TRUE)) return(invisible())
  for (p in parts) expect_s3_class(xml2::read_xml(docx_part(path, p)), "xml_document")
}

test_that("a zip written in base R holds each file as given", {
  f <- tempfile(fileext = ".zip")
  body <- as.raw(rep(0:255, 40))
  surveyframe:::sframe_zip_write(f, list(
    "a.txt" = charToRaw("hello"),
    "dir/b.bin" = body,
    "empty.txt" = raw(0)))
  expect_identical(docx_parts(f), c("a.txt", "dir/b.bin", "empty.txt"))
  dir <- tempfile("zip-")
  utils::unzip(f, exdir = dir)
  expect_identical(readBin(file.path(dir, "dir/b.bin"), "raw", 1e5), body)
  expect_identical(readLines(file.path(dir, "a.txt"), warn = FALSE), "hello")
  expect_identical(file.size(file.path(dir, "empty.txt")), 0)
  expect_zip_tests_clean(f)
})

test_that("in the browser render_report() writes a Word report with no Quarto", {
  local_mocked_bindings(sframe_in_webr = function() TRUE)
  d <- sframe_demo("two_group", preview = FALSE)
  f <- tempfile(fileext = ".docx")
  out <- suppressMessages(render_report(d$instrument, d$responses, output_file = f,
                                        format = "docx"))
  expect_true(file.exists(f))
  expect_identical(attr(out, "converter"), "surveyframe-docx")
  parts <- docx_parts(f)
  expect_true(all(c("[Content_Types].xml", "_rels/.rels", "word/document.xml",
                    "word/styles.xml", "word/_rels/document.xml.rels",
                    "docProps/core.xml") %in% parts))
  # The 2 result charts as pictures. The charts need ggplot2.
  has_charts <- requireNamespace("ggplot2", quietly = TRUE)
  if (has_charts)
    expect_true(all(c("word/media/image1.png", "word/media/image2.png") %in% parts))
  expect_zip_tests_clean(f)
  expect_xml_parses(f, grep("\\.(xml|rels)$", parts, value = TRUE))
  doc <- docx_part(f, "word/document.xml")
  for (h in c("Study", "Descriptives", "Results", "References"))
    expect_match(doc, paste0("<w:pStyle w:val=\"Heading1\"/></w:pPr><w:r><w:t xml:space=\"preserve\">",
                             h, "</w:t>"), fixed = TRUE)
  expect_match(doc, "<w:pStyle w:val=\"Title\"/>", fixed = TRUE)
  expect_match(doc, "RQ 1: Do in-person and online attendees", fixed = TRUE)
  expect_match(doc, ">Table 1<", fixed = TRUE)
  if (has_charts) expect_match(doc, ">Figure 2<", fixed = TRUE)
  expect_match(doc, "<w:tbl>", fixed = TRUE)
  # The 95% CI spans 2 columns, under a heading 2 rows deep.
  expect_match(doc, "<w:gridSpan w:val=\"2\"/>", fixed = TRUE)
  expect_match(doc, "<w:vMerge w:val=\"restart\"/>", fixed = TRUE)
  # A less-than sign in the text stays text.
  expect_match(doc, "p &lt; .05", fixed = TRUE)
  # The R code folded under each result is the HTML page's, not the document's.
  expect_false(grepl("library(surveyframe)", doc, fixed = TRUE))
  expect_match(docx_part(f, "docProps/core.xml"), "In person or online?", fixed = TRUE)
  expect_true(file.exists(surveyframe:::sframe_record_paths(f)$results))
})

test_that("in the browser the pre-analysis plan comes as Word too", {
  local_mocked_bindings(sframe_in_webr = function() TRUE)
  d <- sframe_demo("two_group", preview = FALSE)
  f <- tempfile(fileext = ".docx")
  suppressMessages(render_report(d$instrument, NULL, output_file = f, format = "docx"))
  expect_zip_tests_clean(f)
  doc <- docx_part(f, "word/document.xml")
  expect_match(doc, "Pre-analysis plan: In person or online?", fixed = TRUE)
  expect_match(doc, ">The questionnaire<", fixed = TRUE)
  # The plan's page breaks carry over.
  expect_match(doc, "<w:pageBreakBefore/>", fixed = TRUE)
  # The questions as a numbered list, with their answer options under them.
  expect_match(doc, ">1. </w:t>", fixed = TRUE)
  expect_match(doc, "In person</w:t>", fixed = TRUE)
  expect_match(doc, "Bibliography", fixed = TRUE)
})

test_that("outside the browser a Word report still needs Quarto", {
  local_mocked_bindings(sframe_in_webr = function() FALSE)
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("two_group", preview = FALSE)
  expect_error(render_report(d$instrument, d$responses, output_file = tempfile(fileext = ".docx"),
                             format = "docx"),
               class = "sframe_missing_quarto")
})

test_that("the print view is the HTML report set for A4 and the print dialog", {
  d <- sframe_demo("two_group", preview = FALSE)
  f <- tempfile(fileext = ".html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressMessages(render_report(d$instrument, d$responses, output_file = f, format = "html"))
  pv <- surveyframe:::sframe_report_print_view(readLines(f, warn = FALSE, encoding = "UTF-8"))
  expect_length(pv, 1L)
  expect_match(pv, "size: A4;", fixed = TRUE)
  expect_match(pv, "margin: 20mm 18mm;", fixed = TRUE)
  expect_match(pv, "section ~ section { break-before: page; }", fixed = TRUE)
  expect_match(pv, "details.sf-code, .sf-print-steps, .sf-print-link, .sf-foot { display: none; }",
               fixed = TRUE)
  expect_match(pv, "window.print()", fixed = TRUE)
  expect_match(pv, "Save as PDF", fixed = TRUE)
  expect_match(pv, "class=\"sf-print-steps\"", fixed = TRUE)
  # The footer names the report and its questionnaire hash.
  expect_match(pv, "content: \"In person or online? (demonstration data) \\00b7  ", fixed = TRUE)
  expect_lt(regexpr("window.print()", pv, fixed = TRUE), regexpr("</body>", pv, fixed = TRUE))

  # The plan has its A4 page already, and keeps 1.
  p <- tempfile(fileext = ".html")
  suppressMessages(render_report(d$instrument, NULL, output_file = p, format = "html"))
  pv2 <- surveyframe:::sframe_report_print_view(readLines(p, warn = FALSE, encoding = "UTF-8"))
  expect_identical(lengths(regmatches(pv2, gregexpr("size: A4;", pv2, fixed = TRUE))), 1L)
  expect_identical(lengths(regmatches(pv2, gregexpr("class=\"sf-print-link\"", pv2, fixed = TRUE))), 1L)
  expect_match(pv2, "window.print()", fixed = TRUE)
})
