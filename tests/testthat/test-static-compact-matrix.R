# tests/testthat/test-static-compact-matrix.R
#
# render$matrix_style "compact" (or matrix_style on 1 matrix item) draws a
# number button per answer in place of a radio column. The radio stays in
# the page, so keyboard use, screen readers and required work as before.
# The standard layout's matrix HTML is unchanged. A research team chose the
# compact layout in a 2-language field test (RG4 DEMATEL panel, 2026-12-17).
# Runs the page's own renderItem() under V8.

compact_instrument <- function(style = NULL, item_style = NULL) {
  cs <- sframe_choice_set("inf5", 0:4,
    c("No influence", "Low", "Medium", "High", "Very high influence"))
  mx <- sframe_item("mx", "How much does each factor influence cost?",
                    type = "matrix", choice_set = "inf5",
                    matrix_items = c("speed", "quality"))
  inst <- sframe_instrument("Compact", components = list(cs, mx))
  inst$render$matrix_style <- style
  if (!is.null(item_style)) {
    k <- which(vapply(inst$items, function(i) identical(i$id, "mx"), logical(1)))
    inst$items[[k]]$matrix_style <- item_style
  }
  inst
}

test_that("the standard layout draws plain radio columns", {
  ctx <- static_survey_context(compact_instrument())
  html <- static_render_item(ctx, "mx")
  expect_false(grepl("mx-compact", html, fixed = TRUE))
  expect_false(grepl("class=\"nb\"", html, fixed = TRUE))
  expect_match(html, "<td data-col=\"Low\"><input type=\"radio\" name=\"mx__speed\" value=\"1\"",
               fixed = TRUE)
})

test_that("the compact layout draws a number button per answer over the same radio", {
  ctx <- static_survey_context(compact_instrument("compact"))
  html <- static_render_item(ctx, "mx")
  expect_match(html, "<div class=\"mx-compact\" style=\"--mx-n:5\">", fixed = TRUE)
  expect_match(html, "<label class=\"nbw\"><input type=\"radio\" name=\"mx__speed\" value=\"4\"",
               fixed = TRUE)
  expect_match(html, "<span class=\"nb\" aria-hidden=\"true\">4</span></label>", fixed = TRUE)
  # The accessible name still says what the answer means.
  expect_match(html, "aria-label=\"speed: Very high influence\"", fixed = TRUE)
  expect_match(html, "<div class=\"mx-legend\" aria-hidden=\"true\"><span>0 No influence</span>",
               fixed = TRUE)
  expect_equal(lengths(regmatches(html, gregexpr("class=\"nb\"", html))), 10L)
})

test_that("the legend shows a label that starts with its number as it is", {
  inst <- compact_instrument("compact")
  inst$choices[[1]]$labels <- paste(0:4, c("No influence", "Low", "Medium", "High", "Very high"))
  html <- static_render_item(static_survey_context(inst), "mx")
  expect_match(html, "<span>0 No influence</span>", fixed = TRUE)
  expect_false(grepl("0 0 No", html, fixed = TRUE))
})

test_that("1 matrix item can take the compact layout on its own", {
  ctx <- static_survey_context(compact_instrument(item_style = "compact"))
  expect_match(static_render_item(ctx, "mx"), "mx-compact", fixed = TRUE)
  ctx <- static_survey_context(compact_instrument("compact", item_style = "standard"))
  expect_false(grepl("mx-compact", static_render_item(ctx, "mx"), fixed = TRUE))
})

test_that("an Arabic page shows Arabic-Indic digits and stores the plain codes", {
  ctx <- static_survey_context(compact_instrument("compact"))
  ctx$eval("document.documentElement.lang = 'ar';")
  html <- static_render_item(ctx, "mx")
  expect_match(html, "<span class=\"nb\" aria-hidden=\"true\">٤</span>", fixed = TRUE)
  expect_match(html, "value=\"4\"", fixed = TRUE)
  ctx$eval("document.documentElement.lang = 'fa';")
  expect_match(static_render_item(ctx, "mx"), "۴</span>", fixed = TRUE)
})

test_that("validate_sframe() accepts the 2 matrix styles and names any other", {
  expect_true(validate_sframe(compact_instrument("compact"))$valid)
  expect_true(validate_sframe(compact_instrument(item_style = "standard"))$valid)
  v <- validate_sframe(compact_instrument("tight"), strict = FALSE)
  expect_false(v$valid)
  expect_match(paste(unlist(v), collapse = " "), "render$matrix_style must be \"standard\" or \"compact\"",
               fixed = TRUE)
  v <- validate_sframe(compact_instrument(item_style = "small"), strict = FALSE)
  expect_match(paste(unlist(v), collapse = " "), "matrix_style must be", fixed = TRUE)
})
