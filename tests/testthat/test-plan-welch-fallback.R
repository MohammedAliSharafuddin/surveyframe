# tests/testthat/test-plan-welch-fallback.R
#
# The plan, the plan cards and the registration answers named an
# "Independent samples t-test" though Welch's t test runs by default, listed
# equal variances as an assumption, and left out the declared Mann-Whitney
# fallback and the rule that switches to it.

welch_instrument <- function(var_equal = NULL) {
  ins <- sframe_demo("two_group", preview = FALSE)$instrument
  ins$meta$title <- "Welch and its fallback"
  ins$analysis_plan[[1]]$options$if_assumptions_fail <- "mann_whitney"
  if (!is.null(var_equal)) ins$analysis_plan[[1]]$options$var_equal <- var_equal
  ins
}

fallback_text <- "If an assumption check fails, the Mann-Whitney U test is reported in place of Welch's t test"
rule_text <- "A check fails when a group's scores are clearly not normal"

test_that("the plan names Welch's t test and prints the fallback with its rule", {
  ins <- welch_instrument()
  md <- paste(sframe_plan_md(sframe_plan_blocks(ins)), collapse = "\n")
  expect_match(md, "**Method:** Welch's t test (independent samples)", fixed = TRUE)
  expect_no_match(md, "Independent samples t-test", fixed = TRUE)
  expect_match(md, paste0("**If assumptions fail:** ", fallback_text), fixed = TRUE)
  expect_match(md, rule_text, fixed = TRUE)
  expect_match(md, "fewer than 30 respondents", fixed = TRUE)
})

test_that("a plan that sets var_equal names Student's t test", {
  md <- paste(sframe_plan_md(sframe_plan_blocks(welch_instrument(TRUE))), collapse = "\n")
  expect_match(md, "**Method:** Student's t test (independent samples, equal variances)", fixed = TRUE)
})

test_that("a block with no declared alternative prints no fallback", {
  ins <- sframe_demo("two_group", preview = FALSE)$instrument
  md <- paste(sframe_plan_md(sframe_plan_blocks(ins)), collapse = "\n")
  expect_no_match(md, "If assumptions fail", fixed = TRUE)
})

test_that("the registration answers name Welch's t test and the fallback rule", {
  ans <- sframe_registration_answers(welch_instrument(), "osf")
  models <- paste(ans$answer, collapse = "\n")
  expect_match(models, "RQ 1: Welch's t test (independent samples)", fixed = TRUE)
  expect_match(models, fallback_text, fixed = TRUE)
  expect_match(models, rule_text, fixed = TRUE)
  doc <- sframe_registration_doc(welch_instrument(), ans, attr(ans, "registry"))
  md <- paste(sframe_registration_md(doc), collapse = "\n")
  expect_match(md, "Welch's t test (independent samples)", fixed = TRUE)
  expect_match(md, fallback_text, fixed = TRUE)
})

test_that("the builder's plan card names Welch's t test, its fallback and no equal variances", {
  ctx <- builder_context()
  ctx$eval("function clearInterval(){} function clearTimeout(){}
            function setTimeout(){ return 0; }")
  builder_open(ctx, welch_instrument(), new_instrument = TRUE)
  expect_identical(ctx$eval("planMethodLabel(S.analysis_plan[0])"), "Welch's t test")
  expect_match(ctx$eval("planFallbackLine(S.analysis_plan[0])"),
               "If an assumption check fails: Mann-Whitney U", fixed = TRUE)
  expect_identical(ctx$eval("planFallbackLine(S.analysis_plan[1])"), "")
  expect_identical(ctx$eval("planAssumptions('t_test_ind', {}).join(',')"), "Normality")
  expect_identical(ctx$eval("planAssumptions('t_test_ind', {var_equal:true}).join(',')"),
                   "Normality,Equal variance")
  expect_identical(ctx$eval("planMethodLabel({method:'t_test_ind', options:{var_equal:true}})"),
                   "Student's t test (equal variances)")
})

test_that("Before you register makes no claim to cover everything", {
  app <- sframe_installed_text("inst", "shiny", "app.R")
  expect_no_match(app, "states everything a preregistration asks for", fixed = TRUE)
  skip_if_not_installed("shiny")
  ins <- welch_instrument()
  ins$study <- list(preregistration = as.list(stats::setNames(
    rep("Declared.", length(sframe_preregistration_fields)), sframe_preregistration_fields)))
  ins$analysis_plan[[1]]$options$alpha <- 0.05
  ins$analysis_plan[[2]]$options$alpha <- 0.05
  ins$analysis_plan <- c(ins$analysis_plan, list(list(
    id = "RQ3", family = "data_quality", method = "quality", test = "quality",
    research_question = "Who is screened out?", options = list())))
  expect_identical(sframe_plan_todo(ins), character(0))
  studio_save_server({
    html <- paste(output$plan_todo_ui$html, collapse = "")
    expect_match(html, "A registry may ask for more", fixed = TRUE)
  }, instrument = ins, screen = "report")
})
