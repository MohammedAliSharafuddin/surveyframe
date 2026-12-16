# tests/testthat/test-results-text-faults.R
#
# Small faults in result text: normality called "met" beside Shapiro-Wilk
# p values under .05, a switch reason joined by a semicolon, raw ids in
# Studio's flag lines, a scale label shown twice in a result table, the
# item-rest r keeping its leading zero, and a group label opening with a
# capital in the middle of a sentence.

test_that("normality under p .05 is not called met, and the planned test stands", {
  d <- sframe_demo("two_group", preview = FALSE)
  r <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))$RQ1
  s <- r$assumptions$sentence
  expect_false(grepl("normality and n ≥ 30 are met", s, fixed = TRUE))
  expect_match(s, "n ≥ 30 is met.", fixed = TRUE)
  expect_match(s, "Normality is not met in In person", fixed = TRUE)
  expect_match(s, "p = .040", fixed = TRUE)
  expect_match(s, "p = .023", fixed = TRUE)
  expect_match(s, "the planned test stands", fixed = TRUE)
  expect_false(r$assumptions$violated)
  expect_identical(sframe_syntax_result(r)[1], "# RQ1: Independent t test, because n >= 30 is met")
})

test_that("a switch reason joins its parts with and, never a semicolon", {
  d <- sframe_demo("small_sample", preview = FALSE)
  ins <- d$instrument
  plan <- ins$analysis_plan
  k <- which(vapply(plan, function(b) identical(sframe_analysis_method(b), "mann_whitney"), logical(1)))[1]
  skip_if(is.na(k), "small_sample has no Mann-Whitney block")
  plan[[k]]$method <- "t_test_ind"
  plan[[k]]$test <- NULL
  plan[[k]]$options <- c(plan[[k]]$options %||% list(), list(if_assumptions_fail = "mann_whitney"))
  ins$analysis_plan <- plan
  r <- suppressWarnings(run_analysis_plan(d$responses, ins))[[k]]
  expect_identical(r$test, "mann_whitney")
  expect_false(grepl(";", r$assumption_switch$reason, fixed = TRUE))
  expect_match(r$assumption_switch$reason, " and ", fixed = TRUE)
})

test_that("a significant two-group result names each group as a group", {
  d <- sframe_demo("two_group", preview = FALSE)
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  expect_match(res$RQ1$apa, "higher in the In person group (M = 6.80, SD = 2.14) than the Online group (M = 4.90",
               fixed = TRUE)
  expect_match(res$RQ2$apa, "higher in the In person group (Mdn = 6.50) than the Online group", fixed = TRUE)
  expect_false(grepl("higher in In person", res$RQ1$prompt, fixed = TRUE))
})

test_that("the item-rest r drops its leading zero", {
  d <- sframe_demo("likert_scale", preview = FALSE)
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  tab <- sframe_apa_cells(res$RQ4$table)
  expect_false(any(grepl("^-?0\\.", tab$item_rest_r)))
  expect_true(all(grepl("^-?\\.[0-9]{2}$", tab$item_rest_r)))
})

test_that("Studio names flagged items and scales by their labels, and shows a scale label once", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("psych")
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  d <- sframe_demo("likert_scale", preview = FALSE)
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  html <- as.character(env$studio_result_table_tag(res$RQ2$table))
  expect_identical(lengths(regmatches(html, gregexpr("Perceived organisation", html, fixed = TRUE))), 1L)
  expect_false(grepl("<th> </th>", html, fixed = TRUE))
  flags <- sframe_studio_result_flags(res$RQ2)
  reason <- sframe_studio_flag_reason(d$instrument, flags)
  expect_false(grepl("org_4", reason, fixed = TRUE))
  expect_match(reason, "^“I struggled to work out where to go.”: alpha if deleted")
  p <- sframe_studio_drop_proposal(d$instrument, flags)
  expect_false(grepl("org_4|from organisation", p$start_label))
  expect_match(p$start_label, "from Perceived organisation, flagged in RQ2.", fixed = TRUE)
})
