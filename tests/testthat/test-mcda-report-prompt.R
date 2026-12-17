# tests/testthat/test-mcda-report-prompt.R
# An MCDA result's prompt, the generic hint on how to read the method, is
# never exported. The report keeps the result sentence with its source, the
# notes built from the data and the calculation steps. The method's page on
# surveyframe.org carries the explanation.

mcda_prompt_results <- function() {
  d <- sframe_demo("mcdm_choice")
  res <- run_analysis_plan(d$responses, d$instrument, plots = FALSE)
  mcda <- Filter(function(r) is.list(r) && !is.na(sframe_decision_source_key(r$test)), res)
  list(d = d, results = mcda)
}

# A stretch of each prompt long enough to be its own, with any markup and
# extra spaces taken out.
mcda_prompt_snippets <- function(results) {
  p <- vapply(results, function(r) r$interpretation_prompt %||% r$prompt %||% "", "")
  p <- gsub("\\s+", " ", gsub("[*_`]", "", p[nzchar(p)]))
  unique(substr(p, 1, 60))
}

mcda_has_any <- function(text, snippets) {
  text <- gsub("\\s+", " ", text)
  any(vapply(snippets, function(s) grepl(s, text, fixed = TRUE), logical(1)))
}

test_that("every MCDA result still carries a prompt, so the check below has teeth", {
  r <- mcda_prompt_results()
  expect_length(r$results, 10L)
  expect_true(length(mcda_prompt_snippets(r$results)) >= 10L)
})

test_that("the results page shows no prompt box for an MCDA result", {
  r <- mcda_prompt_results()
  out <- render_results(r$results, r$d$instrument, output_file = tempfile(fileext = ".html"))
  html <- paste(readLines(out, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_false(mcda_has_any(html, mcda_prompt_snippets(r$results)))
  expect_false(grepl("<div class=\"prompt-box\">", html, fixed = TRUE))
})

test_that("the built-in HTML report holds no MCDA prompt and opens a steps appendix", {
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  r <- mcda_prompt_results()
  out <- tempfile(fileext = ".html")
  suppressMessages(suppressWarnings(render_report(r$d$instrument, r$d$responses,
    output_file = out, format = "html", open = FALSE)))
  html <- paste(readLines(out, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_false(mcda_has_any(html, mcda_prompt_snippets(r$results)))
  expect_match(html, "Calculation steps for", fixed = TRUE)
  expect_match(html, "<details class=\"sf-steps\">", fixed = TRUE)
  expect_match(html, "surveyframe.org/articles/docs/methods/decisions.html#topsis", fixed = TRUE)
})

test_that("the Quarto HTML and Word reports hold no MCDA prompt", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if(!nzchar(Sys.which("quarto")), "Quarto is not installed")
  old <- options(surveyframe.use_quarto = TRUE)
  on.exit(options(old), add = TRUE)
  r <- mcda_prompt_results()
  snippets <- mcda_prompt_snippets(r$results)
  for (fmt in c("html", "docx")) {
    out <- tempfile(fileext = paste0(".", fmt))
    suppressMessages(suppressWarnings(render_report(r$d$instrument, r$d$responses,
      output_file = out, format = fmt, open = FALSE)))
    text <- if (identical(fmt, "docx")) {
      dir <- tempfile("unz-")
      utils::unzip(out, files = "word/document.xml", exdir = dir)
      xml <- paste(readLines(file.path(dir, "word/document.xml"), warn = FALSE,
                             encoding = "UTF-8"), collapse = "")
      gsub("<[^>]+>", "", xml)
    } else paste(readLines(out, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    expect_false(mcda_has_any(text, snippets), info = fmt)
    expect_match(text, "Calculation steps for", fixed = TRUE, info = fmt)
  }
})
