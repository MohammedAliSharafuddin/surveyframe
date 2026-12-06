# data-raw/inline_method_tree.R
# Inlines the method chooser tree, inst/extdata/method_tree.json, into
# inst/builder/survey_builder.html between the METHOD_TREE_START/END markers,
# so the Plan dialog's "Help me choose" step walks the same tree the
# flowcharts draw. Run after editing the tree.
# tests/testthat/test-method-tree.R fails whenever the two differ.

tree <- paste(readLines(file.path("inst", "extdata", "method_tree.json"), warn = FALSE), collapse = "\n")
tree <- as.character(jsonlite::minify(tree))
path <- file.path("inst", "builder", "survey_builder.html")
html <- readLines(path, warn = FALSE, encoding = "UTF-8")
start <- grep("METHOD_TREE_START", html, fixed = TRUE)
end <- grep("METHOD_TREE_END", html, fixed = TRUE)
stopifnot(length(start) == 1, length(end) == 1, end > start)
html <- c(html[seq_len(start)], paste0("var METHOD_TREE=", tree, ";"), html[end:length(html)])
writeLines(html, path, useBytes = TRUE)
cat("Inlined the method tree into", path, "\n")
