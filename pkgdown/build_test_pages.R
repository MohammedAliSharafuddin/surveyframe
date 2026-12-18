# pkgdown/build_test_pages.R
# 1 page per plan method, at articles/tests/<slug>.html, built from what the
# package itself knows, so a page cannot drift from the code:
#   - the method's path through the method chooser (inst/extdata/method_tree.json);
#   - a demo plan block that uses it, run for a real APA sentence and table;
#   - the Plan dialog screenshot (pkgdown/assets/docs/methods/<id>.png);
#   - the sample size (sframe_sample_size_for_method());
#   - the assumption check and its pre-declared alternative
#     (sframe_assumption_alternatives), and the small-sample advice;
#   - the related tests, from the tree.
# Each page is in survey-workflow order, every heading a question answered in
# its first sentence, with FAQPage and TechArticle JSON-LD.
#
# Run from the repository root:  Rscript pkgdown/build_test_pages.R

stopifnot(file.exists("DESCRIPTION"))
pkgload::load_all(".", quiet = TRUE, export_all = TRUE, helpers = FALSE)

tree <- jsonlite::fromJSON(file.path("inst", "extdata", "method_tree.json"), simplifyVector = FALSE)
out_dir <- file.path("vignettes", "articles", "tests")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
unlink(list.files(out_dir, "\\.Rmd$", full.names = TRUE))

# Every run leaf with its chart and the path of labels that leads to it.
leaves <- list()
# The path is the answers given, as the chart reads: a question's own text
# is left out, and an arrow's label (Yes, n >= 30) comes before its box. A
# Yes or No arrow names the question it answers ("Normal distribution
# expected? Yes, n >= 30"), so the path never answers a question it does not
# state.
walk <- function(node, path, chart, ask = NULL) {
  el <- node$el
  if (!is.null(el) && !is.null(ask) && grepl("^(Yes|No)\\b", el)) el <- paste(ask, el)
  here <- if (identical(node$k, "ask")) path else c(path, el, node$t)
  if (identical(node$k, "run")) {
    if (is.null(leaves[[node$id]])) {
      # name: the method in prose, with its article ("the chi-squared test",
      # "Cronbach's alpha"); bare: without it, for a link; title: bare with
      # a capital, for the page title.
      name <- node$name %||% node$t
      bare <- sub("^(the|a|an) ", "", name)
      leaves[[node$id]] <<- list(id = node$id, slug = node$slug, label = node$t, name = name, bare = bare,
                                 title = paste0(toupper(substr(bare, 1, 1)), substring(bare, 2)), chart = chart,
                                 path = path, el = el, siblings = character(0), next_ids = character(0))
    }
    # A method on 2 charts (Chi-squared) is met twice: its children are
    # listed once.
    for (ch in node$c %||% list()) if (identical(ch$k, "run")) leaves[[node$id]]$next_ids <<- unique(c(leaves[[node$id]]$next_ids, ch$id))
  }
  kids <- node$c %||% list()
  runs <- Filter(function(x) identical(x$k, "run"), kids)
  for (ch in kids) walk(ch, here, chart, if (identical(node$k, "ask")) node$t)
  if (length(runs) > 1) for (r in runs) leaves[[r$id]]$siblings <<- unique(c(leaves[[r$id]]$siblings, setdiff(vapply(runs, `[[`, "", "id"), r$id)))
}
for (ch in tree$charts) walk(ch$root, character(0), ch)

