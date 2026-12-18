# The method chooser tree, inst/extdata/method_tree.json, draws the
# flowcharts on the website and in the README and names each test's page. A
# method renamed or added in the plan, the run dispatch or SurveyBuilder must
# be renamed or added in the tree too, or a chart would send a reader to a
# method that does not run.

method_tree <- function() {
  path <- system.file("extdata", "method_tree.json", package = "surveyframe")
  expect_true(nzchar(path))
  jsonlite::fromJSON(path, simplifyVector = FALSE)
}

# Every run node of every chart, as a data frame of id and slug.
method_tree_leaves <- function(tree) {
  out <- list()
  walk <- function(node) {
    if (identical(node$k, "run")) out[[length(out) + 1]] <<- c(id = node$id %||% NA_character_, slug = node$slug %||% NA_character_)
    for (child in node$c %||% list()) walk(child)
  }
  for (chart in tree$charts) walk(chart$root)
  as.data.frame(do.call(rbind, out), stringsAsFactors = FALSE)
}

test_that("every method in the tree is a plan method, and every plan method is in the tree", {
  leaves <- method_tree_leaves(method_tree())
  dispatch <- sframe_dispatch_methods()
  expect_equal(setdiff(leaves$id, dispatch), character(0))
  # pls_sem is seminr_syntax's other name, and runs the same code.
  expect_equal(setdiff(dispatch, c(leaves$id, "pls_sem")), character(0))
})

test_that("each method has 1 page slug, and no 2 methods share one", {
  leaves <- unique(method_tree_leaves(method_tree()))
  expect_false(anyNA(leaves$slug))
  expect_true(all(grepl("^[a-z0-9]+(-[a-z0-9]+)*$", leaves$slug)))
  per_id <- tapply(leaves$slug, leaves$id, function(s) length(unique(s)))
  expect_true(all(per_id == 1))
  per_slug <- tapply(leaves$id, leaves$slug, function(s) length(unique(s)))
  expect_true(all(per_slug == 1))
})

test_that("every method in the tree is offered by SurveyBuilder's plan dialog", {
  html <- readLines(system.file("builder", "survey_builder.html", package = "surveyframe"),
                    warn = FALSE, encoding = "UTF-8")
  start <- grep("^var ANALYSIS_REGISTRY=\\{", html)
  expect_length(start, 1)
  keys <- sub(":.*$", "", grep("^[a-z_]+:\\{family:", html[start:length(html)], value = TRUE))
  leaves <- method_tree_leaves(method_tree())
  expect_equal(setdiff(leaves$id, keys), character(0))
})

test_that("the tree's nodes are well formed", {
  tree <- method_tree()
  expect_gte(length(tree$charts), 8)
  kinds <- c("root", "kind", "design", "ask", "run", "goto", "outside")
  bad <- character(0)
  walk <- function(node, path) {
    if (!(is.character(node$t) && nzchar(node$t))) bad <<- c(bad, paste(path, "has no label"))
    if (!isTRUE(node$k %in% kinds)) bad <<- c(bad, paste(path, "has an unknown kind"))
    if (identical(node$k, "run") && length(node$c %||% list())) {
      # A method may lead on to another (2 groups, then k >= 3), never to a question.
      kids <- vapply(node$c, function(x) x$k %||% "", "")
      if (any(kids != "run")) bad <<- c(bad, paste(path, "leads from a method to a non-method"))
    }
    if (isTRUE(node$k %in% c("goto", "outside")) && length(node$c %||% list())) {
      bad <<- c(bad, paste(path, "is a", node$k, "box with children"))
    }
    if (!length(node$c %||% list()) && !isTRUE(node$k %in% c("run", "goto", "outside"))) {
      bad <<- c(bad, paste(path, "is a leaf but not a method, a goto box or an outside box"))
    }
    for (child in node$c %||% list()) walk(child, paste(path, ">", child$t))
  }
  for (chart in tree$charts) {
    expect_true(nzchar(chart$id) && nzchar(chart$title) && nzchar(chart$desc))
    walk(chart$root, chart$id)
    keys <- character(0)
    collect <- function(node) { if (!is.null(node$key)) keys <<- c(keys, node$key); for (ch in node$c %||% list()) collect(ch) }
    collect(chart$root)
    for (link in chart$links %||% list()) expect_true(all(unlist(link[1:2]) %in% keys))
  }
  expect_equal(bad, character(0))
})

test_that("SurveyBuilder's Help me choose step walks the same tree as the file", {
  html <- readLines(system.file("builder", "survey_builder.html", package = "surveyframe"),
                    warn = FALSE, encoding = "UTF-8")
  line <- grep("^var METHOD_TREE=", html, value = TRUE)
  expect_length(line, 1)
  inlined <- jsonlite::fromJSON(sub(";$", "", sub("^var METHOD_TREE=", "", line)), simplifyVector = FALSE)
  # data-raw/inline_method_tree.R writes the file's tree into the builder.
  expect_identical(inlined, method_tree())
})

