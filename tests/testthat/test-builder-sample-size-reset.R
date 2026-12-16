# tests/testthat/test-builder-sample-size-reset.R
#
# The Plan dialog's sample size calculator kept the effect size typed for the
# last plan opened. A d of 0.5 from a t test plan was then read as f squared
# in a regression plan. Each plan and each method now starts with an empty
# effect, and a result goes once a value it was calculated from changes.

size_instrument <- function() {
  ins <- sframe_demo("two_group", preview = FALSE)$instrument
  ins$meta$title <- "Sample size reset"
  ins$analysis_plan[[2]]$method <- "regression_linear"
  ins$analysis_plan[[2]]$test <- "regression_linear"
  ins$analysis_plan[[2]]$family <- "regression"
  ins$analysis_plan[[2]]$roles <- list(outcome = "sessions_attended",
                                       predictors = list("format"))
  ins
}

size_context <- function() {
  ctx <- builder_context()
  ctx$eval("function clearInterval(){} function clearTimeout(){}
            function setTimeout(){ return 0; }")
  builder_open(ctx, size_instrument(), new_instrument = TRUE)
  ctx
}

val <- function(ctx, id) {
  ctx$eval(sprintf("String(document.getElementById('%s').value)", id))
}

out_hidden <- function(ctx) {
  identical(ctx$eval("String(!!document.getElementById('rq-size-out').hidden)"), "true")
}

test_that("an effect typed for one plan is gone when another plan opens", {
  ctx <- size_context()
  ctx$eval("openRQModal('RQ1');
    document.getElementById('rq-size-effect').value = '0.5';")
  expect_identical(val(ctx, "rq-size-effect"), "0.5")
  ctx$eval("openRQModal('RQ2')")
  expect_identical(val(ctx, "rq-test"), "regression_linear")
  expect_identical(val(ctx, "rq-size-effect"), "")
  expect_true(out_hidden(ctx))
})

test_that("changing the method clears the effect and hides the old result", {
  ctx <- size_context()
  ctx$eval("openRQModal('RQ1');
    document.getElementById('rq-size-effect').value = '0.5';
    var o = document.getElementById('rq-size-out'); o.hidden = false;
    rqSizeShow({ message: 'You need 128 respondents.', n: 128 });")
  expect_false(out_hidden(ctx))
  ctx$eval("document.getElementById('rq-test').value = 'regression_linear';
    onTestChg(false);")
  expect_identical(val(ctx, "rq-size-effect"), "")
  expect_true(out_hidden(ctx))
})

test_that("typing a new effect hides the result for the old one", {
  ctx <- size_context()
  ctx$eval("openRQModal('RQ1');
    var o = document.getElementById('rq-size-out'); o.hidden = false;
    rqSizeShow({ message: 'You need 128 respondents.', n: 128 });
    document.getElementById('rq-size-effect').value = '0.3';
    rqSizeStale();")
  expect_true(out_hidden(ctx))
  # A result that arrives after the change answers the old question.
  ctx$eval("rqSizeShow({ message: 'You need 128 respondents.', n: 128 });")
  expect_true(out_hidden(ctx))

  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, 'id="rq-size-effect"[^>]*oninput="rqSizeStale\\(\\)"')
  expect_match(src, 'id="rq-size-power"[^>]*onchange="rqSizeStale\\(\\)"')
})

test_that("the effect field is labelled as the effect, not the answer", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  lab <- regmatches(src, regexpr('<label[^>]*for="rq-size-effect"[^>]*>[^<]*</label>',
                                 src))
  expect_length(lab, 1)
  expect_match(lab, "Expected effect size")
  expect_no_match(lab, "How many respondents")
  expect_match(src, "How many respondents?", fixed = TRUE)
})
