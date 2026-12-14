# tests/testthat/test-syntax-decision-comment.R
#
# Each block of R code that surveyframe writes for a result opens with 1
# comment line naming the decision it carries out: the research question's
# id, the method, and the reason surveyframe gives where it holds one. The
# comment changes no number.

decision_results <- function(demo) {
  d <- sframe_demo(demo, preview = FALSE)
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  scored <- score_scales(d$responses, d$instrument, keep_items = TRUE, keep_meta = TRUE)
  list(results = res, scored = scored)
}

decision_run <- function(code, scored) {
  env <- new.env(parent = globalenv())
  assign("scored", scored, envir = env)
  out <- NULL
  text <- paste(code[!grepl("^\\s*#", code)], collapse = "\n")
  for (e in parse(text = text)) out <- eval(e, envir = env)
  out
}

test_that("each code block opens with 1 decision comment", {
  for (demo in c("two_group", "paired")) {
    x <- decision_results(demo)
    for (id in names(x$results)) {
      r <- x$results[[id]]
      head <- paste0("# ", id, ": ")
      code <- sframe_syntax_result(r)
      expect_true(startsWith(code[1], head), info = paste(demo, id))
      expect_lt(nchar(code[1]), 80)
      expect_false(grepl("[^\\x01-\\x7F]", code[1], perl = TRUE), info = paste(demo, id))
      expect_identical(sum(startsWith(code, head)), 1L, info = paste(demo, id))
      shown <- sframe_report_result_code(r)
      expect_identical(shown[1], code[1], info = paste(demo, id))
      expect_identical(sum(startsWith(shown, head)), 1L, info = paste(demo, id))
    }
  }
})

test_that("the comment names the method and the reason where there is one", {
  x <- decision_results("two_group")
  expect_identical(sframe_syntax_result(x$results$RQ2)[1], "# RQ2: Mann-Whitney U test")
  expect_identical(sframe_syntax_result(x$results$RQ1)[1],
                   "# RQ1: Independent t test, because normality and n >= 30 are met")
})

test_that("the code with its comment gives the same numbers", {
  for (demo in c("two_group", "paired")) {
    x <- decision_results(demo)
    for (id in names(x$results)) {
      r <- x$results[[id]]
      got <- decision_run(sframe_syntax_result(r), x$scored)
      if (inherits(got, "htest") && !is.null(r$p)) {
        expect_equal(got$p.value, r$p, tolerance = 1e-6, info = paste(demo, id))
      }
    }
  }
})
