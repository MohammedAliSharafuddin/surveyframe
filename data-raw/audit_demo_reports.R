# data-raw/audit_demo_reports.R
# Renders every demo's report to HTML and Word, and lists what a first-time
# reader would frown at: internal ids, "NA" and other filler, empty headings,
# a missing problem, objective, reference, APA sentence, R code or surveyframe
# citation, and Word tables too wide or too long for the page.
#
# Not part of the package build (data-raw/ is in .Rbuildignore). Run it from
# the package root after installing the working tree, since Quarto renders in
# its own R process and loads the installed surveyframe:
#
#   R CMD INSTALL -l <lib> .
#   R_LIBS=<lib> Rscript data-raw/audit_demo_reports.R <out_dir> [demo ...]
#
# Writes <out_dir>/issues.csv (1 row per finding), <out_dir>/summary.md and
# the rendered reports under <out_dir>/reports. Its first run is the fix list
# for the manual review feedback plan. Its last run must be empty, or each
# remaining line explained.

suppressPackageStartupMessages({
  library(surveyframe)
  library(xml2)
})

args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args) >= 1) args[[1]] else file.path(tempdir(), "demo_audit")
only <- if (length(args) >= 2) args[-1] else character(0)
formats <- strsplit(Sys.getenv("AUDIT_FORMATS", "html,docx"), ",")[[1]]
rep_dir <- file.path(out_dir, "reports")
dir.create(rep_dir, recursive = TRUE, showWarnings = FALSE)

demos <- c(surveyframe:::sframe_demo_index()$name, surveyframe:::sframe_reference_demo_index()$name)
if (length(only)) demos <- intersect(demos, only)

issues <- list()
add <- function(demo, format, check, detail) {
  if (length(detail) == 0) return(invisible())
  issues[[length(issues) + 1]] <<- data.frame(
    demo = demo, format = format, check = check,
    detail = substr(as.character(detail), 1, 300), stringsAsFactors = FALSE)
}

squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))
plain <- function(x) chartr("\u2018\u2019\u201c\u201d", "''\"\"", squish(x))

# Ids a reader should never meet: plan block ids, item, scale and construct
# ids, and choice codes, where they contain an underscore or a digit (plain
# words such as "age" are also English, so they are not flagged here).
instrument_ids <- function(ins) {
  plan <- ins$analysis_plan %||% list()
  ids <- c(vapply(plan, function(b) as.character(b$id %||% "")[1], ""),
           vapply(ins$items %||% list(), function(i) as.character(i$id %||% "")[1], ""),
           vapply(ins$scales %||% list(), function(s) as.character(s$id %||% "")[1], ""))
  codes <- unlist(lapply(ins$choices %||% list(), function(cs)
    vapply(cs$options %||% list(), function(o) as.character(o$value %||% "")[1], "")))
  ids <- unique(c(ids, codes))
  ids[nzchar(ids) & grepl("_", ids)]
}
`%||%` <- function(x, y) if (is.null(x)) y else x

# Text checks shared by both formats. `text` is the visible text, without
# code, scripts, styles or the provenance hashes.
text_checks <- function(demo, format, text, ins) {
  # Typographic quotes back to plain ones, so declared text matches.
  text <- chartr("\u2018\u2019\u201c\u201d", "''\"\"", text)
  filler <- c("\\bNA\\b", "\\bNA%", "\\bn/a\\b", "\\bNULL\\b", "\\bNaN\\b",
              "\\bInf\\b", "\\b100\\.0%", "\\bNo scales\\b")
  for (p in filler) {
    hits <- regmatches(text, gregexpr(paste0(".{0,50}", p, ".{0,30}"), text, perl = TRUE))[[1]]
    add(demo, format, paste0("filler ", p), unique(squish(hits)))
  }
  ids <- instrument_ids(ins)
  for (id in ids) {
    pat <- paste0("(?<![[:alnum:]_.-])", gsub("([.|()\\^{}+$*?\\[\\]\\\\])", "\\\\\\1", id), "(?![[:alnum:]_])")
    n <- lengths(regmatches(text, gregexpr(pat, text, perl = TRUE)))
    if (n > 0) add(demo, format, "instrument id shown", sprintf("%s (%d times)", id, n))
  }
  # Any other snake_case token, such as a column name (missing_prop, sum_sq).
  snake <- regmatches(text, gregexpr("(?<![[:alnum:]_./@-])[a-z][a-z0-9]*(_[a-z0-9]+)+(?![[:alnum:]_.(/@-])", text, perl = TRUE))[[1]]
  snake <- setdiff(unique(snake), ids)
  add(demo, format, "snake_case token shown", snake)
  # The study the plan serves.
  st <- sframe_get_study(ins)
  if (!is.null(st$problem) && !grepl(substr(plain(st$problem), 1, 40), text, fixed = TRUE)) {
    add(demo, format, "problem statement missing", substr(st$problem, 1, 80))
  }
  if (is.null(st$problem)) add(demo, format, "no problem statement declared", "instrument has no study$problem")
  for (o in st$objectives %||% list()) {
    if (!grepl(substr(plain(o$text), 1, 40), text, fixed = TRUE)) {
      add(demo, format, "objective missing", paste(o$id, substr(o$text, 1, 80)))
    }
  }
  if (length(st$objectives %||% list()) == 0) add(demo, format, "no objectives declared", "instrument has no study$objectives")
  if (!grepl("Sharafuddin", text, fixed = TRUE)) {
    add(demo, format, "surveyframe not cited", "no Sharafuddin reference in the report")
  }
}

