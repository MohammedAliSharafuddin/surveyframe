# tests/testthat/test-builder-phone-try.R
#
# On a phone, Try it could only be reached by opening a question, and then
# sat below that question's editor in a short box with its own scroll bar.
# The question list had no way to try the survey. The list now has its own
# Try it on a phone, which gives the whole pane to the survey, and Back
# returns to the list.

test_that("the question list offers Try it once the survey has questions", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, '<button type="button" class="btn sf-secondary sb-try" id="sbTryBtn" hidden onclick="phoneTry()">Try it</button>',
               fixed = TRUE)
  ctx <- builder_context()
  ctx$call("renderItemList")
  expect_true(ctx$get("document.getElementById('sbTryBtn').hidden"))
  # With no question there is nothing to try.
  ctx$call("phoneTry")
  expect_identical(ctx$get("centreM"), "edit")
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  ctx$call("renderItemList")
  expect_false(ctx$get("document.getElementById('sbTryBtn').hidden"))
})

test_that("Try it from the list gives the pane to the survey, and Back returns to the list", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  ctx$call("phoneTry")
  expect_identical(ctx$get("centreM"), "try")
  expect_true(ctx$get("document.body.classList.contains('trying')"))
  # The phone shows the pane in place of the list.
  expect_true(ctx$get("document.body.classList.contains('editing')"))
  ctx$call("tryBack")
  expect_identical(ctx$get("centreM"), "edit")
  expect_false(ctx$get("document.body.classList.contains('trying')"))
  expect_false(ctx$get("document.body.classList.contains('editing')"))
})

test_that("Try it from an open question hides its editor, and Edit brings the editor back", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  id <- ctx$get("S.items[0].id")
  ctx$call("selItem", id)
  ctx$call("centreMode", "try")
  expect_true(ctx$get("document.body.classList.contains('trying')"))
  ctx$call("centreMode", "edit")
  expect_false(ctx$get("document.body.classList.contains('trying')"))
  expect_true(ctx$get("document.body.classList.contains('editing')"))
  expect_identical(ctx$get("selId"), id)
  # Back from Try it goes to the list, and the question closes.
  ctx$call("centreMode", "try")
  ctx$call("tryBack")
  expect_false(ctx$get("document.body.classList.contains('editing')"))
  expect_null(ctx$get("selId"))
})

test_that("on a phone Try it takes the full height of the pane", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, ".btn.sf-secondary.sb-try,.btn.sf-secondary.cv-try-back{display:none}", fixed = TRUE)
  expect_match(src, '<button type="button" class="btn sf-secondary cv-try-back" onclick="tryBack()">&#8592; Questions</button>',
               fixed = TRUE)
  narrow <- studio_css_media_block(src, "@media (max-width:760px){")
  for (scope in c("html:not([data-size])", 'html[data-size="phone"]')) {
    rules <- if (startsWith(scope, "html:not")) narrow else src
    for (rule in c(" .btn.sf-secondary.sb-try:not([hidden]){display:inline-flex}",
                   " body.trying .inspector{display:none}",
                   " body.trying .build-shell{overflow:hidden}",
                   " body.trying .canvas{flex:1;min-height:0;overflow:hidden;padding:8px 0 0}",
                   " body.trying .cv-pv-frame iframe{min-height:0}",
                   " body.trying .btn.sf-secondary.cv-try-back{display:inline-flex}")) {
      expect_match(rules, paste0(scope, rule), fixed = TRUE)
    }
  }
  # A wide screen draws nothing from the trying class.
  wide <- sub("(?s)@media \\(max-width:760px\\)\\{.*$", "", src, perl = TRUE)
  expect_false(grepl("body.trying", wide, fixed = TRUE))
})

test_that("+ Add question shrinks so Try it stays on screen beside it", {
  # The shared button rule sets flex: 0 0 auto, and + Add question asks for
  # the full width, so on a 500 px screen Try it sat past the right edge.
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  # It is sf-secondary until Survey settings is saved and sf-primary after,
  # so the rule names neither.
  expect_match(src, ".sb-footer .fab-row .btn.fab{flex:1 1 0;min-width:0;width:auto}", fixed = TRUE)
  rule_at <- regexpr(".sb-footer .fab-row .btn.fab{", src, fixed = TRUE)
  wide_at <- regexpr(".sb-footer .btn.sf-secondary.fab{width:100%", src, fixed = TRUE)
  expect_gt(rule_at, wide_at)
})