# Every node of a chart, as a flat list, each with its parent's kind.
method_tree_nodes <- function(chart) {
  out <- list()
  walk <- function(node, parent) {
    node$parent_k <- parent
    out[[length(out) + 1]] <<- node
    for (child in node$c %||% list()) walk(child, node$k)
  }
  walk(chart$root, "")
  out
}
method_tree_chart <- function(tree, id) Filter(function(ch) identical(ch$id, id), tree$charts)[[1]]

test_that("the start chart comes first and leads to every other chart by its title", {
  tree <- method_tree()
  expect_identical(tree$charts[[1]]$id, "start")
  start <- tree$charts[[1]]
  expect_identical(start$title, "What does your research question ask?")
  gotos <- start$root$c
  expect_true(all(vapply(gotos, function(g) identical(g$k, "goto"), TRUE)))
  others <- tree$charts[-1]
  expect_identical(vapply(gotos, `[[`, "", "to"), vapply(others, `[[`, "", "id"))
  expect_identical(vapply(gotos, `[[`, "", "t"), vapply(others, `[[`, "", "title"))
})

test_that("a goto box names another chart", {
  tree <- method_tree()
  ids <- vapply(tree$charts, `[[`, "", "id")
  for (chart in tree$charts) {
    for (node in method_tree_nodes(chart)) {
      if (!identical(node$k, "goto")) next
      expect_true(isTRUE(node$to %in% setdiff(ids, c(chart$id, "start"))), info = paste(chart$id, node$t))
    }
  }
})

test_that("decisions read as plain questions and level boxes give examples", {
  tree <- method_tree()
  for (chart in tree$charts) {
    for (node in method_tree_nodes(chart)) {
      expect_false(identical(node$t, "Level of measurement?"), info = chart$id)
      expect_false(grepl("^k\\b|expected <", node$el %||% ""), info = paste(chart$id, node$el))
    }
  }
  for (id in c("difference", "relationship", "prediction")) {
    levels <- Filter(function(n) identical(n$parent_k, "ask") && n$t %in% c("Scale", "Ordinal", "Nominal"),
                     method_tree_nodes(method_tree_chart(tree, id)))
    expect_length(levels, 3)
    expect_true(all(vapply(levels, function(n) nzchar(n$ex %||% ""), TRUE)), info = id)
  }
  diff_nodes <- method_tree_nodes(method_tree_chart(tree, "difference"))
  ex <- vapply(Filter(function(n) identical(n$parent_k, "ask") && n$t %in% c("Scale", "Ordinal", "Nominal"), diff_nodes),
               `[[`, "", "ex")
  expect_identical(ex, c("(a score from 2 or more items, age)", "(1 Likert item, a ranking)",
                         "(gender, yes or no, 1 option of a multi-select)"))
  els <- vapply(diff_nodes, function(n) n$el %||% "", "")
  expect_true(all(c("3 or more groups", "3 or more conditions", "Any expected cell count below 5?") %in% els))
  asks <- vapply(Filter(function(n) identical(n$k, "ask"), diff_nodes), `[[`, "", "t")
  expect_true("What kind of answer is the outcome?" %in% asks)
})

test_that("a scale box points to the Measurement chart for its reliability", {
  tree <- method_tree()
  for (id in c("difference", "relationship", "prediction")) {
    scale <- Filter(function(n) identical(n$t, "Scale") && identical(n$parent_k, "ask"),
                    method_tree_nodes(method_tree_chart(tree, id)))[[1]]
    gotos <- Filter(function(n) identical(n$k, "goto"), scale$c)
    expect_length(gotos, 1)
    expect_identical(gotos[[1]]$to, "measurement")
    expect_identical(gotos[[1]]$t, "Score from 2 or more items? Check its reliability first")
  }
})

test_that("the Relationship chart sends a grouping variable and a score to the Difference chart", {
  rel <- method_tree_chart(method_tree(), "relationship")
  box <- Filter(function(n) identical(n$k, "goto") && identical(n$parent_k, "ask"), method_tree_nodes(rel))
  expect_length(box, 1)
  expect_identical(box[[1]]$t, "1 grouping variable and 1 score")
  expect_identical(box[[1]]$to, "difference")
})

test_that("the charts name what the package runs and what it does not", {
  tree <- method_tree()
  diff_nodes <- method_tree_nodes(method_tree_chart(tree, "difference"))
  by_id <- function(id) Filter(function(n) identical(n$id, id), diff_nodes)[[1]]
  # t_test_ind runs Welch's test unless the plan sets var_equal.
  expect_identical(by_id("t_test_ind")$ex, "(Welch)")
  # anova_one follows a significant F with Tukey, or Games-Howell under Welch.
  expect_identical(by_id("anova_one")$ex, "+ Tukey or Games-Howell")
  # kruskal_wallis runs no Dunn comparisons by default, so the box names none.
  expect_null(by_id("kruskal_wallis")$ex)
  outside <- Filter(function(n) identical(n$k, "outside"), method_tree_nodes(method_tree_chart(tree, "prediction")))
  expect_length(outside, 1)
  expect_identical(outside[[1]]$t, "Mixed-effects model")
})
