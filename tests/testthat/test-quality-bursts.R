# tests/testthat/test-quality-bursts.R
#
# Invented answers sent through a survey link tend to arrive together. The
# quality check now looks for bursts: any stretch in which at least
# burst_count responses arrived within burst_minutes, by sframe_received_at,
# the time the collector wrote. The respondent's device sets started_at and
# submitted_at, so a burst is found whatever they say. Overlapping
# stretches join into 1. A burst never excludes anyone and does not count
# towards the flags. The answers below are invented for the test.

qb_demo <- function(n, times) {
  d <- sframe_demo("two_group", preview = FALSE)
  r <- d$responses[rep(seq_len(nrow(d$responses)), length.out = n), , drop = FALSE]
  rownames(r) <- NULL
  r$respondent_id <- sprintf("INV%05d", seq_len(n))
  # Different answers on every row.
  num <- vapply(r, is.numeric, logical(1))
  num[names(num) %in% c("respondent_id")] <- FALSE
  if (any(num)) r[[names(r)[num][1]]] <- seq_len(n)
  r$sframe_received_at <- times
  list(instrument = d$instrument, responses = r)
}

qb_iso <- function(t) format(t, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")

qb_t0 <- as.POSIXct("2027-03-03 10:02:00", tz = "UTC")

test_that("200 answers in 5 minutes are 1 burst, and nobody is flagged for it", {
  set.seed(11)
  d <- qb_demo(200, qb_iso(qb_t0 + sort(runif(200, 0, 300))))
  qr <- sframe_quality_results(d$responses, d$instrument)
  b <- qr$bursts
  expect_true(b$checked)
  expect_equal(nrow(b$table), 1L)
  expect_equal(b$table$n, 200L)
  expect_equal(sort(b$rows[[1]]), 1:200)
  expect_identical(attr(b$table$first, "tzone"), "UTC")
  base <- sframe_quality_results(d$responses, d$instrument, burst_count = NULL)
  expect_identical(qr$summary, base$summary)
  expect_identical(qr$flags, base$flags)
  expect_identical(qr$exclusions, base$exclusions)
  expect_false(base$bursts$checked)
})

test_that("invented start and submit times do not hide a burst", {
  set.seed(12)
  d <- qb_demo(200, qb_iso(qb_t0 + sort(runif(200, 0, 300))))
  spread <- qb_t0 + sort(runif(200, 0, 14 * 86400))
  d$responses$started_at <- qb_iso(spread - 300)
  d$responses$submitted_at <- qb_iso(spread)
  b <- sframe_quality_results(d$responses, d$instrument)$bursts
  expect_equal(b$table$n, 200L)
})

test_that("200 answers spread over 2 weeks hold no burst", {
  d <- qb_demo(200, qb_iso(qb_t0 + seq(0, 14 * 86400, length.out = 200)))
  b <- sframe_quality_results(d$responses, d$instrument)$bursts
  expect_true(b$checked)
  expect_equal(nrow(b$table), 0L)
  expect_length(b$rows, 0)
})

test_that("exactly 19 is no burst, exactly 20 is 1", {
  far <- qb_t0 + 86400 * (1:30)
  d19 <- qb_demo(49, qb_iso(c(qb_t0 + seq(0, 600, length.out = 19), far)))
  d20 <- qb_demo(50, qb_iso(c(qb_t0 + seq(0, 600, length.out = 20), far)))
  expect_equal(nrow(sframe_quality_results(d19$responses, d19$instrument)$bursts$table), 0L)
  b <- sframe_quality_results(d20$responses, d20$instrument)$bursts
  expect_equal(b$table$n, 20L)
  expect_equal(format(b$table$first, "%H:%M", tz = "UTC"), "10:02")
  expect_equal(format(b$table$last, "%H:%M", tz = "UTC"), "10:12")
})

test_that("2 separate bursts are 2 rows, and overlapping stretches join", {
  t <- c(qb_t0 + seq(0, 300, length.out = 25),
         qb_t0 + 86400 + seq(0, 300, length.out = 30),
         qb_t0 + 3 * 86400)
  d <- qb_demo(length(t), qb_iso(t))
  b <- sframe_quality_results(d$responses, d$instrument)$bursts
  expect_equal(b$table$n, c(25L, 30L))
  expect_equal(lengths(b$rows), c(25L, 30L))
  # 60 answers 1 every 30 seconds: every 10-minute stretch holds 21, and the
  # stretches overlap, so they join into 1 burst of 60.
  d <- qb_demo(60, qb_iso(qb_t0 + 30 * (0:59)))
  b <- sframe_quality_results(d$responses, d$instrument)$bursts
  expect_equal(b$table$n, 60L)
})

test_that("missing and unreadable arrival times are left out and counted", {
  t <- qb_iso(qb_t0 + seq(0, 300, length.out = 25))
  t[1:3] <- c(NA, "", "soon")
  d <- qb_demo(25, t)
  b <- sframe_quality_results(d$responses, d$instrument)$bursts
  expect_equal(b$n_no_time, 3L)
  expect_equal(b$table$n, 22L)
  expect_false(any(1:3 %in% unlist(b$rows)))
  d$responses$sframe_received_at <- NA
  b <- sframe_quality_results(d$responses, d$instrument)$bursts
  expect_false(b$checked)
  expect_equal(b$n_no_time, 25L)
})

test_that("no arrival time column: not checked, and the report says nothing", {
  d <- sframe_demo("two_group", preview = FALSE)
  qr <- sframe_quality_results(d$responses, d$instrument)
  expect_false(qr$bursts$checked)
  expect_null(sframe_report_burst_sentence(qr))
  expect_match(paste(utils::capture.output(print(qr)), collapse = "\n"),
               "not checked, since no response carries an arrival time", fixed = TRUE)
})

test_that("arrival times in other time zones are read as UTC", {
  # 25 answers between 14:02 and 14:07 at +04:00, which is 10:02 to 10:07 UTC,
  # and 25 more the same 5 minutes later written at -05:00.
  a <- format(qb_t0 + 4 * 3600 + seq(0, 300, length.out = 25), "%Y-%m-%dT%H:%M:%S+04:00", tz = "UTC")
  b <- format(qb_t0 - 5 * 3600 + 300 + seq(0, 300, length.out = 25), "%Y-%m-%dT%H:%M:%S-05:00", tz = "UTC")
  d <- qb_demo(50, c(a, b))
  bt <- sframe_quality_results(d$responses, d$instrument)$bursts$table
  expect_equal(bt$n, 50L)
  expect_equal(format(bt$first, "%H:%M", tz = "UTC"), "10:02")
  expect_equal(format(bt$last, "%H:%M", tz = "UTC"), "10:12")
})

test_that("the settings are checked", {
  d <- sframe_demo("two_group", preview = FALSE)
  expect_error(sframe_quality_results(d$responses, d$instrument, burst_count = 1), class = "sframe_error")
  expect_error(sframe_quality_results(d$responses, d$instrument, burst_count = 2.5), class = "sframe_error")
  expect_error(sframe_quality_results(d$responses, d$instrument, burst_minutes = 0), class = "sframe_error")
  expect_identical(names(formals(sframe_quality_results))[length(formals(sframe_quality_results)) - 1:0],
                   c("burst_count", "burst_minutes"))
  expect_identical(formals(sframe_quality_results)$burst_count, 20L)
  expect_identical(formals(sframe_quality_results)$burst_minutes, 10)
})

test_that("the print method and the report say when the burst happened", {
  t <- c(qb_t0 + seq(0, 540, length.out = 42), qb_t0 + 86400 * (1:20))
  d <- qb_demo(length(t), qb_iso(t))
  qr <- sframe_quality_results(d$responses, d$instrument)
  s <- "42 responses arrived between 10:02 and 10:11 UTC on 3 March 2027"
  expect_match(paste(utils::capture.output(print(qr)), collapse = "\n"), s, fixed = TRUE)
  expect_identical(sframe_report_burst_sentence(qr), paste0(
    s, ". A class, a reminder or a popular post can explain this. ",
    "Check it against how the link was shared."))
  extras <- sframe_report_sample_extras(d$responses, d$instrument, include_quality = TRUE)
  expect_identical(extras$burst, sframe_report_burst_sentence(qr))
  expect_null(extras$quality_summary)
})

test_that("a burst across midnight names both days", {
  t <- as.POSIXct("2027-03-03 23:58:00", tz = "UTC") + seq(0, 480, length.out = 20)
  d <- qb_demo(20, qb_iso(t))
  s <- sframe_report_burst_sentence(sframe_quality_results(d$responses, d$instrument))
  expect_match(s, "between 23:58 UTC on 3 March 2027 and 00:06 UTC on 4 March 2027", fixed = TRUE)
})

test_that("the plan's quality check finds bursts with the defaults and the hash stays", {
  t <- qb_iso(qb_t0 + seq(0, 300, length.out = 25))
  d <- qb_demo(25, t)
  h <- sframe_hash_value(d$instrument)
  expect_equal(sframe_plan_quality(d$responses, d$instrument)$bursts$table$n, 25L)
  expect_identical(sframe_hash_value(d$instrument), h)
})

test_that("20,000 rows take under 2 seconds", {
  set.seed(13)
  big <- data.frame(sframe_received_at = qb_iso(qb_t0 + sort(runif(20000, 0, 30 * 86400))))
  big$sframe_received_at[5000:5100] <- qb_iso(qb_t0 + 10 * 86400 + seq(0, 60, length.out = 101))
  elapsed <- system.time(b <- sframe_response_bursts(big))[["elapsed"]]
  expect_lt(elapsed, 2)
  expect_true(any(b$table$n >= 101L))
})