check_html <- function(demo, path, ins) {
  doc <- read_html(path)
  # Empty sections: a section whose only content is its heading.
  secs <- xml_find_all(doc, "//section[h1 or h2 or h3 or h4]")
  for (s in secs) {
    h <- xml_find_first(s, "./h1|./h2|./h3|./h4")
    rest <- xml_find_all(s, "./*[not(self::h1 or self::h2 or self::h3 or self::h4)]")
    body <- squish(paste(vapply(rest, xml_text, ""), collapse = " "))
    if (!nzchar(body) && !length(xml_find_all(s, ".//img|.//table|.//svg"))) {
      add(demo, "html", "empty heading", squish(xml_text(h)))
    }
  }
  # Each research question section has an APA sentence and its R code.
  rq <- xml_find_all(doc, "//section[h3[starts-with(normalize-space(.), 'RQ')]]")
  for (s in rq) {
    title <- squish(xml_text(xml_find_first(s, "./h3")))
    code <- xml_find_all(s, ".//pre[contains(@class, 'sourceCode')] | .//div[contains(@class, 'sourceCode')]")
    if (length(code) == 0) add(demo, "html", "no R code under result", title)
  }
  if (!length(xml_find_all(doc, "//section[h2[normalize-space(.)='References']]"))) {
    add(demo, "html", "no References section", "")
  }
  # Order: Study must come before the data sections.
  heads <- squish(xml_text(xml_find_all(doc, "//main//h2 | //main//h3")))
  st <- match("Study", heads); dq <- match("Data Quality", heads)
  if (!is.na(st) && !is.na(dq) && st > dq) {
    add(demo, "html", "Study after Data Quality", sprintf("Study is heading %d, Data Quality %d", st, dq))
  }
  if (is.na(st)) add(demo, "html", "no Study section", "")
  # Visible text without code, scripts, styles, the TOC and provenance.
  for (n in xml_find_all(doc, "//script|//style|//pre|//code|//nav|//*[@id='sec-provenance']|//*[@id='sec-repro']|//*[@id='sec-codebook']|//img")) xml_remove(n)
  text_checks(demo, "html", squish(xml_text(xml_find_first(doc, "//body"))), ins)
}

