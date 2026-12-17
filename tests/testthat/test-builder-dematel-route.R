# tests/testthat/test-builder-dematel-route.R
# DEMATEL's 2 routes to its data in the builder's plan editor are 1 choice,
# each with a sentence, and only the chosen route's picker shows.

test_that("DEMATEL offers its 2 routes as 1 choice with a sentence each", {
  ctx <- builder_context()
  routes <- ctx$get("ANALYSIS_REGISTRY.dematel.routes")
  expect_identical(routes$role, c("pairwise", "influence_items"))
  expect_true(all(nzchar(routes$sentence)))
  expect_true(all(grepl("^1 ", routes$sentence)))
  expect_false(any(grepl("[;\u2014\u2013]", c(routes$label, routes$sentence))))
})

test_that("the route follows the data a plan already names", {
  ctx <- builder_context()
  pick <- function(values) {
    ctx$assign("__vals", values)
    ctx$eval("routeChosen(ANALYSIS_REGISTRY.dematel, __vals, 'dematel')")
  }
  expect_identical(pick(list()), "pairwise")
  expect_identical(pick(list(influence_items = list("f_a", "f_b"))), "influence_items")
  expect_identical(pick(list(pairwise = "crit_influence")), "pairwise")
  # A method with 1 route has no choice to make.
  expect_null(ctx$get("routeChosen(ANALYSIS_REGISTRY.topsis, {}, 'topsis')"))
})

test_that("the plan editor draws the route choice and hides the other picker", {
  ctx <- builder_context()
  ctx$eval("document.getElementById('rq-test').value = 'dematel';")
  ctx$eval("renderRoleFields({ influence_items: ['f_a', 'f_b'] });")
  html <- ctx$get("document.getElementById('rqRoleFields').innerHTML")
  expect_match(html, "Where the influence judgements come from", fixed = TRUE)
  expect_identical(lengths(regmatches(html, gregexpr("name=\"planRoute\"", html))), 2L)
  expect_match(html, "value=\"influence_items\" checked", fixed = TRUE)
  expect_match(html, "data-route-card=\"pairwise\"[^>]*style=\"display:none\"", perl = TRUE)
})
