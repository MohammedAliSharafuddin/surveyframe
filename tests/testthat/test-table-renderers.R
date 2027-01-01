# tests/testthat/test-table-renderers.R
#
# The table spec's 3 renderers: the same cells, headings, groups, indented
# rows, marks and notes in HTML, Typst and Markdown.

spec_table <- function() {
  x <- data.frame(term = c("(Intercept)", "Age", "Group: B"),
                  estimate = c(1.2345, -0.05, 12),
                  ci_low = c(0.5, -0.1, 10.1), ci_high = c(2, 0.2, 14),
                  p = c(0.0001, 0.04, 0.9999), n = c(40L, 40L, 20L))
  surveyframe:::sframe_table_decl(x, indent = c(0L, 0L, 1L),
                    marks = data.frame(row = 3, col = "term", mark = "a"),
                    notes = list(specific = c(a = "Reference level is A."),
                                 probability = "Two-sided tests."))
}

test_that("every renderer shows the same cell values", {
  cells <- sframe_apa_cells(spec_table())
  html <- surveyframe:::sframe_tbl_html(cells)
  md <- paste(surveyframe:::sframe_tbl_markdown(cells), collapse = "\n")
  typ <- surveyframe:::sframe_tbl_typst(cells)
  for (v in c("1.23", "-0.05", "12.00", "0.50", "14.00", "40", "20", ".040")) {
    expect_true(grepl(v, html, fixed = TRUE), info = paste("html", v))
    expect_true(grepl(v, md, fixed = TRUE), info = paste("markdown", v))
    expect_true(grepl(gsub("-", "\u2212", v, fixed = TRUE), typ, fixed = TRUE), info = paste("typst", v))
  }
  expect_match(html, "&lt;.001", fixed = TRUE)
  expect_match(md, "<.001", fixed = TRUE)
  expect_match(typ, "\\<.001", fixed = TRUE)
})

test_that("an interval's bounds sit under 1 spanning heading where the format allows", {
  cells <- sframe_apa_cells(spec_table())
  html <- surveyframe:::sframe_tbl_html(cells)
  expect_match(html, "colspan=\"2\" class=\"num\">95% CI</th>", fixed = TRUE)
  expect_match(html, "<th scope=\"col\" class=\"num\"><em>LL</em></th>", fixed = TRUE)
  typ <- surveyframe:::sframe_tbl_typst(cells)
  expect_match(typ, "table.cell(colspan: 2, align: center)[95% CI]", fixed = TRUE)
  expect_match(typ, "table.hline(start: 2, end: 4, stroke: 0.5pt)", fixed = TRUE)
  # A pipe table has no spanning heading, so each bound keeps its full name.
  md <- surveyframe:::sframe_tbl_markdown(cells)
  expect_match(md[1], "95% CI *LL*", fixed = TRUE)
})

test_that("APA rules frame the Typst table: top, below the header, bottom", {
  typ <- surveyframe:::sframe_tbl_typst(sframe_apa_cells(spec_table()))
  expect_identical(lengths(regmatches(typ, gregexpr("table.hline(stroke: 1pt)", typ, fixed = TRUE))), 2L)
  expect_match(typ, "table.header(", fixed = TRUE)
  expect_match(typ, "stroke: none", fixed = TRUE)
})

test_that("indented rows, marks and notes reach every format", {
  cells <- sframe_apa_cells(spec_table())
  html <- surveyframe:::sframe_tbl_html(cells, note = "General.")
  expect_match(html, "padding-left:2.2em\">Group: B<sup>a</sup>", fixed = TRUE)
  expect_match(html, "<em>Note.</em> General. CI = confidence interval", fixed = TRUE)
  expect_match(html, "<sup>a</sup> Reference level is A.", fixed = TRUE)
  expect_match(html, "Two-sided tests.", fixed = TRUE)
  md <- surveyframe:::sframe_tbl_markdown(cells)
  expect_true(any(grepl("\u00a0\u00a0Group: B^a^", md, fixed = TRUE)))
  notes <- surveyframe:::sframe_tbl_markdown_notes(cells, "General.")
  expect_identical(notes[2], "^a^ Reference level is A.")
  typ <- surveyframe:::sframe_tbl_typst(cells)
  expect_match(typ, "#h(1.5em)Group: B#super[a]", fixed = TRUE)
})

