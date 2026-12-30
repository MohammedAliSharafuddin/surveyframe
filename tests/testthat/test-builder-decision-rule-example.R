# tests/testthat/test-builder-decision-rule-example.R
#
# The empty Decision rule box showed 5 examples in turn whatever method was
# chosen, so a descriptive question could show a rule with a p value. The box
# now asks for a method first, then shows 1 example for that kind of method.
# The example is a placeholder: it never fills the box and is never saved.

dre_context <- function() {
  ctx <- builder_context()
  ctx$eval("function clearInterval(){} function clearTimeout(){}
            function setTimeout(){ return 0; } function setInterval(){ return 0; }")
  builder_open(ctx, sframe_instrument("Rule", components = list(
    sframe_item("score", "Score", type = "numeric"))))
  ctx$eval("openRQModal();")
  ctx
}

dre_methods <- function(ctx) {
  ctx$get("(function(){var out=[],seen={};METHOD_TREE.charts.forEach(function(ch){(function walk(n){if(n.k==='run'&&!seen[n.id]&&ANALYSIS_REGISTRY[n.id]){seen[n.id]=1;out.push(n.id);}(n.c||[]).forEach(walk);})(ch.root);});return out;})()")
}

dre_example <- function(ctx, method) {
  ctx$assign("m", method)
  ctx$eval("document.getElementById('rq-test').value = m; onTestChg(false);")
  ctx$get("document.getElementById('rq-interp').getAttribute('placeholder')")
}

test_that("before a method is chosen the box asks for one", {
  ctx <- dre_context()
  expect_identical(ctx$get("document.getElementById('rq-test').value"), "")
  expect_match(ctx$get("document.getElementById('rq-interp').getAttribute('placeholder')"),
               "^Choose a method first")
})

test_that("every method in the list shows the example of its own family", {
  ctx <- dre_context()
  families <- c("descriptive", "data_quality", "group_comparison", "related_samples",
                "association", "regression", "categorical", "measurement", "model",
                "decision", "text")
  # Each family has its own example, and no 2 families share one.
  ex <- vapply(families, function(f) {
    ctx$assign("f", f); ctx$get("DR_BY_FAMILY[f] || ''")
  }, character(1))
  expect_true(all(nzchar(ex)))
  expect_identical(anyDuplicated(ex), 0L)
  for (m in dre_methods(ctx)) {
    ctx$assign("m", m)
    fam <- ctx$get("ANALYSIS_REGISTRY[m].family || ''")
    expect_true(fam %in% families, info = paste(m, "has family", fam))
    expect_identical(dre_example(ctx, m), ex[[fam]], info = m)
  }
})

test_that("no example teaches a wrong rule", {
  ctx <- dre_context()
  for (f in c("descriptive", "data_quality", "measurement", "model", "decision", "text")) {
    ctx$assign("f", f)
    expect_false(grepl("p\\s*<", ctx$get("DR_BY_FAMILY[f]")), info = f)
  }
  # A test names the effect size, or the coefficient, and its direction.
  for (f in c("group_comparison", "related_samples", "association", "regression", "categorical")) {
    ctx$assign("f", f)
    e <- ctx$get("DR_BY_FAMILY[f]")
    expect_match(e, "p < .05", fixed = TRUE, info = f)
    expect_match(e, "effect size|coefficient|Cram", info = f)
    expect_match(e, "direction|sign|which group|which cells", info = f)
  }
})

test_that("the example never fills the box and is never saved", {
  ctx <- dre_context()
  dre_example(ctx, "descriptives")
  expect_identical(ctx$get("document.getElementById('rq-interp').value"), "")
  n <- ctx$get("S.analysis_plan.length")
  ctx$eval("document.getElementById('rq-q').value = 'How high are the scores?'; saveRQ();")
  expect_identical(ctx$get("S.analysis_plan.length"), n + 1L)
  saved <- ctx$get("S.analysis_plan[S.analysis_plan.length - 1].decision_rule || ''")
  expect_false(identical(saved, ctx$get("DR_BY_FAMILY.descriptive")))
})
