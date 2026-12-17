# tests/testthat/test-mcda-steps.R
# The calculation steps each MCDA runner returns as result$steps: their order,
# their shape, the long CSV they become, and their agreement with RMCDA
# within 1e-8 where RMCDA covers the method.

steps_result <- function(test, fit, x = NULL, w = NULL, types = NULL) {
  list(test = test, computed = fit, decision_matrix = x, weights = w,
       criteria_types = types, criteria = colnames(x) %||% names(fit$weights),
       alternatives = rownames(x), ranks = fit$ranks)
}

step_by_id <- function(steps, id) {
  hit <- Filter(function(s) identical(s$id, id), steps)
  if (length(hit)) hit[[1]] else NULL
}

step_column <- function(steps, id, column) {
  tbl <- step_by_id(steps, id)$table
  stats::setNames(as.numeric(tbl[[column]]), as.character(tbl[[1]]))
}

expected_step_ids <- list(
  topsis = c("matrix", "normalised", "weighted", "ideal", "separation", "closeness", "rank"),
  vikor = c("matrix", "best_worst", "srq", "conditions"),
  moora = c("matrix", "normalised", "weighted", "reference", "rank"),
  smart = c("matrix", "utility", "weighted_sum", "rank"),
  waspas = c("matrix", "normalised", "wsm", "wpm", "q", "rank"),
  promethee = c("matrix", "preference", "global", "flows", "rank"),
  electre = c("matrix", "concordance", "discordance", "outranking", "kernel"),
  ahp = c("pairwise", "normalised", "weights", "consistency"),
  anp = c("supermatrix", "weighted", "limit", "weights"),
  dematel = c("direct", "normalised", "total", "prominence", "threshold"))

test_that("every MCDA method in the mcdm_choice demo returns its steps in order", {
  d <- sframe_demo("mcdm_choice")
  res <- run_analysis_plan(d$responses, d$instrument, plots = FALSE)
  seen <- character(0)
  for (r in res) {
    if (!is.list(r) || is.null(expected_step_ids[[r$test %||% ""]])) next
    seen <- c(seen, r$test)
    ids <- vapply(r$steps, function(s) s$id, character(1))
    expect_identical(ids[seq_along(expected_step_ids[[r$test]])], expected_step_ids[[r$test]],
                     info = r$test)
    for (s in r$steps) {
      expect_named(s, c("id", "title", "table", "note"))
      expect_s3_class(s$table, "data.frame")
      # Numbers only, beside the row labels.
      expect_true(all(vapply(s$table[-1], is.numeric, logical(1)) |
                        names(s$table)[-1] %in% c("To", "Compared with")),
                  info = paste(r$test, s$id))
      expect_length(s$note, 1L)
      expect_false(grepl("[;\u2014\u2013]|\\.\\.\\.", s$note), info = paste(r$test, s$id))
    }
  }
  expect_setequal(unique(seen), names(expected_step_ids))
})

test_that("the hotel supplier demo's DEMATEL steps add the MMDE threshold and leave-one-out", {
  p <- system.file("extdata", "hotel_supplier_mcdm.sframe", package = "surveyframe")
  skip_if(!nzchar(p), "the hotel supplier fixture is not installed")
  inst <- read_sframe(p)
  resp <- utils::read.csv(system.file("extdata", "hotel_supplier_mcdm_responses.csv",
                                      package = "surveyframe"),
                          stringsAsFactors = FALSE, check.names = FALSE)
  res <- run_analysis_plan(resp, inst, plots = FALSE)
  dem <- Filter(function(r) identical(r$test, "dematel"), res)[[1]]
  thr <- step_by_id(dem$steps, "threshold")$table
  expect_true(all(c("Mean threshold", "MMDE threshold") %in% names(thr)))
  loo <- step_by_id(dem$steps, "leave_one_out")$table
  expect_identical(nrow(loo), as.integer(dem$n_respondents))
  expect_true(all(c("Kendall's \u03c4", "Roles changed") %in% names(loo)))
  expect_true(all(loo[["Kendall's \u03c4"]] <= 1 + 1e-12, na.rm = TRUE))
  # The steps replace the old supplements, so nothing shows twice.
  expect_null(sframe_result_supplement(dem))
})

