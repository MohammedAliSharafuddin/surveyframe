# tests/testthat/test-plan-html-lists.R
#
# The HTML plan printed every question of "The questionnaire" in 1 list
# item, because the writer escaped the items with htmltools_escape(), which
# joins a vector into 1 string. Each question now has its own <li>, and the
# same holds for the bullet lists of the plan.

three_item_instrument <- function() {
  sframe_instrument("Three items", components = list(
    sframe_item("q1", "First question", type = "text"),
    sframe_item("q2", "Second question", type = "text"),
    sframe_item("q3", "Third question", type = "text")))
}

test_that("a 3-item questionnaire gives 3 list items in the plan HTML", {
  html <- sframe_plan_html(sframe_plan_blocks(three_item_instrument()))
  at <- regexpr("<h2>The questionnaire</h2>", html, fixed = TRUE)
  rest <- substring(html, at)
  rest <- sub("<h2>Scales and scoring</h2>.*$", "", rest)
  expect_identical(lengths(regmatches(rest, gregexpr("<li>", rest, fixed = TRUE))), 3L)
  expect_match(rest, "<li>First question", fixed = TRUE)
  expect_match(rest, "<li>Third question", fixed = TRUE)
})

test_that("a bullet list keeps 1 item per entry", {
  blocks <- list(list(type = "list", items = c("a & b", "c")),
                 list(type = "list", items = c("*one*", "`two`"), md = TRUE))
  html <- sframe_plan_html(blocks)
  expect_match(html, "<ul><li>a &amp; b</li><li>c</li></ul>", fixed = TRUE)
  expect_match(html, "<ul><li><em>one</em></li><li><code>two</code></li></ul>", fixed = TRUE)
})
