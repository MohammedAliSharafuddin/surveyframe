# tests/testthat/test-print-layout.R
#
# The plan and the registration answers print on A4: page numbers with the
# title and hash in the footer, the questionnaire and the analysis plan
# each on a new page, headings kept with what follows, and a link to print
# that shows on screen only.

plan_page <- function(name = "two_group") {
  ins <- sframe_demo(name, preview = FALSE)$instrument
  out <- tempfile(fileext = ".html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressMessages(render_report(ins, output_file = out, open = FALSE))
  list(ins = ins, file = out, html = paste(readLines(out, warn = FALSE), collapse = "\n"))
}

answers_page <- function(name = "first_survey") {
  ins <- sframe_demo(name)$instrument
  out <- tempfile(fileext = ".html")
  suppressMessages(sframe_registration_answers(ins, "osf", output_file = out, format = "html"))
  list(ins = ins, file = out, html = paste(readLines(out, warn = FALSE), collapse = "\n"))
}

expect_a4_print <- function(page) {
  expect_match(page$html, "@page {", fixed = TRUE)
  expect_match(page$html, "size: A4;", fixed = TRUE)
  expect_match(page$html, "margin: 20mm 18mm;", fixed = TRUE)
  expect_match(page$html, "counter(page)", fixed = TRUE)
  expect_match(page$html, surveyframe:::sframe_short_hash(page$ins), fixed = TRUE)
  expect_match(page$html, "h1, h2, h3 { break-after: avoid; }", fixed = TRUE)
  expect_match(page$html, "<p class=\"sf-print-link\"><a href=\"#\" onclick=\"window.print(); return false;\">Print or save as PDF</a></p>",
               fixed = TRUE)
  expect_match(page$html, ".sf-print-link { display: none; }", fixed = TRUE)
}

test_that("the plan prints on A4 with the title and hash in the footer", {
  p <- plan_page()
  expect_a4_print(p)
  expect_match(p$html, "In person or online?", fixed = TRUE)
  expect_match(p$html, "<h2 class=\"sf-new-page\">The questionnaire</h2>", fixed = TRUE)
  expect_match(p$html, "<h2 class=\"sf-new-page\">Pre-declared analysis plan</h2>", fixed = TRUE)
  expect_match(p$html, ".sf-new-page { break-before: page; }", fixed = TRUE)
  expect_match(p$html, "caption, thead { break-after: avoid; }", fixed = TRUE)
  expect_match(p$html, "table { display: table; width: 100%; table-layout: auto;", fixed = TRUE)
})

test_that("a title with quotes or markup stays inside the footer string", {
  css <- surveyframe:::sframe_print_css("A \"quoted\" </style> title", "abc123")
  expect_false(grepl("</style>", css, fixed = TRUE))
  expect_match(css, "A \\\"quoted\\\" \\3c /style> title", fixed = TRUE)
})

test_that("the registration answers number each question and gather the form's own choices", {
  a <- answers_page()
  expect_a4_print(a)
  expect_match(a$html, "<h3><span class=\"sf-qn\">Q7</span>Research questions or hypotheses</h3>", fixed = TRUE)
  expect_match(a$html, "<aside class=\"sf-form\"><h2>Choose these on the registry's form</h2>", fixed = TRUE)
  expect_match(a$html, "<dt><span class=\"sf-qn\">Q4</span>License</dt>", fixed = TRUE)
  expect_false(grepl("Asks:", a$html, fixed = TRUE))
  expect_false(grepl("sf-chosen", a$html, fixed = TRUE))
})

# The A4 PDFs themselves, printed by Chrome. Runs on the Ubuntu release CI
# job, where Chrome is installed, and needs pdftotext to read the pages.
test_that("no page of either PDF ends on a heading", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  skip_if(!nzchar(Sys.which("pdftotext")), "pdftotext not found")
  b <- sframe_chrome_session(width = 1000, height = 1400)
  on.exit(b$close(), add = TRUE)
  for (page in list(plan = plan_page(), answers = answers_page())) {
    b$Page$navigate(paste0("file://", normalizePath(page$file)))
    Sys.sleep(1)
    pdf <- b$Page$printToPDF(preferCSSPageSize = TRUE, printBackground = TRUE)
    path <- tempfile(fileext = ".pdf")
    writeBin(jsonlite::base64_dec(pdf$data), path)
    txt <- system2("pdftotext", c("-layout", shQuote(path), "-"), stdout = TRUE)
    pages <- strsplit(paste(txt, collapse = "\n"), "\f", fixed = TRUE)[[1]]
    pages <- pages[nzchar(trimws(pages))]
    message(sprintf("%s: %d A4 pages", page$ins$meta$title, length(pages)))
    heads <- regmatches(page$html, gregexpr("(?<=<h[23]>|<h2 class=\"sf-new-page\">)[^<]+(?=</h[23]>)",
                                            page$html, perl = TRUE))[[1]]
    heads <- trimws(surveyframe:::sframe_html_unescape(heads))
    hash <- surveyframe:::sframe_short_hash(page$ins)
    for (i in seq_along(pages)) {
      lines <- trimws(strsplit(pages[[i]], "\n", fixed = TRUE)[[1]])
      lines <- lines[nzchar(lines) & !grepl(hash, lines, fixed = TRUE) &
                       !grepl("^Page [0-9]+ of [0-9]+$", lines)]
      last <- lines[length(lines)]
      expect_false(last %in% heads, info = sprintf("page %d ends on '%s'", i, last))
    }
  }
})
