# tests/testthat/test-builder-steps-empty-study.R
#
# The 3 steps on an empty canvas, under V8 (helper-v8-builder.R). Studio
# opens a new study as an opened instrument with no questions. Once Save
# settings had sent the draft, "Save to Studio" showed as done before any
# question existed. Saving is the third step and waits on the second.

test_that("Save to Studio is not done on a study with no questions", {
  ctx <- builder_context()
  ctx$eval("STUDIO_HOST=true;STUDIO_TAB=false;var posted=[];STUDIO_WIN={closed:false,postMessage:function(m){posted.push(m);}};
    var location={origin:'x'};studioReady=true;")
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  builder_open(ctx, ins)
  # Studio's new study: opened, every question gone, the draft sent.
  ctx$eval("S.items=[];S.analysis_plan=[];S.scales=[];S.branching=[];S.checks=[];
            openSettings('meta');saveSettings();dirty=false;renderPrompt();")
  expect_identical(ctx$get("promptSteps().map(function(s){return s.t;})"),
                   c("Survey settings", "Add your first question", "Save to Studio"))
  expect_identical(ctx$get("promptSteps().map(function(s){return s.done;})"),
                   c(TRUE, FALSE, FALSE))
  # With a question saved, the step is done as before.
  ctx$eval("qAdd('likert');closeInsp();dirty=false;renderPrompt();")
  expect_identical(ctx$get("promptSteps()[2].done"), TRUE)
})

test_that("Save .sframe is not done on an opened file with no questions", {
  ctx <- builder_context()
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  builder_open(ctx, ins)
  ctx$eval("S.items=[];S.analysis_plan=[];S.scales=[];S.branching=[];S.checks=[];dirty=false;renderPrompt();")
  expect_identical(ctx$get("promptSteps()[2].done"), FALSE)
})