test_that("the steps of a result become a long CSV of step, row, column and value", {
  x <- matrix(c(10, 20, 15, 5, 3, 8), nrow = 3,
              dimnames = list(c("A1", "A2", "A3"), c("c1", "c2")))
  fit <- sframe_topsis_compute(x, c(0.6, 0.4), c("benefit", "cost"))
  steps <- sframe_decision_steps(steps_result("topsis", fit, x, c(0.6, 0.4), c("benefit", "cost")))
  long <- sframe_decision_steps_long(steps)
  expect_named(long, c("step", "row", "column", "value"))
  expect_true(is.numeric(long$value))
  closeness <- long[long$step == "closeness", ]
  expect_equal(closeness$value, unname(fit$scores[closeness$row]), tolerance = 1e-12)
  expect_identical(nrow(sframe_decision_steps_long(NULL)), 0L)
})

test_that("an older saved result without its working gets no steps", {
  expect_null(sframe_decision_steps(list(test = "topsis")))
})

test_that("TOPSIS steps agree with RMCDA within 1e-8", {
  skip_if_not_installed("RMCDA")
  x <- matrix(c(10, 20, 15, 5, 3, 8, 7, 9, 4), nrow = 3,
              dimnames = list(c("A1", "A2", "A3"), c("c1", "c2", "c3")))
  w <- c(0.5, 0.3, 0.2)
  fit <- sframe_topsis_compute(x, w, rep("benefit", 3))
  steps <- sframe_decision_steps(steps_result("topsis", fit, x, w, rep("benefit", 3)))
  oracle <- RMCDA::apply.TOPSIS(x, w)
  expect_equal(unname(step_column(steps, "closeness", "Closeness coefficient")[rownames(x)]),
               unname(as.numeric(oracle)), tolerance = 1e-8)
})

test_that("VIKOR steps agree with RMCDA within 1e-8", {
  skip_if_not_installed("RMCDA")
  x <- matrix(c(10, 20, 15, 5, 3, 8), nrow = 3,
              dimnames = list(c("A1", "A2", "A3"), c("c1", "c2")))
  w <- c(0.6, 0.4)
  fit <- sframe_vikor_compute(x, w, c("benefit", "benefit"))
  steps <- sframe_decision_steps(steps_result("vikor", fit, x, w, c("benefit", "benefit")))
  oracle <- RMCDA::apply.VIKOR(x, w)
  expect_equal(unname(step_column(steps, "srq", "Q")), unname(oracle[[2]]), tolerance = 1e-8)
  expect_equal(unname(step_column(steps, "srq", "S")), unname(oracle[[3]]), tolerance = 1e-8)
  expect_equal(unname(step_column(steps, "srq", "R")), unname(oracle[[4]]), tolerance = 1e-8)
})

test_that("MOORA steps agree with RMCDA within 1e-8", {
  skip_if_not_installed("RMCDA")
  x <- matrix(c(60, 6.35, 6.8, 10, 2.5, 4.5, 3,
                0.4, 0.15, 0.1, 0.2, 0.1, 0.08, 0.1,
                2540, 1016, 1727.2, 1000, 560, 1016, 177,
                500, 3000, 1500, 2000, 500, 350, 1000,
                990, 1041, 1676, 965, 915, 508, 920), nrow = 7,
              dimnames = list(paste0("A", 1:7), paste0("c", 1:5)))
  w <- c(0.1574, 0.1825, 0.2385, 0.2172, 0.2043)
  types <- c("benefit", "cost", "benefit", "benefit", "benefit")
  fit <- sframe_moora_compute(x, w, types)
  steps <- sframe_decision_steps(steps_result("moora", fit, x, w, types))
  oracle <- RMCDA::apply.MOORA(x, w, which(types == "benefit"))
  expect_equal(unname(step_column(steps, "weighted", "Ratio score")),
               unname(as.numeric(oracle)), tolerance = 1e-8)
})

