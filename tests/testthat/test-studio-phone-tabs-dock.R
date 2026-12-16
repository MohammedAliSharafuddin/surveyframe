# tests/testthat/test-studio-phone-tabs-dock.R
#
# On a phone the Report tabs left the open "Reproduce and register" tab off
# screen, the Explore stage tab "Analyse" sat cut at the right edge, the
# dashboard's 6 figure tiles stacked 1 to a full row, and the docked Export
# and Download CSV buttons covered content. Now a row of tabs brings its open
# tab into view and fades at an edge where more tabs lie, tiles sit 2 to a
# row, and the content keeps space below it as tall as the docked button
# reaches.

studio_src <- function() sframe_installed_text("inst", "shiny", "app.R")

# The text of 1 function in the page script, from its declaration to the
# next line that starts at its own indent with a closing brace.
studio_js_function <- function(src, name) {
  start <- regexpr(paste0("        function ", name, "("), src, fixed = TRUE)
  rest <- substring(src, start)
  end <- regexpr("\n        }\n", rest, fixed = TRUE)
  substring(rest, 1, end + 9)
}

test_that("the docked button keeps the content clear of it", {
  src <- studio_src()
  phone <- studio_css_media_block(src, "@media (max-width: 599px) {")
  expect_match(phone, ".studio-main { padding-bottom: var(--sf-dock-space, calc(144px + env(safe-area-inset-bottom))); }",
               fixed = TRUE)
  expect_match(phone, "html { scroll-padding-bottom: var(--sf-dock-space, calc(144px + env(safe-area-inset-bottom))); }",
               fixed = TRUE)
  dock <- studio_js_function(src, "studioDock")
  # The space is measured from the docked button's top edge, so a label that
  # wraps to 2 lines still clears, and it is dropped when nothing docks.
  expect_match(dock, "document.documentElement.style.removeProperty('--sf-dock-space');", fixed = TRUE)
  expect_match(dock, "var top = pick[0].getBoundingClientRect().top;", fixed = TRUE)
  expect_match(dock, "Math.ceil(window.innerHeight - top + 16) + 'px'", fixed = TRUE)
})

test_that("figure tiles sit 2 to a row on a phone and keep their row at every other width", {
  src <- studio_src()
  phone <- studio_css_media_block(src, "@media (max-width: 599px) {")
  expect_match(phone, ".studio-main .stat-row { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px; }",
               fixed = TRUE)
  expect_match(phone, ".studio-main .stat-box { min-width: 0; padding: 12px 8px; }", fixed = TRUE)
  expect_match(src, "      .stat-row { display: flex; gap: 16px; flex-wrap: wrap; margin-bottom: 16px; }", fixed = TRUE)
  # The base rule comes after the phone block, so a phone rule with the same
  # weight loses to it, and the tiles stacked 1 to a row on the preview site.
  # The phone rules name .studio-main to outweigh it.
  phone_at <- regexpr(".studio-main .stat-row { display: grid;", src, fixed = TRUE)
  base_at <- regexpr("      .stat-row { display: flex;", src, fixed = TRUE)
  expect_gt(base_at, phone_at)
})

test_that("each row of tabs brings its open tab into view", {
  src <- studio_src()
  expect_match(studio_js_function(src, "studioReportTab"),
               "studioTabIntoView($('.report-tabs')[0], $('.report-tab.active')[0]);", fixed = TRUE)
  layout <- studio_js_function(src, "studioLayoutFor")
  expect_match(layout, "studioTabIntoView(sub[0], sub.find('a.active')[0]);", fixed = TRUE)
  expect_match(layout, "studioScreenTabsIntoView();", fixed = TRUE)
  expect_match(src, "$(document).on('change', '.studio-tabs input[type=radio]', function() {", fixed = TRUE)
  expect_match(src, ".sf-more-r { -webkit-mask-image: linear-gradient(to right, black calc(100% - 40px), transparent);",
               fixed = TRUE)
})

test_that("the open tab is centred when it sits past an edge, and the edges fade where tabs lie", {
  skip_if_not_installed("V8")
  src <- studio_src()
  ctx <- V8::v8()
  # Just enough of jQuery for the 2 functions: toggleClass on 1 element.
  ctx$eval("function $(el) { return { toggleClass: function(c, on) { el.cls[c] = !!on; return this; } }; }")
  ctx$eval(studio_js_function(src, "studioTabIntoView"))
  ctx$eval(studio_js_function(src, "studioTabEdges"))
  # A strip 300 px wide holding 1000 px of tabs. Reproduce and register
  # spans 480 to 600 px, past the right edge.
  ctx$eval("var strip = { scrollWidth: 1000, clientWidth: 300, scrollLeft: 0, cls: {},
      getBoundingClientRect: function(){ return { left: 0, right: 300, width: 300 }; } };
    var tab = { getBoundingClientRect: function(){
      return { left: 480 - strip.scrollLeft, right: 600 - strip.scrollLeft, width: 120 }; } };")
  ctx$eval("studioTabIntoView(strip, tab);")
  expect_equal(ctx$get("strip.scrollLeft"), 390)
  expect_true(ctx$get("strip.cls['sf-more-l']"))
  expect_true(ctx$get("strip.cls['sf-more-r']"))
  # Scrolled to the end, only the left edge fades.
  ctx$eval("strip.scrollLeft = 700; studioTabEdges(strip);")
  expect_true(ctx$get("strip.cls['sf-more-l']"))
  expect_false(ctx$get("strip.cls['sf-more-r']"))
  # A tab already in view is left where it is.
  ctx$eval("strip.scrollLeft = 390; studioTabIntoView(strip, tab);")
  expect_equal(ctx$get("strip.scrollLeft"), 390)
  # A row that fits, as on a laptop, draws no fade.
  ctx$eval("strip.scrollWidth = 300; strip.scrollLeft = 0; studioTabEdges(strip);")
  expect_false(ctx$get("strip.cls['sf-more-l']"))
  expect_false(ctx$get("strip.cls['sf-more-r']"))
})
