# tests/testthat/test-number-check-encoding.R
#
# A draft typed in an R session whose locale is not UTF-8 reaches the number
# check as UTF-8 bytes with no encoding mark. A Greek letter in it ("Cronbach's
# alpha = .84" written with the letter) stopped the check with "input string
# 1 is invalid". The check now reads such text as UTF-8. The session is run in
# a C locale in a child R process, on the build under test. Demo data only.

nce_run <- function(code) {
  skip_if_not_installed("callr")
  callr::r(function(code, lib) {
    Sys.setlocale("LC_CTYPE", "C")
    library(surveyframe, lib.loc = lib)
    eval(parse(text = code))
  }, args = list(code = code, lib = sframe_build_libpath()),
  env = c(callr::rcmd_safe_env(), LANG = "C", LC_ALL = "C"))
}

test_that("a draft with a Greek letter as unmarked UTF-8 bytes is checked in a C locale", {
  skip_on_cran()
  skip_if_not_slow()
  got <- nce_run(paste(
    "d <- sframe_demo('likert_scale', preview = FALSE)",
    "res <- run_analysis_plan(d$responses, d$instrument)",
    "txt <- 'Cronbach\\'s \\xce\\xb1 = .84 for the scale.'",
    "Encoding(txt) <- 'unknown'",
    "out <- tryCatch(sframe_number_check(txt, res), error = function(e) conditionMessage(e))",
    "if (is.character(out)) out else c(checked = as.character(out$checked))",
    sep = "\n"))
  expect_false(any(grepl("invalid", got, fixed = TRUE)))
  expect_identical(unname(got[["checked"]]), "1")
})