test_that("WASPAS steps agree with RMCDA within 1e-8", {
  skip_if_not_installed("RMCDA")
  x <- matrix(c(0.04, 0.11, 0.05, 0.02, 0.08, 0.05, 0.03, 0.1, 0.03,
                1.137, 0.854, 1.07, 0.524, 0.596, 0.722, 0.521, 0.418, 0.62,
                960, 1920, 3200, 1280, 2400, 1920, 1600, 1440, 2560), nrow = 9,
              dimnames = list(paste0("A", 1:9), paste0("c", 1:3)))
  w <- c(0.1047, 0.2583, 0.6369)
  types <- c("cost", "cost", "benefit")
  fit <- sframe_waspas_compute(x, w, types, lambda = 0.5)
  steps <- sframe_decision_steps(steps_result("waspas", fit, x, w, types))
  oracle <- suppressWarnings(RMCDA::apply.WASPAS(x, w, 3, 0.5))
  expect_equal(unname(step_column(steps, "q", "Q")), unname(as.numeric(oracle)),
               tolerance = 1e-8)
})

test_that("AHP steps agree with RMCDA within 1e-8 on a consistent matrix", {
  skip_if_not_installed("RMCDA")
  crit <- c("price", "quality", "speed")
  m <- matrix(c(1, 2, 4, 0.5, 1, 2, 0.25, 0.5, 1), nrow = 3, byrow = TRUE,
              dimnames = list(crit, crit))
  fit <- sframe_ahp_compute(m)
  steps <- sframe_decision_steps(list(test = "ahp", computed = fit))
  oracle <- RMCDA:::find.weight(m)
  expect_equal(unname(step_column(steps, "weights", "Weight")), unname(oracle[[2]]),
               tolerance = 1e-8)
})

test_that("DEMATEL steps agree with RMCDA within 1e-8 once rescaled", {
  skip_if_not_installed("RMCDA")
  old <- options(rgl.useNULL = TRUE)
  on.exit(options(old), add = TRUE)
  crit <- c("F1", "F2", "F3", "F4")
  a <- matrix(c(0, 4, 4, 4,
                1, 0, 2, 1,
                1, 1, 0, 2,
                2, 1, 1, 0), nrow = 4, byrow = TRUE, dimnames = list(crit, crit))
  fit <- sframe_dematel_compute(a)
  steps <- sframe_decision_steps(list(test = "dematel", computed = fit, criteria = crit))
  # RMCDA divides A by its largest row sum and surveyframe by its largest row
  # or column sum. Here the largest row sum, 12, is above every column sum,
  # so the 2 agree with no rescaling.
  ref <- RMCDA::apply.DEMATEL(a)
  expect_equal(unname(step_column(steps, "prominence", "D \u2212 R")),
               unname(as.numeric(ref[[1]])), tolerance = 1e-8)
})

test_that("a step column named as a result column prints as that column does", {
  d <- sframe_demo("mcdm_choice")
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  vk <- Find(function(r) identical(r$test, "vikor"), res)
  skip_if(is.null(vk), "the demo has no VIKOR block")
  srq <- Find(function(st) identical(st$id, "srq"), vk$steps)
  expect_setequal(attr(srq$table, "sframe_format")$bounded, c("S", "R", "Q"))
  spec <- sframe_table_spec(srq$table)
  expect_identical(spec$columns$kind[spec$columns$name == "R"], "bounded")
  dm <- Find(function(r) identical(r$test, "dematel"), res)
  skip_if(is.null(dm), "the demo has no DEMATEL block")
  dr <- Filter(function(st) "R" %in% names(st$table), dm$steps)
  expect_true(length(dr) >= 1)
  expect_true(all(vapply(dr, function(st) "R" %in% attr(st$table, "sframe_format")$unbounded, logical(1))))
})

test_that("the steps appendix prints VIKOR's R as its result table does", {
  d <- sframe_demo("mcdm_choice")
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  vk <- Find(function(r) identical(r$test, "vikor"), res)
  skip_if(is.null(vk), "the demo has no VIKOR block")
  srq <- Find(function(st) identical(st$id, "srq"), vk$steps)
  shown <- sframe_apa_cells(sframe_step_display(srq$table))
  expect_false(any(grepl("^-?0\\.", shown$R)))
  expect_true(all(grepl("^-?\\.[0-9]{3}$|^1\\.000$", shown$R)))
})
