# tests/testthat/test-builder-study-rq-label.R
#
# Survey settings, Study lists each research question under its objective.
# A question typed as "RQ1: ..." read "RQ 1: RQ1: ...".

test_that("the Study tab numbers a research question once, as the plan does", {
  skip_if_not_installed("V8")
  ctx <- builder_context()
  cases <- list(
    c("RQ1: To what extent?", "RQ 1"), c("Research question 2. Is there?", "RQ 2"),
    c("Measurement check: alpha", "Check 1"), c("Measurement check: alpha", "RQ 1"),
    c("To what extent?", "RQ 1"), c("RQ methods in use", "RQ 1"))
  for (x in cases) {
    got <- ctx$eval(sprintf("planQuestion(%s, %s)", jsonlite::toJSON(x[1], auto_unbox = TRUE),
                            jsonlite::toJSON(x[2], auto_unbox = TRUE)))
    expect_identical(got, surveyframe:::sframe_plan_question(x[1], x[2]))
  }
  line <- ctx$eval("S.analysis_plan=[{id:'a',research_question:'RQ1: To what extent?'}];studyRqLine(S.analysis_plan[0],0)")
  expect_match(line, "<span>RQ 1: To what extent?</span>", fixed = TRUE)
})