# A demo block for each method, run once: the first teaching demo that has
# it, then the 2 reference datasets, where input_types teaches the data
# quality checks (it has the attention check they need).
demo_block <- list()
for (name in c(sframe_demo_index()$name, sframe_reference_demo_index()$name)) {
  demo <- tryCatch(suppressWarnings(sframe_demo(name)), error = function(e) NULL)
  if (is.null(demo)) next
  for (b in demo$instrument$analysis_plan) {
    m <- b$method %||% b$test
    if (!is.null(m) && is.null(demo_block[[m]])) demo_block[[m]] <- list(demo = name, block = b, data = demo$responses, instrument = demo$instrument)
  }
}
# Where another demo teaches a method better than the first one that has it:
# the t test on two_group, whose groups differ, and the quality checks on
# input_types, which has the attention check.
prefer <- c(t_test_ind = "two_group", quality = "input_types")
for (m in names(prefer)) {
  demo <- sframe_demo(prefer[[m]])
  b <- Find(function(b) identical(b$method %||% b$test, m), demo$instrument$analysis_plan)
  if (!is.null(b)) demo_block[[m]] <- list(demo = prefer[[m]], block = b, data = demo$responses, instrument = demo$instrument)
}
run_demo <- function(m) {
  db <- demo_block[[m]]
  if (is.null(db)) return(NULL)
  instr <- db$instrument
  # The demo's data quality question stays in the plan, so its exclusions
  # apply and the page shows the result the demo itself reports.
  quality <- Filter(function(b) identical(b$method, "quality") && !identical(b$id, db$block$id),
                    instr$analysis_plan %||% list())
  sframe_plan(instr) <- c(quality, list(db$block))
  res <- tryCatch(suppressWarnings(run_analysis_plan(db$data, instr))[[length(quality) + 1L]],
                  error = function(e) NULL)
  if (is.null(res) || !is.null(res$error)) return(NULL)
  c(res, list(.demo = db$demo, .block = db$block, .instrument = instr))
}

