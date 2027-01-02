# tests/testthat/test-report-reuse.R
# The faster resampling gives the values of the plain routines it stands for.

test_that("the mediation interval matches lm() on every resample", {
  set.seed(11)
  n <- 40
  df <- data.frame(x = sample(1:5, n, TRUE))
  df$m <- df$x + stats::rnorm(n)
  df$y <- df$m + stats::rnorm(n)
  plain <- function(nboot) {
    vapply(seq_len(nboot), function(i) {
      b <- df[sample.int(n, n, replace = TRUE), ]
      stats::coef(stats::lm(m ~ x, b))[["x"]] * stats::coef(stats::lm(y ~ x + m, b))[["m"]]
    }, numeric(1))
  }
  set.seed(5)
  want <- sframe_percentile_ci(plain(200L), 1, 0.95)
  set.seed(5)
  got <- sframe_boot_indirect(df, "x", "m", "y", nboot = 200L, observed = 1)
  expect_equal(got[["lower"]], want[["lower"]], tolerance = 1e-12)
  expect_equal(got[["upper"]], want[["upper"]], tolerance = 1e-12)
})

test_that("a resample with a constant column counts as not usable", {
  df <- data.frame(x = c(1, rep(2, 9)), m = stats::rnorm(10), y = stats::rnorm(10))
  set.seed(5)
  got <- sframe_boot_indirect(df, "x", "m", "y", nboot = 200L, observed = 0)
  expect_lt(attr(got, "valid_resamples"), attr(got, "resamples"))
})

test_that("the group count by codes matches the plain Kruskal-Wallis effect size", {
  set.seed(3)
  g <- factor(sample(letters[1:4], 50, TRUE, prob = c(0.6, 0.3, 0.08, 0.02)), levels = letters[1:5])
  y <- sample(1:5, 50, TRUE)
  for (i in 1:50) {
    idx <- sample.int(50, replace = TRUE)
    expect_equal(sframe_kw_eta_sq_codes(y[idx], as.integer(g)[idx], nlevels(g)),
                 sframe_kw_eta_sq(y[idx], g[idx]), tolerance = 1e-12)
  }
})

test_that("a report reuses the results it is lent and no others", {
  skip_if_not_installed("ggplot2")
  d <- sframe_demo("two_group")
  res <- run_analysis_plan(d$responses, d$instrument, plots = TRUE)
  ready <- list(results = res, data = d$responses, instrument = d$instrument,
                palette = "web", exclusions = TRUE)
  screened <- sframe_screen_data(d$responses, d$instrument)
  lent <- function(ready, ...) sframe_with_plan_results(ready, sframe_plan_results_ready(...))
  expect_identical(lent(ready, screened, d$instrument, "web"), res)
  expect_null(lent(ready, screened, d$instrument, "print"))
  other <- ready
  other$data <- ready$data[-1, ]
  expect_null(lent(other, screened, d$instrument, "web"))
  other <- ready
  other$exclusions <- FALSE
  expect_null(lent(other, screened, d$instrument, "web"))
  changed <- d$instrument
  changed$analysis_plan[[1]]$research_question <- "Another question?"
  expect_null(lent(ready, screened, changed, "web"))
  expect_null(sframe_plan_results_ready(screened, d$instrument, "web"))
})

test_that("a report from lent results reads the same as one that ran the plan", {
  skip_if_not_installed("ggplot2")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old))
  d <- sframe_demo("two_group")
  res <- run_analysis_plan(d$responses, d$instrument, plots = TRUE)
  make <- function() {
    f <- tempfile(fileext = ".html")
    on.exit(unlink(f))
    suppressMessages(render_report(d$instrument, d$responses, output_file = f, open = FALSE))
    x <- readLines(f, warn = FALSE, encoding = "UTF-8")
    gsub("[0-9]{1,2}:[0-9]{2}(:[0-9]{2})?", "", x)
  }
  ran <- make()
  used <- sframe_with_plan_results(
    list(results = res, data = d$responses, instrument = d$instrument,
         palette = "web", exclusions = TRUE), make())
  expect_identical(used, ran)
})
