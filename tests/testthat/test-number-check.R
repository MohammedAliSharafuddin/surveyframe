# tests/testthat/test-number-check.R
#
# sframe_number_check() reads the statistics in a draft and flags each
# number no recorded value rounds to. Invented data: the two_group demo.

nc_fixture <- function() {
  d <- sframe_demo("two_group")
  res <- run_analysis_plan(d$responses, d$instrument)
  draft <- unlist(lapply(res, function(r) paste(r$apa, collapse = " ")))
  list(d = d, res = res, draft = draft)
}

test_that("the result sentences the plan wrote pass the check", {
  fx <- nc_fixture()
  x <- sframe_number_check(fx$draft, fx$res)
  expect_gt(x$checked, 10)
  expect_identical(x$flagged, 0L)
})

test_that("every number planted wrong in the draft is flagged, on its line", {
  fx <- nc_fixture()
  clean <- sframe_number_check(fx$draft, fx$res)$numbers
  for (j in seq_len(nrow(clean))) {
    tok <- clean$number[j]
    d <- as.integer(substring(tok, nchar(tok)))
    wrong <- paste0(substring(tok, 1, nchar(tok) - 1), (d + 3L) %% 10L)
    stat <- clean$statistic[j]
    at <- regexpr(paste0(gsub(".", "\\.", tok, fixed = TRUE), "(?![0-9])"), stat, perl = TRUE)
    if (clean$kind[j] == "value") {
      hits <- gregexpr(paste0(gsub(".", "\\.", tok, fixed = TRUE), "(?![0-9])"), stat, perl = TRUE)[[1]]
      at <- hits[length(hits)]
    }
    planted <- paste0(substring(stat, 1, at - 1), wrong, substring(stat, at + nchar(tok)))
    draft <- fx$draft
    draft[clean$line[j]] <- sub(stat, planted, draft[clean$line[j]], fixed = TRUE)
    x <- sframe_number_check(draft, fx$res)$numbers
    expect_true(any(x$line == clean$line[j] & x$number == wrong & !x$found), info = paste(stat, "->", planted))
  }
})

test_that("the check reads a results record, a bundle and a draft file", {
  fx <- nc_fixture()
  rec <- tempfile(fileext = ".json")
  writeLines(surveyframe:::sframe_results_record_json(fx$res, fx$d$instrument, "test"), rec)
  draft <- c(fx$draft, "The groups differed, t(58) = 9.99, 95% CI [0.42, 1.36].")
  expect_identical(sframe_number_check(draft, rec)$flagged, 1L)
  dir <- tempfile("bundle")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  sframe_bundle(dir, fx$d$instrument, fx$d$responses, results = fx$res)
  expect_identical(sframe_number_check(draft, dir)$flagged, 1L)
  md <- tempfile(fileext = ".md")
  writeLines(draft, md)
  x <- sframe_number_check(md, fx$res)
  expect_identical(x$numbers$number[!x$numbers$found], "9.99")
  expect_output(print(x), "9.99 is not in the results")
  html <- tempfile(fileext = ".html")
  writeLines(paste0("<p>", draft, "</p>"), html)
  expect_identical(sframe_number_check(html, fx$res)$flagged, 1L)
})

test_that("wording is not checked: bounds, the confidence level, years and quotations", {
  fx <- nc_fixture()
  x <- sframe_number_check(c("Following Smith (2019), p < .001 and a 95% CI were used.",
                             "Item \"rated 7 of 10\" was kept."), fx$res)
  expect_identical(x$checked, 0L)
})