# A result table as the reports print it: its rows' names as a first column
# headed by the row question, ids read as labels, cells and headings in APA 7
# form (sframe_apa_cells(), the table spec's headings) and a missing value as
# a blank cell. A pipe in a cell (an ordinal model's cut point, 1|2) is
# escaped, which pandoc's tables accept.
md_table <- function(df, instrument = NULL, max_rows = 8) {
  if (!is.data.frame(df) || !nrow(df)) return(character(0))
  df <- sframe_rownames_column(df)
  if (!is.null(instrument)) {
    fmt <- attr(df, "sframe_format")
    df <- tryCatch(sframe_humanize_table(df, sframe_label_lookup(instrument), exclude_cols = "Code"),
                   error = function(e) df)
    if (!is.null(fmt)) attr(df, "sframe_format") <- fmt
  }
  cells <- sframe_apa_cells(df)
  heads <- attr(cells, "sframe_table_spec")$columns$heading_md %||% sframe_apa_col_labels(names(df), "markdown")
  cells <- utils::head(as.data.frame(lapply(cells, function(x) {
    x <- trimws(as.character(x))
    x[is.na(x) | x == "NA"] <- ""
    # A true minus sign before a negative number, as in the sentence.
    x <- sub("^-(?=[0-9.])", "\u2212", x, perl = TRUE)
    gsub("|", "\\|", x, fixed = TRUE)
  }), stringsAsFactors = FALSE, check.names = FALSE), max_rows)
  c(paste0("| ", paste(gsub("|", "\\|", heads, fixed = TRUE), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(cells)), collapse = "|"), "|"),
    apply(cells, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |")))
}
# A link to a method's page: its name in prose on a test page, or its chart
# label, as on the Choose a method page, whose table reads like the charts.
link_to <- function(id, text = c("bare", "label", "name")) {
  text <- match.arg(text)
  l <- leaves[[id]]
  if (is.null(l)) return(sframe_method_label(id))
  # "name" keeps the article outside the link: "the [Mann-Whitney U test](mann-whitney-u-test.html)".
  if (text == "name") return(sprintf("%s[%s](%s.html)", substr(l$name, 1, nchar(l$name) - nchar(l$bare)), l$bare, l$slug))
  sprintf("[%s](%s.html)", l[[text]], l$slug)
}
# The demo's plan block as R code: its roles, and its options where it has
# any (an MCDA decision matrix, AHP's cr_filter), so the code is the plan the
# page ran. Integers print without their L.
block_code <- function(b) {
  dep <- function(x) paste(deparse(x, width.cutoff = 500L, control = c("keepNA", "niceNames")), collapse = "")
  roles <- vapply(names(b$roles), function(r) sprintf("%s = %s", r, dep(b$roles[[r]])), "")
  opts <- Filter(function(x) length(x) > 0, b$options %||% list())
  alpha <- b$alpha
  if (!is.null(alpha) && isTRUE(all.equal(alpha, 0.05))) alpha <- NULL
  # 1 chunk of lines per field. Each chunk but the last ends with a comma.
  chunks <- list(sprintf('  id = "%s"', b$id),
                 sprintf("  research_question = %s", dep(b$research_question %||% "")),
                 sprintf('  method = "%s"', b$method %||% b$test),
                 sprintf("  roles = list(%s)", paste(roles, collapse = ", ")))
  if (length(opts)) {
    chunks <- c(chunks, list(c("  options = list(",
                               paste0("    ", vapply(names(opts), function(o) sprintf("%s = %s", o, dep(opts[[o]])), ""),
                                      c(rep(",", length(opts) - 1L), "")),
                               "  )")))
  }
  if (!is.null(alpha)) chunks <- c(chunks, list(sprintf("  alpha = %s", dep(alpha))))
  for (k in seq_along(chunks)[-length(chunks)]) {
    n <- length(chunks[[k]])
    chunks[[k]][n] <- paste0(chunks[[k]][n], ",")
  }
  body <- unlist(chunks)
  c("```r", "sframe_plan(instrument) <- list(list(", body,
    "))", "results <- run_analysis_plan(responses, instrument)", "```")
}
# The size message in Markdown: d_z, r, d and f in italics, as the report
# example sets them.
size_md <- function(x) {
  x <- sframe_apa_markdown(gsub("(?<![A-Za-z])dz(?= = )", "d_z", x, perl = TRUE))
  x <- gsub("Pearson's r ", "Pearson's *r* ", x, fixed = TRUE)
  gsub("(?<![A-Za-z*])f(\u00b2)?(?= = )", "*f*\\1", x, perl = TRUE)
}
esc_json <- function(x) gsub('"', '\\\\"', gsub("\n", " ", x))
# An APA sentence as Markdown: statistic symbols in italics, d_z as d with a
# subscript z, and a true minus sign before a negative number.
# The package's own Markdown form, so a page sets the same symbols in italics
# as the reports do (M and SD were left upright here).
apa_md <- function(x) {
  x <- sframe_apa_markdown(x)
  gsub("(= |\\[|, )-(?=[0-9.])", "\\1\u2212", x, perl = TRUE)
}
apa_plain <- function(x) sframe_apa_plain(x)
# FAQ entries as small headings left out of the page contents, each answer
# below its question.
faq_md <- function(faq) unlist(lapply(faq, function(f) c(sprintf("<h3 data-toc-skip>%s</h3>", f$q), "", f$a_md %||% f$a, "")))

# Each chart's question, a heading on the Choose a method page. A test page
# links to its chart by that heading's anchor.
chart_q <- c(difference = "Which test compares groups or conditions?",
             relationship = "Which test measures a relationship?",
             prediction = "Which model predicts an outcome?",
             measurement = "How do I check a scale or a measurement model?",
             describe = "How do I describe the data first?",
             weights = "How do I weight decision criteria?",
             rank = "How do I rank alternatives?",
             text = "How do I analyse open answers?")
chart_anchor <- function(id) {
  q <- tolower(chart_q[[id]] %||% "")
  gsub(" +", "-", trimws(gsub("[^a-z0-9 _.-]", "", q)))
}
# Methods that write model syntax for another package and estimate nothing.
syntax_methods <- c("cfa_lavaan_syntax", "sem_lavaan_syntax", "seminr_syntax")

for (id in names(leaves)) {
  l <- leaves[[id]]
  label <- l$label
  name <- l$name
  chart_path <- paste(c(l$path, l$el, label), collapse = " \u2192 ")
  res <- run_demo(id)
  alt <- unname(sframe_assumption_alternatives[id])
  size <- tryCatch(sframe_sample_size_for_method(id), error = function(e) NULL)
  small <- sframe_result_small_sample_advisory(list(test = id, n = 20))
  shot <- file.path("pkgdown", "assets", "docs", "methods", paste0(id, ".png"))
  when <- sprintf("Use %s when your research question and data follow this path on the method chooser: %s.", name, chart_path)
  syntax <- id %in% syntax_methods
  # A syntax writer, a description or a text method tests nothing, so the
  # page has no assumptions section. A cross-tab carries a chi-squared test.
  no_assumptions <- syntax || (l$chart$id %in% c("describe", "text") && !identical(id, "crosstab"))

  has_apa <- !syntax && !is.null(res$apa) && length(res$apa) == 1 && !is.na(res$apa) && nzchar(trimws(res$apa))
  apa1 <- if (has_apa) sub("[.]+$", "", sub("\\s*\\(demonstration data\\)", "", res$apa)) else ""
  faq <- list(
    list(q = sprintf("When do I use %s?", name), a = when),
    if (!is.na(alt)) list(q = sprintf("What if the assumptions of %s are not met?", name),
                          a = sprintf("surveyframe checks them when the responses arrive and names any that fail. Declare %s as the alternative before the data, and it is reported instead, with the planned %s beside it.",
                                      leaves[[alt]]$name %||% sframe_method_label(alt), l$bare)),
    if (isTRUE(size$supported)) list(q = sprintf("How many respondents does %s need?", name), a = size$message,
                                     a_md = size_md(size$message)),
    if (has_apa) list(q = sprintf("How do I report %s?", name),
                      a = sprintf("In APA 7 style, for example: %s.", apa_plain(apa1)),
                      a_md = sprintf("In APA 7 style, for example: %s.", apa_md(apa1)))
  )
  faq <- Filter(Negate(is.null), faq)
  demo_code <- if (!is.null(res)) sprintf('In R, the same plan, after `demo <- sframe_demo("%s")`, `instrument <- demo$instrument` and `responses <- demo$responses`:', res$.demo)
  syntax_lang <- if (identical(id, "seminr_syntax")) "seminr" else "lavaan"

  rmd <- c("---",
    sprintf('title: "%s"', esc_json(l$title)),
    sprintf('description: "%s"', esc_json(sprintf("When to use %s in survey research, how to plan it in SurveyStudio or R, sample size, assumptions and reporting.", name))),
    "---", "",
    sprintf("[Documentation](../docs.html) / [Choose a method](../docs/methods/choose-a-method.html) / %s", l$title), "",
    sprintf("**When do I use %s?** %s", name, when), "",
    "## Is it the right method?", "",
    sprintf("Check the path on the [%s chart](../docs/methods/choose-a-method.html#%s).", l$chart$title, chart_anchor(l$chart$id)),
    if (length(l$siblings)) sprintf("Alternatives on the same branch: %s.", paste(vapply(l$siblings, link_to, ""), collapse = ", ")),
    if (length(l$next_ids)) sprintf("It extends to %s.", paste(vapply(l$next_ids, link_to, ""), collapse = ", ")), "",
    "## How do I plan it?", "",
    "In SurveyStudio, open the **Plan** stage, tap **+ Add research question**, then use **Help me choose a method** or pick the method from the list. Then set each role to its question.", "",
    if (file.exists(shot)) c(sprintf("![SurveyStudio's Plan dialog with %s planned.](../../docs/methods/%s.png){width=90%%}", name, id), ""),
    if (!is.null(res)) c(demo_code, "", block_code(res$.block), ""),
    "## How many respondents do I need?", "",
    if (isTRUE(size$supported)) size_md(size$message) else size$message %||% "This method has no built-in sample-size calculation.", "",
    if (!no_assumptions) c("## What if the assumptions fail?", "",
      if (!is.na(alt)) sprintf("surveyframe checks the assumptions of %s when the responses arrive and names any that fail in the result. A plan can declare the alternative before the data, %s, which is then reported instead, with the planned result beside it.",
                               name, link_to(alt, "name"))
      else "surveyframe checks this method's assumptions when the responses arrive and lists each check in the result's notes.", ""),
    if (!is.null(small)) c("## What if my sample is small?", "", small, ""),
    if (!is.null(res)) c("## How do I read and report it?", "",
                         if (syntax && length(res$syntax)) c(sprintf("From the `%s` demo, surveyframe writes this %s syntax for you to fit in %s:", res$.demo, syntax_lang, syntax_lang), "",
                                                             "```r", sub("\n+$", "", res$syntax), "```", "")
                         else if (has_apa) c(sprintf("From the `%s` demo, in APA 7 style:", res$.demo), "", sprintf("> %s", apa_md(res$apa)), "")
                         else c(sprintf("From the `%s` demo:", res$.demo), ""),
                         if (!syntax) c(md_table(res$table, res$.instrument), ""),
                         if (!is.na(.sframe_method_notes[id])) c(.sframe_method_notes[[id]], "")),
    if (length(faq) > 1) c("## FAQ", "", faq_md(faq[-1])),
    "```{=html}",
    '<script type="application/ld+json">',
    sprintf('{"@context":"https://schema.org","@type":"FAQPage","mainEntity":[%s]}',
            paste(vapply(faq, function(f) sprintf('{"@type":"Question","name":"%s","acceptedAnswer":{"@type":"Answer","text":"%s"}}',
                                                  esc_json(f$q), esc_json(f$a)), ""), collapse = ",")),
    "</script>",
    '<script type="application/ld+json">',
    sprintf('{"@context":"https://schema.org","@type":"TechArticle","headline":"%s","about":"%s","isPartOf":{"@type":"SoftwareSourceCode","name":"surveyframe"}}',
            esc_json(l$title), esc_json(when)),
    "</script>",
    "```")
  writeLines(enc2utf8(rmd), file.path(out_dir, paste0(l$slug, ".Rmd")), useBytes = TRUE)
}
cat("Wrote", length(leaves), "test pages to", out_dir, "\n")

# The Choose a method page: the question, answered first, then each chart as a
# question with its picture and its paths in words, each linking to its test
# page, so search engines and answer engines can read what the pictures show.
# Each test's answers on the way to it, as 1 table row. A test that leads on to
# another (k >= 3) is not an answer, so only its arrow's label is kept. A chart
# link, such as Scale's "No, or n < 30" arrow to Ordinal, is folded into the
# row: "Ordinal, or Scale with No, or n < 30".
paths_of <- function(node, path = character(0), links = list(), keyed = list()) {
  t <- node$t
  if (!is.null(node$key) && length(links[[node$key]])) t <- paste0(t, ", or ", links[[node$key]])
  here <- switch(node$k %||% "", ask = path, run = c(path, node$el), c(path, node$el, t))
  out <- if (identical(node$k, "run")) list(list(id = node$id, path = here)) else list()
  for (ch in node$c %||% list()) out <- c(out, paths_of(ch, here, links, keyed))
  out
}
# The path to each keyed node, to name a link's source in words.
keyed_paths <- function(node, path = character(0), acc = list()) {
  here <- switch(node$k %||% "", ask = path, run = c(path, node$el), c(path, node$el, node$t))
  if (!is.null(node$key)) acc[[node$key]] <- here
  for (ch in node$c %||% list()) acc <- keyed_paths(ch, here, acc)
  acc
}
page <- c("---", 'title: "Which statistical test should I use?"',
  'description: "Decision flowcharts for survey data: find the statistical test for a difference, relationship, prediction, scale check, description, decision or open answers."',
  "---", "", "[Documentation](../../docs.html) / [Methods](../../docs.html#methods) / Which statistical test should I use?", "",
  paste("**Which statistical test should I use?** It depends on 3 things: what the research question asks (a difference, a relationship, a prediction or a measurement),",
        "the level of measurement of the answers (scale, ordinal or nominal), and the design (related or independent samples).",
        "For example, 2 independent groups compared on a roughly normal scale score with at least 30 per group call for an independent t test, and the same groups compared on a single Likert item call for a Mann-Whitney U test."), "",
  paste("**Roughly normal, at least 30 per group?** That is the condition a t test, an ANOVA or Pearson's r relies on. You answer it before collecting data, from what you expect,",
        "and surveyframe checks it when the responses arrive and names any check that fails. A plan can declare the alternative on the chart's No arrow, which is then reported instead, with the planned result beside it."), "")
# The start chart, the first question, leads to the others and goes at the top.
start <- Filter(function(ch) identical(ch$id, "start"), tree$charts)
if (length(start)) {
  page <- c(page, sprintf('<p><img src="../../../docs/methods/choose-start.svg" alt="%s" style="max-width:100%%;height:auto"></p>',
                          gsub('"', "'", start[[1]]$desc)), "")
}
for (ch in Filter(function(ch) !identical(ch$id, "start"), tree$charts)) {
  kp <- keyed_paths(ch$root)
  links <- list()
  for (lk in ch$links %||% list()) links[[lk[[2]]]] <- paste(c(kp[[lk[[1]]]][-1], "with", lk[[3]]), collapse = " ")
  ps <- paths_of(ch$root, links = links)
  page <- c(page, sprintf("## %s", chart_q[[ch$id]] %||% ch$title), "",
    sprintf('<p><img src="../../../docs/methods/choose-%s.svg" alt="%s" style="max-width:100%%;height:auto"></p>', ch$id, gsub('"', "'", ch$desc)), "",
    "| Your answers | Test |", "|---|---|",
    vapply(ps, function(p) sprintf("| %s | %s |", paste(p$path[-1], collapse = " \u2192 "), link_to(p$id, "label")), ""), "")
}
page_faq <- list(
  list(q = "Which test compares 2 groups?", a = "An independent t test suits a roughly normal scale score with at least 30 per group. A smaller group or an ordinal answer calls for the Mann-Whitney U test. For the same people measured twice, use the paired t test or the Wilcoxon signed-rank test."),
  list(q = "Can I use a t test on Likert items?", a = "A single Likert item is ordinal, so plan a rank test such as Mann-Whitney U. A mean of 3 or more Likert items is usually roughly normal and suits a t test."),
  list(q = "Pearson or Spearman correlation?", a = "Pearson's r suits a straight-line relationship between roughly normal scale scores. Spearman's rho suits ordinal answers, a curve or outliers. surveyframe reports rho beside r and says when they differ by more than .10."),
  list(q = "What happens if the assumptions fail?", a = "surveyframe checks them when the responses arrive and names any that fail. If the plan declared an alternative before the data, that test is reported instead, with the planned result beside it."))
page <- c(page, "## FAQ", "", faq_md(page_faq),
  "```{=html}", '<script type="application/ld+json">',
  sprintf('{"@context":"https://schema.org","@type":"FAQPage","mainEntity":[%s]}',
          paste(vapply(page_faq, function(f) sprintf('{"@type":"Question","name":"%s","acceptedAnswer":{"@type":"Answer","text":"%s"}}', esc_json(f$q), esc_json(f$a)), ""), collapse = ",")),
  "</script>", "```")
page <- gsub("\\]\\(([a-z0-9-]+)\\.html\\)", "](../../tests/\\1.html)", page)
writeLines(enc2utf8(page), file.path("vignettes", "articles", "docs", "methods", "choose-a-method.Rmd"), useBytes = TRUE)
cat("Wrote the Choose a method page\n")
