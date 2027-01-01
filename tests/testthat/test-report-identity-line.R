# tests/testthat/test-report-identity-line.R
#
# A response that came through a surveyframe collector carries the time it
# arrived, and nothing about who sent it. The report says so after the
# sample sentence: "Respondents' identity was not verified.", with how many
# responses carry an arrival time and the first and last date. The line is
# printed only when the responses carry sframe_received_at, in the standard
# and the full report, by the built-in writer and by Quarto.

idl_head <- "Respondents' identity was not verified."

idl_demo <- function(times = TRUE) {
  d <- sframe_demo("two_group", preview = FALSE)
  if (isTRUE(times)) {
    n <- nrow(d$responses)
    d$responses$sframe_received_at <- format(
      as.POSIXct("2027-03-03 10:00:00", tz = "UTC") + (seq_len(n) - 1) * 86400,
      "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  }
  d
}

idl_text <- function(path) {
  html <- xml2::read_html(path)
  trimws(gsub("\\s+", " ", xml2::xml_text(html)))
}

test_that("arrival times are read as UTC, with their offset", {
  t <- sframe_arrival_times(c("2027-03-03T10:02:00Z", "2027-03-03T10:02:00+04:00",
                              "2027-03-03 10:02", "2027-03-03T10:02:00.250-05:30",
                              "", NA, "yesterday", "2027-13-40T10:00:00Z",
                              "2027-03-03T10:02:00+25:00"))
  expect_s3_class(t, "POSIXct")
  expect_identical(attr(t, "tzone"), "UTC")
  expect_equal(format(t[1:4], "%Y-%m-%d %H:%M:%S", tz = "UTC"),
               c("2027-03-03 10:02:00", "2027-03-03 06:02:00",
                 "2027-03-03 10:02:00", "2027-03-03 15:32:00"))
  expect_true(all(is.na(t[5:9])))
  p <- as.POSIXct("2027-03-03 10:02:00", tz = "Asia/Dubai")
  expect_equal(format(sframe_arrival_times(p), "%H:%M", tz = "UTC"), "06:02")
  expect_true(all(is.na(sframe_arrival_times(c(1, 2)))))
  expect_length(sframe_arrival_times(character(0)), 0)
})

test_that("the identity line gives the count and the first and last date", {
  d <- idl_demo()
  s <- sframe_report_identity_sentence(d$responses)
  n <- nrow(d$responses)
  last <- sframe_plan_date_when(as.POSIXct("2027-03-03", tz = "UTC") + (n - 1) * 86400, time = FALSE)
  expect_identical(s, paste0(idl_head, " All ", n, " responses carry the time they arrived, ",
                             "from 3 March 2027 to ", last, " (UTC)."))

  r <- d$responses
  r$sframe_received_at[1:3] <- c(NA, "", "not a time")
  expect_match(sframe_report_identity_sentence(r),
               paste0(n - 3, " of ", n, " responses carry the time they arrived"), fixed = TRUE)

  r$sframe_received_at <- "2027-03-03T23:59:00+01:00"
  expect_match(sframe_report_identity_sentence(r), "on 3 March 2027 (UTC).", fixed = TRUE)

  r$sframe_received_at <- NA
  expect_identical(sframe_report_identity_sentence(r),
                   paste(idl_head, sprintf("None of the %d responses carries a readable arrival time.", n)))
  expect_identical(sframe_report_identity_sentence(r[1, , drop = FALSE]),
                   paste(idl_head, "The 1 response carries no readable arrival time."))
})

test_that("no arrival time column, or no responses, prints no line", {
  d <- idl_demo(times = FALSE)
  expect_null(sframe_report_identity_sentence(d$responses))
  expect_null(sframe_report_identity_sentence(NULL))
  expect_null(sframe_report_identity_sentence(idl_demo()$responses[0, ]))
})

test_that("the line counts every response, before the plan's exclusions", {
  d <- idl_demo()
  screened <- d$responses[-(1:5), ]
  attr(screened, "sframe_full_data") <- d$responses
  expect_match(sframe_report_identity_sentence(screened),
               paste("All", nrow(d$responses), "responses"), fixed = TRUE)
})

test_that("the built-in writer prints the line after the sample sentence, standard and full", {
  skip_if_not_installed("xml2")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  for (sections in c("standard", "full")) {
    d <- idl_demo()
    p <- tempfile(fileext = ".html")
    suppressWarnings(suppressMessages(
      render_report(d$instrument, d$responses, output_file = p, sections = sections, open = FALSE)))
    txt <- idl_text(p)
    at_sample <- regexpr("The analyses use", txt, fixed = TRUE)[[1]]
    at_line <- regexpr(idl_head, txt, fixed = TRUE)[[1]]
    expect_true(at_sample > 0, info = sections)
    expect_true(at_line > at_sample, info = sections)
    expect_match(txt, "carry the time they arrived, from 3 March 2027", fixed = TRUE, info = sections)
    expect_false(grepl("open link", txt, ignore.case = TRUE), info = sections)

    d <- idl_demo(times = FALSE)
    p <- tempfile(fileext = ".html")
    suppressWarnings(suppressMessages(
      render_report(d$instrument, d$responses, output_file = p, sections = sections, open = FALSE)))
    expect_false(grepl(idl_head, idl_text(p), fixed = TRUE), info = sections)
  }
})

test_that("Quarto's report prints the same line after the sample sentence", {
  d <- idl_demo()
  report <- sframe_report_data(instrument = d$instrument, data = d$responses)
  out <- paste(utils::capture.output(sframe_report_section(report, "study"),
                                     sframe_report_section(report, "results")), collapse = "\n")
  at_sample <- regexpr("The analyses use", out, fixed = TRUE)[[1]]
  at_line <- regexpr(idl_head, out, fixed = TRUE)[[1]]
  expect_true(at_sample > 0)
  expect_true(at_line > at_sample)
  expect_equal(lengths(regmatches(out, gregexpr(idl_head, out, fixed = TRUE))), 1L)

  d <- idl_demo(times = FALSE)
  report <- sframe_report_data(instrument = d$instrument, data = d$responses)
  out <- paste(utils::capture.output(sframe_report_section(report, "study"),
                                     sframe_report_section(report, "results")), collapse = "\n")
  expect_false(grepl(idl_head, out, fixed = TRUE))
})

test_that("content saved before the line existed still prints its sample sentence", {
  expect_identical(sframe_report_sample_md(list(sample_md = "The analyses use all 60 responses.")),
                   "The analyses use all 60 responses.")
  expect_null(sframe_report_sample_md(list()))
})

test_that("a Quarto render prints the line, standard and full", {
  skip_if_not_slow()
  skip_if_not_installed("xml2")
  skip_if(!nzchar(Sys.which("quarto")), "Quarto is not installed")
  old <- options(surveyframe.use_quarto = TRUE)
  on.exit(options(old), add = TRUE)
  for (sections in c("standard", "full")) {
    d <- idl_demo()
    p <- tempfile(fileext = ".html")
    suppressWarnings(suppressMessages(
      render_report(d$instrument, d$responses, output_file = p, sections = sections, open = FALSE)))
    # Quarto prints the apostrophe as a typographic one.
    txt <- gsub("\u2019", "'", idl_text(p), fixed = TRUE)
    expect_true(regexpr(idl_head, txt, fixed = TRUE)[[1]] > regexpr("The analyses use", txt, fixed = TRUE)[[1]],
                info = sections)
  }
})
