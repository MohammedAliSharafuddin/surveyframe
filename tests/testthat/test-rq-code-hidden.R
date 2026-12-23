# tests/testthat/test-rq-code-hidden.R
#
# The builder gives each research question a made-up code such as 00iknzg.
# Studio's result heading read "RQ 1: 00iknzg", and a failed block's error
# opened with the code. Both now name the question by its place, "RQ 1".

test_that("a builder code stays out of the Studio result heading", {
  app <- system.file("shiny", "app.R", package = "surveyframe")
  skip_if(!nzchar(app) || !file.exists(app), "studio app not available")
  txt <- readLines(app, warn = FALSE)
  from <- grep("^studio_rq_heading <- function", txt)[1]
  to <- from + grep("^}$", txt[from:length(txt)])[1] - 1
  env <- new.env()
  eval(parse(text = paste(txt[from:to], collapse = "\n")), envir = env)
  expect_identical(env$studio_rq_heading(1, "00iknzg"), "RQ 1")
  expect_identical(env$studio_rq_heading(3, "k3x9q2a"), "RQ 3")
  expect_identical(env$studio_rq_heading(2, "H2a"), "RQ 2: H2a")
  expect_identical(env$studio_rq_heading(2, "loyalty"), "RQ 2: loyalty")
})

test_that("a failed block in a plan run is named by its place, without the code", {
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  dat <- sframe_demo("first_survey", preview = FALSE)$responses
  pl <- sframe_plan(ins)
  bad <- list(id = "00iknzg", research_question = "Does a missing item differ?",
              method = "t_test", test = "t_test",
              roles = list(outcome = "no_such_item", group = "no_such_group"),
              variables = c("no_such_item", "no_such_group"))
  sframe_plan(ins) <- c(pl, list(bad))
  res <- suppressWarnings(run_analysis_plan(dat, ins))
  k <- length(pl) + 1
  err <- res[[k]]$error
  expect_true(is.character(err) && nzchar(err))
  expect_false(grepl("00iknzg", err, fixed = TRUE))
  expect_match(err, paste0("^RQ ", k, " \\("))
})
