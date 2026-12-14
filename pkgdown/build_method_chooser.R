# pkgdown/build_method_chooser.R
# Draws the method chooser flowcharts from inst/extdata/method_tree.json with
# pkgdown/method_chooser/chooser.js and writes them as static SVG:
#   .github/readme/method-chooser-start.svg        (README, the first question)
#   .github/readme/method-chooser-difference.svg   (README)
#   pkgdown/assets/docs/methods/choose-<chart>.svg (Docs pages, every chart)
# The README and GitHub cannot run JavaScript, so the charts are drawn once in
# headless Chrome and saved with every colour and font as an attribute.
#
# Checks, each of which stops the build:
#   - every method in the tree is a plan method (sframe_dispatch_methods(),
#     the arms of the switch() in R/analysis_plan.R), and every one is in
#     the tree, pls_sem excepted: it is seminr_syntax's other name, and the
#     tree uses SurveyBuilder's name;
#   - every leaf is a plan method, a goto box that names another chart, or an
#     outside box (grey, for a design surveyframe does not run), and goto and
#     outside boxes have no children;
#   - no text crosses its box, with the build fonts and again with DejaVu
#     Sans, which is wider than Segoe UI and stands in for a viewer's font;
#   - no arrow label overlaps another label or a box.
#
# Run from the repository root:  Rscript pkgdown/build_method_chooser.R

stopifnot(requireNamespace("chromote", quietly = TRUE),
          requireNamespace("pkgload", quietly = TRUE),
          requireNamespace("jsonlite", quietly = TRUE),
          file.exists("DESCRIPTION"))

tree_file <- file.path("inst", "extdata", "method_tree.json")
page <- normalizePath(file.path("pkgdown", "method_chooser", "chooser.html"))
tree <- jsonlite::fromJSON(tree_file, simplifyVector = FALSE)

# The plan's methods, as validate_sframe() knows them: the arms of the
# switch() that runs a plan block.
pkgload::load_all(".", quiet = TRUE, export_all = TRUE, helpers = FALSE)
arms <- sframe_dispatch_methods()
aliases <- "pls_sem"

b <- chromote::ChromoteSession$new(width = 1400, height = 1000)
on.exit(b$close(), add = TRUE)
js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
json <- function(x) jsonlite::toJSON(x, auto_unbox = TRUE)
invisible(b$Page$navigate(paste0("file://", page, "?build")))
for (i in 1:100) {
  if (isTRUE(tryCatch(js("typeof chooserLoad === 'function'"), error = function(e) FALSE))) break
  Sys.sleep(0.1)
}
charts <- unlist(js(sprintf("chooserLoad(%s)", json(tree))))

leaf_problems <- unlist(js("chooserLeafProblems()"))
if (length(leaf_problems)) {
  stop("Leaves that are not plan methods, goto boxes or outside boxes:\n",
       paste(leaf_problems, collapse = "\n"), call. = FALSE)
}
ids <- unlist(js("chooserRunIds()"))
unknown <- setdiff(ids, arms)
if (length(unknown)) {
  stop("Not a plan method in R/analysis_plan.R: ", paste(unknown, collapse = ", "),
       ". Update ", tree_file, ".", call. = FALSE)
}
absent <- setdiff(arms, c(ids, aliases))
if (length(absent)) {
  stop("Plan methods missing from ", tree_file, ": ", paste(absent, collapse = ", "), ".", call. = FALSE)
}

out <- list(list(chart = "start",
                 file = file.path(".github", "readme", "method-chooser-start.svg")),
            list(chart = "difference",
                 file = file.path(".github", "readme", "method-chooser-difference.svg")))
for (k in charts) {
  out[[length(out) + 1]] <- list(chart = k,
    file = file.path("pkgdown", "assets", "docs", "methods", paste0("choose-", k, ".svg")))
}

wide <- list(sans = "DejaVu Sans", mono = "DejaVu Sans Mono")
problems <- character(0)
for (o in out) {
  svg <- js(sprintf("chooserSvg(%s, 'compact')", json(o$chart)))
  bad <- c(unlist(js(sprintf("chooserOverflow(%s, null)", json(svg)))),
           paste("(DejaVu)", unlist(js(sprintf("chooserOverflow(%s, %s)", json(svg), json(wide))))),
           unlist(js(sprintf("chooserLabelClash(%s)", json(svg)))))
  bad <- bad[!grepl("^\\(DejaVu\\) $", bad)]
  if (length(bad)) problems <- c(problems, paste0(o$file, ": ", bad))
  dir.create(dirname(o$file), recursive = TRUE, showWarnings = FALSE)
  writeLines(paste0('<?xml version="1.0" encoding="UTF-8"?>\n', svg), o$file, useBytes = TRUE)
  cat(sprintf("Wrote %s (%s)\n", o$file, regmatches(svg, regexpr('width="[0-9]+"', svg))))
}
if (length(problems)) stop("Layout problems:\n", paste(problems, collapse = "\n"), call. = FALSE)
cat(length(ids), "methods, all plan methods; no text crosses its box and no label overlaps.\n")
