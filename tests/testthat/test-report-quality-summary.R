# tests/testthat/test-report-quality-summary.R
#
# The standard report leaves out the data quality section, so a reader saw
# nothing of what the checks flagged. It now says so in 1 or 2 sentences
# beside the sample sentence, from the quality result the Quality screen
# shows, so the numbers agree. Each respondent counts once in the total. The
# full report keeps its Data Quality section and does not repeat the
# sentence. No responses, no sentence.

qs_text <- function(path) {
  trimws(gsub("\\s+", " ", xml2::xml_text(xml2::read_html(path))))
}

qs_count <- function(text, s) lengths(regmatches(text, gregexpr(s, text, fixed = TRUE)))

test_that("no flag gives the count, and names a missing speed cut-off", {
  d <- sframe_demo("two_group", preview = FALSE)
  qr <- sframe_plan_quality(d$responses, d$instrument)
  expect_identical(sframe_report_quality_summary(qr),
                   paste("The quality checks flagged none of the 60 responses.",
                         "No cut-off for fast answers was set."))
  one <- sframe_plan_quality(d$responses[1, , drop = FALSE], d$instrument)
  expect_match(sframe_report_quality_summary(one), "^The quality checks did not flag the 1 response\\.")
})

test_that("the summary agrees with the Quality screen and counts each person once", {
  d <- sframe_demo("first_survey", preview = FALSE)
  qr <- sframe_plan_quality(d$responses, d$instrument)
  s <- sframe_report_quality_summary(qr)
  expect_match(s, sprintf("The quality checks flagged %d of %d responses: ",
                          qr$summary$n_flagged, qr$summary$n_respondents), fixed = TRUE)
  per_check <- tapply(qr$flags$row, qr$flags$check, function(r) length(unique(r)))
  expect_gt(sum(per_check), qr$summary$n_flagged)
  expect_match(s, "3 answered too fast", fixed = TRUE)
  expect_match(s, "1 repeated an earlier response", fixed = TRUE)
  met <- sum(tapply(qr$flags$check, qr$flags$row, function(v) length(unique(v))) > 1)
  expect_match(s, paste(met, "met more than 1 of these"), fixed = TRUE)
  expect_match(s, "The plan excluded all of them.", fixed = TRUE)
  expect_false(grepl("No cut-off for fast answers", s, fixed = TRUE))
})

test_that("the summary says how many the plan excluded, and when exclusions are off", {
  d <- sframe_demo("first_survey", preview = FALSE)
  qr <- sframe_quality_results(d$responses, d$instrument, time_min = 30)
  expect_gt(qr$summary$n_flagged, 0)
  expect_identical(qr$summary$n_excluded, 0L)
  s <- sframe_report_quality_summary(qr)
  expect_match(s, "The plan excluded none of them.", fixed = TRUE)
  qr2 <- sframe_quality_results(d$responses, d$instrument, time_min = 30, exclude = "speed")
  expect_lt(qr2$summary$n_excluded, qr2$summary$n_flagged)
  expect_match(sframe_report_quality_summary(qr2),
               sprintf("The plan excluded %d of them.", qr2$summary$n_excluded), fixed = TRUE)
  expect_match(sframe_report_quality_summary(qr2, exclusions_off = TRUE),
               "The plan's exclusions were switched off.", fixed = TRUE)
})

test_that("no responses, no summary", {
  d <- sframe_demo("two_group", preview = FALSE)
  expect_null(sframe_report_quality_summary(NULL))
  expect_null(sframe_report_quality_summary(sframe_plan_quality(d$responses[0, ], d$instrument)))
  expect_length(sframe_report_sample_extras(NULL, d$instrument), 0)
})

test_that("the built-in standard report prints it once, the full report not at all", {
  skip_if_not_installed("xml2")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("first_survey", preview = FALSE)
  s <- sframe_report_quality_summary(sframe_plan_quality(d$responses, d$instrument))
  first <- sub(":.*$", "", s)
  for (sections in c("standard", "full")) {
    p <- tempfile(fileext = ".html")
    suppressWarnings(suppressMessages(
      render_report(d$instrument, d$responses, output_file = p, sections = sections, open = FALSE)))
    txt <- qs_text(p)
    expect_equal(qs_count(txt, first), if (sections == "standard") 1L else 0L, info = sections)
    if (sections == "standard") {
      expect_gt(regexpr(first, txt, fixed = TRUE)[[1]], regexpr("Of 55 responses", txt, fixed = TRUE)[[1]])
    }
  }
})

test_that("Quarto's report leaves it out only when the quality section is in", {
  d <- sframe_demo("first_survey", preview = FALSE)
  report <- sframe_report_data(instrument = d$instrument, data = d$responses)
  content <- if (!is.null(report$content)) report$content else report$sf_inputs$content
  first <- "The quality checks flagged 5 of 55 responses"
  expect_match(sframe_report_sample_md(content, include_quality = FALSE), first, fixed = TRUE)
  expect_false(grepl(first, sframe_report_sample_md(content, include_quality = TRUE), fixed = TRUE))
  expect_match(sframe_report_sample_md(content, include_quality = NULL), first, fixed = TRUE)
})

test_that("a Quarto render prints it in the standard report only", {
  skip_if_not_slow()
  skip_if_not_installed("xml2")
  skip_if(!nzchar(Sys.which("quarto")), "Quarto is not installed")
  old <- options(surveyframe.use_quarto = TRUE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("first_survey", preview = FALSE)
  for (sections in c("standard", "full")) {
    p <- tempfile(fileext = ".html")
    suppressWarnings(suppressMessages(
      render_report(d$instrument, d$responses, output_file = p, sections = sections, open = FALSE)))
    expect_equal(qs_count(qs_text(p), "The quality checks flagged 5 of 55 responses"),
                 if (sections == "standard") 1L else 0L, info = sections)
  }
})
