# tests/testthat/test-plan-status-label.R
#
# A plan card in the builder printed its status as stored, so a valid plan
# read "Valid_plan". The card now prints the status in words.

test_that("a plan status reads as words", {
  ctx <- builder_context()
  expect_identical(ctx$eval("planStatusLabel('valid_plan')"), "Valid plan")
  expect_identical(ctx$eval("planStatusLabel('draft')"), "Draft")
  expect_identical(ctx$eval("planStatusLabel('')"), "")
})

test_that("a plan card shows Valid plan, not Valid_plan", {
  ctx <- builder_context()
  ctx$eval("function clearInterval(){} function clearTimeout(){}
            function setTimeout(){ return 0; }")
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  ctx$eval("S.analysis_plan[0].status = 'valid_plan'; anTab = 'plan'; renderAnalyse();")
  html <- ctx$eval("document.getElementById('rqsBody').innerHTML")
  expect_match(html, ">Valid plan<", fixed = TRUE)
  expect_false(grepl("Valid_plan", html, fixed = TRUE))
})
