# tests/testthat/test-builder-settings-tabs-phone.R
#
# On a phone the Survey settings dialog's tab strip shrank to a bar about
# 6 px high. The strip scrolls there, and a scroll box in the dialog's flex
# column may shrink to nothing, so Study, Preregistration and the other
# tabs could not be seen or reached. The strip now keeps its height, scrolls
# sideways with full-height tabs, and brings the open tab into view.

test_that("the settings tab strip never shrinks in the dialog's column", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, ".stabs{display:flex;gap:2px;background:var(--cg);border-radius:10px;\n  padding:3px;margin-bottom:12px;flex-wrap:wrap;flex-shrink:0}",
               fixed = TRUE)
  # The dialog body is the flex column that shrank it.
  expect_match(src, ".mbody{padding:18px;overflow-y:auto;min-height:0;display:flex;flex-direction:column;gap:12px}",
               fixed = TRUE)
})

test_that("on a phone the strip scrolls in 1 row with full-height tabs", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  narrow <- studio_css_media_block(src, "@media (max-width:760px){")
  expect_false(is.na(narrow))
  # The builder on its own follows its width, and in SurveyStudio the size
  # Studio sets, so each rule is written for both.
  for (scope in c("html:not([data-size])", 'html[data-size="phone"]')) {
    rules <- if (startsWith(scope, "html:not")) narrow else src
    expect_match(rules, paste0(scope, " .stabs{flex-wrap:nowrap;overflow-x:auto;scrollbar-width:none}"), fixed = TRUE)
    expect_match(rules, paste0(scope, " .stab{white-space:nowrap;flex:none;min-height:40px;padding:8px 12px;font-size:12px}"),
                 fixed = TRUE)
  }
})

test_that("opening a tab scrolls it into view when the strip is wider than its box", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  # A strip 200 px wide that holds 400 px of tabs, the open tab at 300 to
  # 360 px, past the right edge.
  ctx$eval("var __strip = { scrollWidth: 400, clientWidth: 200, scrollLeft: 0,
      getBoundingClientRect: function(){ return { left: 0, right: 200 }; } };
    var __tab = { parentNode: __strip,
      getBoundingClientRect: function(){ return { left: 300 - __strip.scrollLeft, right: 360 - __strip.scrollLeft }; } };")
  ctx$eval("tabIntoView(__tab);")
  expect_equal(ctx$get("__strip.scrollLeft"), 168)
  # Once in view it stays where it is.
  ctx$eval("tabIntoView(__tab);")
  expect_equal(ctx$get("__strip.scrollLeft"), 168)
  # A strip that fits is left alone.
  ctx$eval("__strip.scrollWidth = 200; __strip.scrollLeft = 0; tabIntoView(__tab);")
  expect_equal(ctx$get("__strip.scrollLeft"), 0)
  # Opening the dialog on the Study tab runs with the stub page, which has
  # no layout.
  expect_no_error(ctx$call("openSettings", "study"))
})