# Word: page text width at 10 pt in a 6.5 inch column, about 95 characters.
# A column needs at least its longest word, and wraps long text at about 16.
check_docx <- function(demo, path, ins) {
  tmp <- tempfile(); dir.create(tmp)
  utils::unzip(path, files = "word/document.xml", exdir = tmp)
  doc <- read_xml(file.path(tmp, "word/document.xml"))
  ns <- xml_ns(doc)
  tbls <- xml_find_all(doc, "//w:body/w:tbl", ns)
  landscape <- length(xml_find_all(doc, "//w:pgSz[@w:orient='landscape']", ns)) > 0
  for (k in seq_along(tbls)) {
    rows <- xml_find_all(tbls[[k]], "./w:tr", ns)
    cells <- lapply(rows, function(r) vapply(xml_find_all(r, "./w:tc", ns), function(c) squish(xml_text(c)), ""))
    ncol <- max(lengths(cells), 0)
    if (ncol == 0) next
    width <- 0
    for (j in seq_len(ncol)) {
      col <- vapply(cells, function(r) if (length(r) >= j) r[[j]] else "", "")
      longest_word <- max(nchar(unlist(strsplit(col, " "))), 1)
      longest <- max(nchar(col), 1)
      width <- width + max(longest_word, min(longest, 16)) + 2
    }
    head <- paste(cells[[1]], collapse = " | ")
    if (width > 95 && !landscape) {
      add(demo, "docx", "table wider than page", sprintf("table %d: %d cols, ~%d chars: %s", k, ncol, width, substr(head, 1, 120)))
    }
    if (length(rows) > 41) {
      add(demo, "docx", "table over 40 rows", sprintf("table %d: %d rows: %s", k, length(rows) - 1, substr(head, 1, 120)))
    }
  }
  # Visible text, leaving out code and the sections that exist to show ids
  # and hashes: Codebook, Provenance and Reproducibility.
  skip_sections <- c("Codebook", "Provenance", "Reproducibility")
  skipping <- FALSE; keep <- character(0)
  for (node in xml_children(xml_find_first(doc, "//w:body", ns))) {
    style <- xml_attr(xml_find_first(node, "./w:pPr/w:pStyle", ns), "val")
    if (!is.na(style) && grepl("^Heading[12]$", style)) skipping <- squish(xml_text(node)) %in% skip_sections
    if (skipping) next
    if (!is.na(style) && grepl("Code|Source", style)) next
    keep <- c(keep, xml_text(node))
  }
  text <- squish(paste(keep, collapse = " "))
  text_checks(demo, "docx", text, ins)
}

timing <- list()
for (demo in demos) {
  message("== ", demo)
  d <- tryCatch(unclass(sframe_demo(demo, preview = FALSE)), error = function(e) e)
  if (inherits(d, "error")) { add(demo, "load", "demo does not load", conditionMessage(d)); next }
  ins <- d$instrument
  # R-side: a result with no APA sentence.
  res <- tryCatch(suppressWarnings(suppressMessages(run_analysis_plan(d$responses, ins))), error = function(e) e)
  if (inherits(res, "error")) {
    add(demo, "R", "plan does not run", conditionMessage(res))
  } else {
    for (nm in names(res)) {
      apa <- paste(unlist(res[[nm]]$apa), collapse = "")
      if (!nzchar(trimws(apa))) add(demo, "R", "no APA sentence", sprintf("%s (%s)", nm, res[[nm]]$test %||% "?"))
    }
  }
  for (f in formats) {
    out <- file.path(normalizePath(rep_dir), paste0(demo, ".", f))
    t0 <- Sys.time()
    p <- tryCatch(suppressWarnings(suppressMessages(
      render_report(ins, d$responses, output_file = out, format = f, open = FALSE))),
      error = function(e) e)
    timing[[length(timing) + 1]] <- data.frame(demo = demo, format = f,
      seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1))
    if (inherits(p, "error")) { add(demo, f, "render failed", conditionMessage(p)); next }
    chk <- tryCatch(if (f == "html") check_html(demo, out, ins) else if (f == "docx") check_docx(demo, out, ins),
                    error = function(e) add(demo, f, "audit failed", conditionMessage(e)))
  }
}

issues <- if (length(issues)) do.call(rbind, issues) else
  data.frame(demo = character(), format = character(), check = character(), detail = character())
utils::write.csv(issues, file.path(out_dir, "issues.csv"), row.names = FALSE)
utils::write.csv(do.call(rbind, timing), file.path(out_dir, "timing.csv"), row.names = FALSE)

sink(file.path(out_dir, "summary.md"))
cat("# Demo report audit\n\n", format(Sys.time()), ", surveyframe ",
    as.character(utils::packageVersion("surveyframe")), ", ", length(demos), " demos, formats ",
    paste(formats, collapse = ", "), ", ", nrow(issues), " findings.\n\n", sep = "")
if (nrow(issues)) {
  tab <- as.data.frame(table(check = issues$check), stringsAsFactors = FALSE)
  tab$demos <- vapply(tab$check, function(k) length(unique(issues$demo[issues$check == k])), 1L)
  tab <- tab[order(-tab$demos, -tab$Freq), ]
  cat("| Check | Findings | Demos |\n|---|---|---|\n")
  cat(sprintf("| %s | %d | %d |\n", tab$check, tab$Freq, tab$demos), sep = "")
  cat("\n## By demo\n\n| Demo | Findings |\n|---|---|\n")
  bd <- sort(table(issues$demo), decreasing = TRUE)
  cat(sprintf("| %s | %d |\n", names(bd), as.integer(bd)), sep = "")
}
sink()
message("Findings: ", nrow(issues), ". Written to ", out_dir)