test_that("decimals line up in a column with mixed decimals", {
  v <- surveyframe:::sframe_decimal_align(c("12", "3.45", "<.001", ""))
  expect_identical(nchar(v[1:3], type = "chars"), c(6L, 5L, 5L))
  expect_identical(v[4], "")
  # A column sharing 1 number of decimals is left alone.
  expect_identical(surveyframe:::sframe_decimal_align(c("1.20", "13.45")), c("1.20", "13.45"))
})

test_that("a declared kind, digits, group and heading win over the guesses", {
  x <- data.frame(code = c(1, 2), est = c(0.12345, 0.5), lo = c(0.1, 0.2), hi = c(0.3, 0.9))
  x <- surveyframe:::sframe_table_decl(x, kinds = c(code = "text"), digits_by = c(est = 3),
                         groups = list("90% CI" = c("lo", "hi")),
                         labels = c(est = "<em>b</em>"))
  cells <- sframe_apa_cells(x)
  expect_identical(cells$est, c("0.123", "0.500"))
  spec <- attr(cells, "sframe_table_spec")$columns
  expect_identical(spec$group, c("", "", "90% CI", "90% CI"))
  expect_identical(spec$heading_html[2], "<em>b</em>")
  expect_identical(spec$align[1], "left")
})

test_that("a table split in 2 keeps its rows' indents and its marks", {
  cells <- sframe_apa_cells(spec_table())
  part <- surveyframe:::sframe_table_columns(cells, c("term", "estimate"))
  spec <- attr(part, "sframe_table_spec")
  expect_identical(spec$indent, c(0L, 0L, 1L))
  expect_identical(nrow(spec$marks), 1L)
})

test_that("Typst escapes the characters it reads as markup", {
  expect_identical(surveyframe:::sframe_typst_escape("a*b_c#d[e]$"), "a\\*b\\_c\\#d\\[e\\]\\$")
  expect_identical(surveyframe:::sframe_typst_heading("<em>M</em><sub>diff</sub>"), "#emph[M]#sub[diff]")
  expect_identical(surveyframe:::sframe_typst_heading("<em>R</em>\u00b2"), "#emph[R]\u00b2")
})

test_that("an italic heading followed by a superscript compiles in Typst", {
  skip_if_not_slow()
  q <- Sys.which("quarto")
  skip_if(!nzchar(q), "Quarto is not installed")
  x <- data.frame(Construct = c("a", "b"), r_squared = c(.2, .4), f2 = c(.1, .3))
  attr(x, "sframe_format") <- list(labels = c(f2 = "<em>f</em>\u00b2"))
  f <- tempfile(fileext = ".typ")
  writeLines(c("#set page(width: 16cm, height: auto)",
               surveyframe:::sframe_tbl_typst(sframe_apa_cells(x))), f, useBytes = TRUE)
  pdf <- sub("typ$", "pdf", f)
  res <- suppressWarnings(system2(q, c("typst", "compile", shQuote(f), shQuote(pdf)), stdout = TRUE, stderr = TRUE))
  expect_true(file.exists(pdf), info = paste(res, collapse = "\n"))
})

test_that("the Typst table compiles where Quarto is installed", {
  skip_if_not_slow()
  q <- Sys.which("quarto")
  skip_if(!nzchar(q), "Quarto is not installed")
  f <- tempfile(fileext = ".typ")
  writeLines(c("#set page(width: 16cm, height: auto)",
               surveyframe:::sframe_tbl_typst(sframe_apa_cells(spec_table()), note = "N.")), f)
  pdf <- sub("typ$", "pdf", f)
  res <- suppressWarnings(system2(q, c("typst", "compile", shQuote(f), shQuote(pdf)), stdout = TRUE, stderr = TRUE))
  expect_true(file.exists(pdf), info = paste(res, collapse = "\n"))
})

test_that("a column of long text is marked, so a phone can keep it wide enough to read", {
  x <- data.frame(Variable = c("How many times did you use the service?", "Age"), Verdict = c("Met", "Met"), M = c(1.5, 2.5))
  html <- sframe_tbl_html(x)
  expect_identical(lengths(regmatches(html, gregexpr("class=\"sf-text\"", html, fixed = TRUE))), 3L)
  expect_match(html, "<td>Met</td>", fixed = TRUE)
  expect_match(sframe_installed_text("inst", "templates", "report.scss"), ".sf-text { min-width: 11rem; }", fixed = TRUE)
})
