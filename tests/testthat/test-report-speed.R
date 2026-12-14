# tests/testthat/test-report-speed.R
#
# The rank routine and the rank bootstrap give the same numbers as the
# routines they replaced, under the same seed, and the bootstrap runs at
# least 5 times faster. The earlier routines are kept here as the reference.

ref_rank_z <- function(g1, g2) {
  n1 <- length(g1); n2 <- length(g2); n <- n1 + n2
  if (n1 < 1 || n2 < 1) return(NA_real_)
  r_all <- rank(c(g1, g2))
  U <- sum(r_all[seq_len(n1)]) - n1 * (n1 + 1) / 2
  mu <- n1 * n2 / 2
  ties <- table(r_all)
  sig2 <- n1 * n2 / 12 * ((n + 1) - sum(ties^3 - ties) / (n * (n - 1)))
  if (!is.finite(sig2) || sig2 <= 0) return(NA_real_)
  (U - mu) / sqrt(sig2)
}

ref_rank_r_ci <- function(g1, g2, R = 5000, conf.level = 0.95) {
  rr <- function(a, b) ref_rank_z(a, b) / sqrt(length(a) + length(b))
  obs <- rr(g1, g2)
  if (length(g1) < 3 || length(g2) < 3 || is.na(obs)) {
    return(c(estimate = unname(obs), lower = NA_real_, upper = NA_real_))
  }
  boots <- replicate(R, rr(sample(g1, replace = TRUE), sample(g2, replace = TRUE)))
  sframe_percentile_ci(boots, obs, conf.level)
}

test_that("sframe_rank_z() gives the earlier output on random vectors", {
  set.seed(20261219)
  cases <- list(
    list(stats::rnorm(20), stats::rnorm(25)),
    list(sample(1:5, 30, TRUE), sample(1:5, 18, TRUE)),
    list(c(1, NA, 3, 3), c(2, NA, 3)),
    list(c(NA_real_, NA_real_), c(1, 2)),
    list(1, 2),
    list(c(4, 4), c(4, 4)),
    list(c(2, 1), 3),
    list(1, numeric(0)),
    list(sample(c(1, 2, 2.5, 7), 40, TRUE), c(-0, 0, 1, 2, 2))
  )
  for (k in 1:30) {
    cases[[length(cases) + 1]] <- list(
      sample(1:7, sample(1:40, 1), TRUE),
      round(stats::rnorm(sample(1:40, 1), 4), sample(0:2, 1)))
  }
  for (cs in cases) {
    expect_identical(sframe_rank_z(cs[[1]], cs[[2]]), ref_rank_z(cs[[1]], cs[[2]]))
  }
  x <- c(3, 1, NA, 3, 2, 2, 2)
  expect_identical(sframe_tied_ranks(x)$rank, rank(x))
})

test_that("sframe_rank_r_ci() draws and reports as before under the same seed", {
  set.seed(1)
  cases <- list(
    list(sample(1:5, 30, TRUE), sample(1:5, 22, TRUE)),
    list(stats::rnorm(12), stats::rnorm(40)),
    list(c(1, 1, 1, 2), c(1, 1, 1, 1, 2)),
    list(c(3, 3, 3), c(3, 3, 3)),
    list(c(1, 2), c(1, 2, 3)),
    list(sample(c(1.5, 2, 4), 9, TRUE), sample(1:3, 4, TRUE))
  )
  for (cs in cases) {
    set.seed(20261219)
    new <- sframe_rank_r_ci(cs[[1]], cs[[2]], R = 500)
    set.seed(20261219)
    old <- ref_rank_r_ci(cs[[1]], cs[[2]], R = 500)
    expect_identical(new, old)
  }
  set.seed(2)
  g1 <- sample(1:5, 25, TRUE); g2 <- sample(1:5, 25, TRUE)
  set.seed(3); boots <- sframe_rank_r_boot(g1, g2, 300)
  set.seed(3)
  loop <- replicate(300, ref_rank_z(sample(g1, replace = TRUE),
                                    sample(g2, replace = TRUE)) / sqrt(50))
  expect_identical(boots, loop)
})

test_that("Rank results in the demo plans are as before", {
  skip_on_cran()
  for (name in c("two_group", "paired", "small_sample")) {
    demo <- suppressWarnings(sframe_demo(name, preview = FALSE))
    now <- suppressWarnings(run_analysis_plan(demo$responses, demo$instrument))
    local_mocked_bindings(sframe_rank_z = ref_rank_z, sframe_rank_r_ci = ref_rank_r_ci)
    before <- suppressWarnings(run_analysis_plan(demo$responses, demo$instrument))
    expect_identical(sframe_speed_differences(sframe_speed_numbers(before),
                                              sframe_speed_numbers(now)),
                     character(0), label = name)
  }
})

test_that("Every demo reports the numbers recorded before the speed work", {
  skip_on_cran()
  baseline <- readRDS(test_path("fixtures", "report-speed-baseline.rds"))
  recorded <- package_version(attr(baseline, "r_version"))
  # wilcox.test() gives other p values from one R minor version to the next,
  # so the recorded numbers are compared in the R they came from.
  skip_if(!identical(unclass(getRversion())[[1]][1:2], unclass(recorded)[[1]][1:2]) ||
            !identical(R.version$platform, attr(baseline, "platform")),
          paste("the recorded numbers come from R", recorded, "on",
                attr(baseline, "platform")))
  bad <- character(0)
  for (name in names(baseline)) {
    set.seed(20261219)
    demo <- suppressMessages(suppressWarnings(sframe_demo(name, preview = FALSE)))
    res <- suppressMessages(suppressWarnings(
      run_analysis_plan(demo$responses, demo$instrument)))
    bad <- c(bad, paste0(name, " ", sframe_speed_differences(
      baseline[[name]], sframe_speed_numbers(res))))
  }
  bad <- bad[!grepl("^[a-z_]+ $", bad)]
  expect_identical(bad, character(0))
})

test_that("The rank bootstrap runs at least 5 times faster than before", {
  skip_on_cran()
  skip_if_not_slow()
  set.seed(4)
  g1 <- sample(1:7, 60, TRUE); g2 <- sample(1:7, 55, TRUE)
  time_it <- function(f) stats::median(vapply(1:5, function(i)
    system.time(f(g1, g2, R = 2000))[["elapsed"]], numeric(1)))
  old <- time_it(ref_rank_r_ci)
  new <- time_it(sframe_rank_r_ci)
  expect_gte(old / max(new, 1e-3), 5)
})

test_that("The Cohen's d bootstrap reports as before under the same seed", {
  ref_d_boot <- function(x, y, R) replicate(R, sframe_cohens_d(
    sample(x, replace = TRUE), sample(y, replace = TRUE)))
  set.seed(5)
  cases <- list(
    list(stats::rnorm(30, 3), stats::rnorm(41, 3.4)),
    list(sample(1:5, 12, TRUE), sample(1:5, 9, TRUE)),
    list(c(2, 2, 2, 3), c(2, 2, 2)),
    list(c(4, 4, 4), c(4, 4, 4)))
  for (cs in cases) {
    set.seed(20261219); new <- sframe_cohens_d_boot(cs[[1]], cs[[2]], 400)
    set.seed(20261219); old <- ref_d_boot(cs[[1]], cs[[2]], 400)
    expect_identical(is.na(new), is.na(old))
    expect_equal(new, old, tolerance = 1e-10)
  }
})
