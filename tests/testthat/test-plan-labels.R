# tests/testthat/test-plan-labels.R
#
# A plan whose reliability checks serve no objective printed its first real
# research question as "RQ 4: RQ1: ...", in the plan and in the OSF answers.
# Checks now carry "Check n", research questions count among the blocks that
# serve an objective, and a number typed in front of the question prints once.

labelled_instrument <- function() {
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  ins$study <- list(objectives = list(list(id = "O1", text = "To examine X."),
                                      list(id = "O2", text = "To compare Y.")))
  blk <- function(id, q, obj = NULL) {
    b <- list(id = id, research_question = q, method = "descriptives",
              variables = list(ins$items[[1]]$id))
    if (!is.null(obj)) b$objective <- obj
    b
  }
  ins$analysis_plan <- list(
    blk("c1", "Measurement check: internal consistency"),
    blk("c2", "Measurement check: internal consistency"),
    blk("r1", "RQ1: To what extent does X predict Y?", "O1"),
    blk("r2", "RQ2: Do the groups differ?", "O2"))
  ins
}

test_that("checks and research questions get their own numbers", {
  expect_identical(sframe_plan_labels(labelled_instrument()$analysis_plan),
                   c("Check 1", "Check 2", "RQ 1", "RQ 2"))
  expect_identical(sframe_plan_heading("RQ 1", "RQ1: To what extent?"), "RQ 1: To what extent?")
  expect_identical(sframe_plan_heading("Check 2", "Measurement check: internal consistency"),
                   "Check 2: internal consistency")
})

test_that("a research question left unlinked stays an RQ", {
  plan <- labelled_instrument()$analysis_plan
  plan[[5]] <- list(id = "r3", research_question = "Who uses AI tools most?", method = "descriptives")
  expect_identical(sframe_plan_labels(plan), c("Check 1", "Check 2", "RQ 1", "RQ 2", "RQ 3"))
  plan[[6]] <- list(id = "c3", research_question = "Alpha", method = "reliability_alpha")
  expect_identical(sframe_plan_labels(plan)[6], "Check 3")
})

test_that("a plan with no objective links keeps numbering by place", {
  plan <- labelled_instrument()$analysis_plan
  plan <- lapply(plan, function(b) { b$objective <- NULL; b })
  expect_identical(sframe_plan_labels(plan), paste0("RQ ", 1:4))
  expect_identical(sframe_plan_heading("RQ 1", "Measurement check: alpha"),
                   "RQ 1: Measurement check: alpha")
})

test_that("the OSF answers and the plan print no doubled or shifted numbers", {
  ins <- labelled_instrument()
  ans <- sframe_registration_answers(ins, "osf")
  txt <- paste(ans$answer, collapse = "\n")
  expect_false(grepl("RQ 3|RQ 4|RQ1:", txt))
  expect_match(txt, "RQ 1: To what extent does X predict Y?", fixed = TRUE)
  hyp <- ans$answer[grepl("ypothes", ans$question)][1]
  expect_false(grepl("Check", hyp))
  blocks <- sframe_plan_blocks(ins)
  heads <- unlist(lapply(Filter(function(b) identical(b$type, "h3"), blocks), `[[`, "text"))
  expect_true(all(c("Check 1: internal consistency", "RQ 2: Do the groups differ?") %in% heads))
})
