# data-raw/build_demo_data.R
# Writes the answers of each demo as a dataset in data/, and their help pages
# in R/demo_data.R, from the demo files in inst/extdata. Run from the package
# folder after a demo changes, then run roxygen2::roxygenise().
# tests/testthat/test-demo-data.R fails when a dataset and its demo differ.
#
# 5 demos reuse the answers of another demo, and collected_elsewhere reads
# psych::bfi, which belongs to the psych package, so 22 of the 28 have a
# dataset of their own.

pkgload::load_all(".", quiet = TRUE)
idx <- as.data.frame(sframe_list_demos())
own <- idx$name[is.na(idx$reuse) & idx$name != "collected_elsewhere"]
dir.create("data", showWarnings = FALSE)

# roxygen2 reads %, braces, backslashes, @ and markdown marks as code.
rd_text <- function(x) {
  x <- gsub("[\r\n]+", " ", as.character(x))
  x <- gsub("\\", "\\\\", x, fixed = TRUE)
  x <- gsub("([%{}])", "\\\\\\1", x)
  x <- gsub("@", "@@", x, fixed = TRUE)
  gsub("([*`\\[\\]])", "\\\\\\1", x, perl = TRUE)
}
meta <- c(respondent_id = "An ID for each respondent.",
          started_at = "When the respondent opened the survey.",
          submitted_at = "When the answers were sent.",
          data_status = "The same note on every row: demonstration data, not collected from participants.",
          survey_weight = "The design weight of each respondent.")

describe <- function(col, instrument) {
  if (col %in% names(meta)) return(meta[[col]])
  ids <- vapply(instrument$items, function(i) i$id, character(1))
  base <- if (col %in% ids) col else sub("__.*$", "", col)
  k <- match(base, ids)
  if (is.na(k)) {
    checks <- vapply(instrument$checks, function(x) x$item_id %||% x$id, character(1))
    if (col %in% checks) return("An attention check.")
    stop("No description for column ", col)
  }
  out <- rd_text(instrument$items[[k]]$label)
  if (!identical(base, col)) {
    if (!grepl("[.?!:]$", out)) out <- paste0(out, ".")
    part <- substring(col, nchar(base) + 3L)
    for (w in c("vs", "to")) part <- gsub(paste0("__", w, "__"), paste0(" ", w, " "), part, fixed = TRUE)
    part <- gsub("__", ", ", part, fixed = TRUE)
    out <- paste0(out, " Part: ", rd_text(part), ".")
  }
  out
}

docs <- c("# R/demo_data.R", "# Written by data-raw/build_demo_data.R. Edit that script, then run it.", "")
for (name in own) {
  demo <- sframe_demo(name, preview = FALSE)
  d <- as.data.frame(demo$responses, stringsAsFactors = FALSE)
  attr(d, "sframe_problems") <- NULL
  attr(d, "sframe_source_file") <- NULL
  id <- paste0("demo_", name)
  assign(id, d)
  save(list = id, file = file.path("data", paste0(id, ".rda")), compress = "xz", version = 2)
  users <- idx$name[idx$reuse %in% name]
  docs <- c(docs,
    paste0("#' Demo answers: ", rd_text(demo$instrument$meta$title %||% name)),
    "#'",
    paste0("#' The answers of the `", name, "` demo, as a plain data frame."),
    paste0("#' ", rd_text(idx$teaches[idx$name == name]), "."),
    "#' The answers are made up for teaching.",
    "#'",
    if (length(users)) c("#'", paste0("#' These demos use the same answers: ", paste0("`", users, "`", collapse = ", "), ".")),
    "#'",
    sprintf("#' @format A data frame with %d rows and %d columns:", nrow(d), ncol(d)),
    "#' \\describe{",
    vapply(names(d), function(col) paste0("#'   \\item{\\code{", col, "}}{", describe(col, demo$instrument), "}"), character(1), USE.NAMES = FALSE),
    "#' }",
    "#' @section 2 ways to load this demo:",
    paste0("#' **The answers only:** `", id, "` is a plain data frame, ready for any R"),
    "#' function.",
    "#'",
    paste0("#' **The whole demo:** `demo <- sframe_demo(\"", name, "\")` loads the"),
    "#' questionnaire with its analysis plan (`demo$instrument`) and the same answers",
    if (is.na(demo$results_path)) "#' (`demo$responses`)." else
      c("#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and",
        "#' the results to expect (`demo$results_path`)."),
    "#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.",
    "#' @source Made up by the surveyframe authors.",
    "#' @examples",
    paste0("#' head(", id, "[1:6], 3)"),
    paste0("#' # The same answers with their questionnaire and plan"),
    paste0("#' demo <- sframe_demo(\"", name, "\")"),
    "#' demo$instrument",
    "#' @seealso [sframe_demo()], [sframe_list_demos()]",
    "#' @keywords datasets",
    paste0("\"", id, "\""), "")
}
writeLines(docs, "R/demo_data.R")
cat(length(own), "datasets,", round(sum(file.size(list.files("data", full.names = TRUE))) / 1024), "KB\n")
