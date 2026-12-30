# tests/testthat/test-report-method-references.R
#
# A report with answers cites the sources of each method that ran, beside its
# result, so they reach the References section as they do in the plan. From
# 0.4.3 the report listed only R, surveyframe and the user's own sources.

test_that("every method with a source gives a line that cites all of them", {
  cits <- surveyframe:::.sframe_citations
  methods <- setdiff(unique(unlist(lapply(cits, `[[`, "use"))), "all")
  expect_gt(length(methods), 30)
  for (m in methods) {
    line <- surveyframe:::sframe_method_references_line(
      list(citations = surveyframe:::sframe_citations_for_test(m)))
    keys <- surveyframe:::sframe_method_citation_keys(m)
    expect_identical(line$cite, paste0("[", paste0("@", keys, collapse = "; "), "]"), info = m)
    expect_identical(line$label, if (length(keys) > 1) "Method references" else "Method reference", info = m)
  }
})

test_that("a result with no method source, or that failed, gives no line", {
  f <- surveyframe:::sframe_method_references_line
  expect_null(f(list(citations = surveyframe:::sframe_citations_for_test("frequency"))))
  expect_null(f(list(citations = NULL)))
  expect_null(f(list(error = "No data", citations = surveyframe:::sframe_citations_for_test("t_test_ind"))))
})

report_text <- function(path) {
  html <- paste(readLines(path, warn = FALSE), collapse = " ")
  gsub("\\s+", " ", gsub("<[^>]+>", " ", html))
}

test_that("the built-in report cites each method and lists its sources", {
  d <- sframe_demo("two_group")
  path <- tempfile(fileext = ".html")
  surveyframe:::.render_report_html(d$instrument, data = d$responses, output_path = path)
  text <- report_text(path)
  expect_match(text, "Method references: \\(Cohen, 1988; Field, 2018\\)")
  expect_match(text, "Method references: \\(Cohen, 1988; Mann (&amp;|&) Whitney, 1947\\)")
  refs <- sub(".*References (Cohen, J\\.)", "\\1", text)
  for (w in c("Cohen, J. (1988)", "Field, A. (2018)", "Mann, H. B.", "R Core Team", "Sharafuddin, M. A."))
    expect_equal(lengths(regmatches(refs, gregexpr(w, refs, fixed = TRUE))), 1L, info = w)
  expect_false(grepl("[@", text, fixed = TRUE))
})

test_that("the Quarto report cites each method and lists its sources once", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if(!nzchar(Sys.which("quarto")), "Quarto not available")
  d <- sframe_demo("two_group")
  out <- suppressMessages(render_report(d$instrument, data = d$responses,
                                        output_file = tempfile(fileext = ".html")))
  skip_if(!identical(attr(out, "engine"), "quarto"), "Quarto render fell back to the built-in engine")
  html <- paste(readLines(out, warn = FALSE), collapse = "\n")
  ids <- regmatches(html, gregexpr('id="ref-[^"]+"', html))[[1]]
  expect_setequal(ids, sprintf('id="ref-%s"', c("cohen_1988", "field_2018", "mann_1947", "r_core", "surveyframe")))
  expect_false(any(duplicated(ids)))
  expect_match(report_text(out), "Method references: \\( ?Cohen, 1988 ?; Field, 2018 ?\\)")
})
