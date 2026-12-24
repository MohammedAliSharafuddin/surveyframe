# tests/testthat/test-number-check-names.R
#
# The number check reads the name beside a statistic, reads statistics
# written in ordinary words, and says how many numbers it did not read.
# Invented data: the two_group and tourism_services demos. The sentences
# below were written by hand for these tests. None comes from the planted
# error trial in data-raw/measure_number_check.R.

nc_two <- function() {
  d <- sframe_demo("two_group")
  run_analysis_plan(d$responses, d$instrument)
}

nc_tourism <- function() {
  d <- sframe_demo("tourism_services")
  suppressWarnings(suppressMessages(run_analysis_plan(d$responses, d$instrument)))
}

test_that("one scale's alpha reported for another scale is flagged", {
  res <- nc_tourism()
  alpha <- "\u03b1"
  ok <- paste0("Cronbach's ", alpha, " = .77, 95% CI [.67, .84], for Sustainability perception (2 items, N = 120).")
  expect_identical(sframe_number_check(ok, res)$flagged, 0L)
  # .84 and [.78, .88] belong to Digital marketing effectiveness.
  swap <- paste0("Cronbach's ", alpha, " = .84, 95% CI [.78, .88], for Sustainability perception (2 items, N = 120).")
  x <- sframe_number_check(swap, res)$numbers
  expect_setequal(x$number[!x$found], c(".84", ".78", ".88"))
  short <- paste0("Sustainability perception was reliable, ", alpha, " = .84.")
  expect_identical(sframe_number_check(short, res)$flagged, 1L)
  plain <- paste0("Reliability was good, ", alpha, " = .84.")
  expect_identical(sframe_number_check(plain, res)$flagged, 0L)
})

test_that("one group's mean reported as the other group's is flagged", {
  res <- nc_two()
  ok <- "Scores were higher in the In person group (M = 6.80, SD = 2.14) than the Online group (M = 4.90, SD = 2.23)."
  expect_identical(sframe_number_check(ok, res)$flagged, 0L)
  swap <- "Scores were higher in the In person group (M = 4.90, SD = 2.23) than the Online group (M = 6.80, SD = 2.14)."
  expect_identical(sframe_number_check(swap, res)$flagged, 4L)
})

test_that("an interval bound changed to equal the other bound is flagged", {
  res <- nc_two()
  expect_identical(sframe_number_check("d = 0.87, 95% CI [1.36, 1.36].", res)$flagged, 1L)
  expect_identical(sframe_number_check("d = 0.87, 95% CI [0.42, 0.42].", res)$flagged, 1L)
})

test_that("statistics written in ordinary words are read", {
  res <- nc_two()
  lines <- c("The mean for the in-person group was 6.80.",
             "The effect was large (Cohen's d of 0.87).",
             "The difference was significant (p-value of .001).",
             "The 95% CI ran from 0.42 to 1.36.",
             "95% CI: 0.42, 1.36",
             "95% CI = 0.42-1.36")
  for (l in lines) {
    x <- sframe_number_check(l, res)
    expect_gt(x$checked, 0)
    expect_identical(x$flagged, 0L, info = l)
  }
  wrong <- c("The mean for the in-person group was 6.90.", "The effect was large (Cohen's d of 0.97).",
             "The difference was significant (p-value of .004).", "The 95% CI ran from 0.42 to 1.46.",
             "95% CI: 0.42, 1.46", "95% CI = 0.42-1.46")
  for (l in wrong) expect_identical(sframe_number_check(l, res)$flagged, 1L, info = l)
  expect_identical(sframe_number_check("Alpha was .84 for every scale.", nc_tourism())$flagged, 0L)
  expect_identical(sframe_number_check("Alpha was .64 for every scale.", nc_tourism())$flagged, 1L)
})

test_that("a decimal comma is read as a decimal point", {
  res <- nc_two()
  x <- sframe_number_check("M=6,80", res)
  expect_identical(x$numbers$number, "6.80")
  expect_identical(x$flagged, 0L)
  expect_identical(sframe_number_check("M=6,90", res)$flagged, 1L)
})

test_that("rows of a table are read, in Markdown, HTML and Word", {
  res <- nc_two()
  md <- c("| Group | M | SD |", "|---|---|---|", "| In person | 6.80 | 2.14 |", "| Online | 4.90 | 2.93 |")
  x <- sframe_number_check(md, res)
  expect_identical(x$checked, 4L)
  expect_identical(x$numbers$number[!x$numbers$found], "2.93")
  html <- tempfile(fileext = ".html")
  writeLines(c("<table><tr><th>Group</th><th>M</th></tr>",
               "<tr><td>In person</td><td>6.80</td></tr><tr><td>Online</td><td>4.97</td></tr></table>"), html)
  x <- sframe_number_check(html, res)
  expect_identical(x$checked, 2L)
  expect_identical(x$numbers$number[!x$numbers$found], "4.97")
  # A Word file holds its text in word/document.xml. The check reads only
  # that part, so a zip with that part alone stands in for a whole file.
  skip_if(!nzchar(Sys.which("zip")), "No zip program on this machine")
  cell <- function(t) paste0("<w:tc><w:p><w:r><w:t>", t, "</w:t></w:r></w:p></w:tc>")
  row <- function(...) paste0("<w:tr>", paste(vapply(c(...), cell, ""), collapse = ""), "</w:tr>")
  xml <- paste0("<?xml version=\"1.0\" encoding=\"UTF-8\"?><w:document><w:body>",
                "<w:p><w:r><w:t>Table 1</w:t></w:r></w:p><w:tbl>", row("Group", "M"), row("In person", "6.80"),
                row("Online", "4.97"), "</w:tbl></w:body></w:document>")
  dir <- tempfile("docx")
  dir.create(file.path(dir, "word"), recursive = TRUE)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  writeLines(xml, file.path(dir, "word", "document.xml"))
  docx <- file.path(dir, "draft.docx")
  old <- setwd(dir)
  on.exit(setwd(old), add = TRUE)
  utils::zip(docx, "word/document.xml", flags = "-q")
  setwd(old)
  x <- sframe_number_check(docx, res)
  expect_identical(x$checked, 2L)
  expect_identical(x$numbers$number[!x$numbers$found], "4.97")
})

test_that("the check always says how many numbers it did not read, and where", {
  res <- nc_two()
  x <- sframe_number_check(c("The mean for the in-person group was 6.80, against 4.90 online.", "End."), res)
  expect_identical(x$flagged, 0L)
  expect_identical(x$not_read, 1L)
  expect_identical(x$unread$number, "4.90")
  expect_identical(x$unread$line, 1L)
  out <- capture.output(print(x))
  expect_match(out[1], "1 number not read", fixed = TRUE)
  expect_true(any(grepl("line 1: 4.90", out, fixed = TRUE)))
  clean <- sframe_number_check("t(57.89) = 3.36, p = .001.", res)
  expect_identical(clean$not_read, 0L)
  expect_match(capture.output(print(clean))[1], "0 numbers not read", fixed = TRUE)
})

test_that("wording, years, code and front matter are not counted as unread numbers", {
  res <- nc_two()
  qmd <- tempfile(fileext = ".qmd")
  writeLines(c("---", "title: Study 2", "date: 2026-12-24", "---", "",
               "Table 1 and Figure 2 show it (Smith, 2019).", "```{r}", "set.seed(123)", "```",
               "The groups differed, p < .05, t(57.89) = 3.36."), qmd)
  x <- sframe_number_check(qmd, res)
  expect_identical(x$not_read, 0L)
  expect_identical(x$flagged, 0L)
})
