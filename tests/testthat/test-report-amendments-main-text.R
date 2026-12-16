# tests/testthat/test-report-amendments-main-text.R
#
# A preregistered study reports each amendment's reason and its deviation
# from the plan in the main text. The standard report gave only the number of
# amendments and sent the reader to the full report. Each report now lists
# every amendment under Amendments, after the Study section: its date, its
# kind, the version it leaves, its reason and its deviation from the plan.

amended_two_group <- function() {
  ins <- sframe_demo("two_group")$instrument
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins, path)
  published <- read_sframe(path)
  fixed <- published
  fixed$render$welcome$consent_text <- "I agree to take part."
  fixed <- suppressMessages(amend_sframe(published, fixed, "other",
                                         "Consent wording shortened", tier = "pipeline",
                                         version = "1.0.1"))
  revised <- fixed
  revised$analysis_plan[[1]]$research_question <- "Does attendance differ by format?"
  suppressMessages(amend_sframe(
    fixed, revised, "model_respecification",
    "Reviewer asked for a plainer research question",
    deviation_report = "The research question now names attendance alone. The test is unchanged.",
    version = "1.1.0"))
}

section_text <- function(report, section) {
  paste(utils::capture.output(sframe_report_section(report, section)), collapse = "\n")
}

test_that("each amendment's date, kind, reason and deviation are listed in Markdown", {
  ins <- amended_two_group()
  md <- surveyframe:::sframe_amendments_main_md(ins)
  expect_match(md, "## Amendments {#sec-amendments .unnumbered}", fixed = TRUE)
  expect_match(md, "now at version 1.1.0 after 2 amendments", fixed = TRUE)
  expect_match(md, "**Amendment 1:", fixed = TRUE)
  expect_match(md, "**Amendment 2:", fixed = TRUE)
  expect_match(md, "Consent wording shortened", fixed = TRUE)
  expect_match(md, "Reviewer asked for a plainer research question", fixed = TRUE)
  expect_match(md, "**Deviation from the plan:** The research question now names attendance alone.",
               fixed = TRUE)
  # A correction leaves the plan as declared, and says so.
  expect_match(md, "**Deviation from the plan:** None. A correction leaves the analysis plan as declared.",
               fixed = TRUE)
  expect_match(md, "Design amendment", fixed = TRUE)
  expect_match(md, "to version 1.1.0", fixed = TRUE)
  expect_identical(surveyframe:::sframe_amendments_main_md(sframe_demo("two_group")$instrument), "")
})

test_that("the standard Quarto report lists the amendments in its main text", {
  ins <- amended_two_group()
  d <- sframe_demo("two_group", preview = FALSE)
  report <- sframe_report_data(instrument = ins, data = d$responses)
  report$params$include_reproducibility <- FALSE
  meta <- section_text(report, "meta")
  expect_match(meta, "The questionnaire has 2 amendments, listed under Amendments.", fixed = TRUE)
  expect_false(grepl("render_report(sections = \"full\")", meta, fixed = TRUE))
  study <- section_text(report, "study")
  expect_match(study, "## Amendments {#sec-amendments .unnumbered}", fixed = TRUE)
  expect_match(study, "Reviewer asked for a plainer research question", fixed = TRUE)
  expect_match(study, "The research question now names attendance alone.", fixed = TRUE)
  # After the study itself
  expect_lt(regexpr("## Study", study, fixed = TRUE), regexpr("## Amendments", study, fixed = TRUE))
  # With the study left out, the amendments still print.
  report$params$include_study <- FALSE
  expect_match(section_text(report, "study"), "Consent wording shortened", fixed = TRUE)
})

test_that("the standard built-in report lists the amendments in its main text", {
  ins <- amended_two_group()
  d <- sframe_demo("two_group", preview = FALSE)
  out <- tempfile(fileext = ".html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressMessages(render_report(ins, d$responses, output_file = out,
                                 open = FALSE, sections = "standard"))
  html <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(html, "sf-amendments\">The questionnaire has 2 amendments, listed under Amendments.",
               fixed = TRUE)
  expect_match(html, "<h2>Amendments</h2>", fixed = TRUE)
  expect_match(html, "Reviewer asked for a plainer research question", fixed = TRUE)
  expect_match(html, "<strong>Deviation from the plan:</strong> The research question now names attendance alone.",
               fixed = TRUE)
  expect_match(html, "None. A correction leaves the analysis plan as declared.", fixed = TRUE)
  # In the main text, before the results
  expect_lt(regexpr("<h2>Amendments</h2>", html, fixed = TRUE),
            regexpr("<h2>Results</h2>", html, fixed = TRUE))
})
