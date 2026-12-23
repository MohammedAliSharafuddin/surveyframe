# tests/testthat/test-print-numbers-whole.R
#
# Walkthrough findings W3 and W4, on the report the browser prints to PDF.
# The print styles let every table cell break anywhere, so in the
# first_survey Full report 50 printed as "5" above "0" and 39.35 as "39.3"
# above "5", and headers split mid-word. Number cells now stay whole, only
# a cell holding a long unbroken string may break inside it, and no word
# runs past the right margin. A figure's caption prints on the page of its
# chart.

print_view_pdf <- function(demo = "first_survey") {
  d <- sframe_demo(demo, preview = FALSE)
  dir <- tempfile("printpdf")
  dir.create(dir)
  out <- file.path(dir, "report.html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressMessages(render_report(d$instrument, data = d$responses, output_file = out, open = FALSE,
    format = "html", include_codebook = TRUE, include_quality = TRUE, include_missing = TRUE,
    include_descriptives = TRUE, include_reliability = TRUE, include_analysis = TRUE,
    include_models = TRUE, include_distributions = TRUE, include_provenance = TRUE,
    include_reproducibility = TRUE, sections = "full"))
  html <- surveyframe:::sframe_report_print_view(readLines(out, warn = FALSE, encoding = "UTF-8"))
  # The test prints the page itself, so the script that opens the print
  # dialog as the page loads is taken out. On CI the dialog could still be
  # open when printToPDF ran, which stops it with "Page is already being printed".
  html <- sub(surveyframe:::sframe_print_view_script, "", paste(html, collapse = "\n"), fixed = TRUE)
  expect_false(grepl("window.print(); }, 300)", html, fixed = TRUE))
  pv <- file.path(dir, "print_view.html")
  writeLines(html, pv, useBytes = TRUE)
  b <- sframe_chrome_session(width = 1000, height = 1400)
  on.exit(b$close(), add = TRUE)
  # The print view opens the print dialog as it loads, and a dialog still
  # open stops printToPDF with "Page is already being printed".
  b$Page$addScriptToEvaluateOnNewDocument(source = "window.print = function () {};")
  b$Page$navigate(paste0("file://", normalizePath(pv)))
  Sys.sleep(2)
  pdf <- b$Page$printToPDF(preferCSSPageSize = TRUE, printBackground = TRUE)
  path <- file.path(dir, "report.pdf")
  writeBin(jsonlite::base64_dec(pdf$data), path)
  list(html = paste(html, collapse = "\n"), pdf = path)
}

pdf_words <- function(path) {
  bb <- tempfile(fileext = ".html")
  system2("pdftotext", c("-bbox", shQuote(path), shQuote(bb)))
  x <- readLines(bb, warn = FALSE, encoding = "UTF-8")
  m <- regmatches(x, regexec("<word xMin=\"([0-9.]+)\" yMin=\"[0-9.]+\" xMax=\"([0-9.]+)\" yMax=\"[0-9.]+\">(.*)</word>", x))
  m <- m[lengths(m) == 4]
  pw <- as.numeric(sub(".*width=\"([0-9.]+)\".*", "\\1", grep("<page ", x, value = TRUE)[1]))
  list(words = vapply(m, `[`, "", 4), right = vapply(m, function(z) as.numeric(z[3]), 0), page_width = pw)
}

test_that("the printed report keeps every number whole and nothing past the margin", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  skip_if(!nzchar(Sys.which("pdftotext")), "pdftotext not found")
  r <- print_view_pdf()
  cells <- regmatches(r$html, gregexpr("<td class=\"num\">[^<]+</td>", r$html))[[1]]
  nums <- unique(gsub("<[^>]+>", "", cells))
  nums <- nums[grepl("^[0-9][0-9.,]*$", nums) & nchar(nums) >= 2]
  expect_gt(length(nums), 20)
  w <- pdf_words(r$pdf)
  missing <- setdiff(nums, w$words)
  expect_identical(missing, character(0))
  # The right margin is 18 mm, about 51 points.
  expect_lte(max(w$right), w$page_width - 49)
})

test_that("each figure's caption prints on the page of its chart", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  skip_if(!nzchar(Sys.which("pdftotext")), "pdftotext not found")
  skip_if(!nzchar(Sys.which("pdfimages")), "pdfimages not found")
  r <- print_view_pdf()
  imgs <- system2("pdfimages", c("-list", shQuote(r$pdf)), stdout = TRUE)[-(1:2)]
  img_pages <- as.integer(sub("^\\s*([0-9]+).*", "\\1", imgs))
  n_pages <- length(strsplit(paste(system2("pdftotext", c(shQuote(r$pdf), "-"), stdout = TRUE),
                                   collapse = "\n"), "\f", fixed = TRUE)[[1]])
  cap_pages <- integer(0)
  for (p in seq_len(n_pages)) {
    txt <- system2("pdftotext", c("-f", p, "-l", p, "-raw", shQuote(r$pdf), "-"), stdout = TRUE)
    k <- sum(grepl("^Figure [0-9]+$", trimws(txt)))
    cap_pages <- c(cap_pages, rep(p, k))
  }
  expect_gt(length(img_pages), 3)
  expect_identical(cap_pages, img_pages)
})
