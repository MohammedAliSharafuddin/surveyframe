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
# is left out, and an arrow's label (Yes, n >= 30) comes before its box.
walk <- function(node, path, chart) {
  here <- if (identical(node$k, "ask")) path else c(path, node$el, node$t)
  if (identical(node$k, "run")) {
    if (is.null(leaves[[node$id]])) {
      leaves[[node$id]] <<- list(id = node$id, slug = node$slug, label = node$t, chart = chart,
                                 path = path, el = node$el, siblings = character(0), next_ids = character(0))
    }
    for (ch in node$c %||% list()) if (identical(ch$k, "run")) leaves[[node$id]]$next_ids <<- c(leaves[[node$id]]$next_ids, ch$id)
  }
  kids <- node$c %||% list()
  runs <- Filter(function(x) identical(x$k, "run"), kids)
  for (ch in kids) walk(ch, here, chart)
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
  c(res, list(.demo = db$demo, .block = db$block))
}

md_table <- function(df, max_rows = 8) {
  if (!is.data.frame(df) || !nrow(df)) return(character(0))
  df <- utils::head(df, max_rows)
  df[] <- lapply(df, function(x) gsub("\\|", "/", format(x)))
  c(paste0("| ", paste(names(df), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |")))
}
link_to <- function(id) {
  l <- leaves[[id]]
  if (is.null(l)) return(sframe_method_label(id))
  sprintf("[%s](%s.html)", l$label, l$slug)
}
block_code <- function(b) {
  roles <- vapply(names(b$roles), function(r) sprintf("%s = %s", r, paste(deparse(b$roles[[r]]), collapse = "")), "")
  c("```r", "sframe_plan(instrument) <- list(list(",
    sprintf('  id = "%s",', b$id),
    sprintf("  research_question = %s,", deparse(b$research_question %||% "")),
    sprintf('  method = "%s",', b$method %||% b$test),
    sprintf("  roles = list(%s)", paste(roles, collapse = ", ")),
    "))", "results <- run_analysis_plan(responses, instrument)", "```")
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

for (id in names(leaves)) {
  l <- leaves[[id]]
  label <- l$label
  chart_path <- paste(c(l$path, l$el, label), collapse = " \u2192 ")
  res <- run_demo(id)
  alt <- unname(sframe_assumption_alternatives[id])
  size <- tryCatch(sframe_sample_size_for_method(id), error = function(e) NULL)
  small <- sframe_result_small_sample_advisory(list(test = id, n = 20))
  shot <- file.path("pkgdown", "assets", "docs", "methods", paste0(id, ".png"))
  when <- sprintf("Use the %s when your research question and data follow this path on the method chooser: %s.", label, chart_path)

  has_apa <- !is.null(res$apa) && length(res$apa) == 1 && !is.na(res$apa) && nzchar(trimws(res$apa))
  apa1 <- if (has_apa) sub("[.]+$", "", sub("\\s*\\(demonstration data\\)", "", res$apa)) else ""
  faq <- list(
    list(q = sprintf("When do I use the %s?", label), a = when),
    if (!is.na(alt)) list(q = sprintf("What if the assumptions of the %s are not met?", label),
                          a = sprintf("surveyframe checks them when the responses arrive and names any that fail. Declare %s as the alternative before the data, and it is reported instead, with the planned %s beside it.",
                                      leaves[[alt]]$label %||% sframe_method_label(alt), label)),
    if (isTRUE(size$supported)) list(q = sprintf("How many respondents does the %s need?", label), a = size$message),
    if (has_apa) list(q = sprintf("How do I report the %s?", label),
                      a = sprintf("In APA 7 style, for example: %s.", apa_plain(apa1)),
                      a_md = sprintf("In APA 7 style, for example: %s.", apa_md(apa1)))
  )
  faq <- Filter(Negate(is.null), faq)

  rmd <- c("---",
    sprintf('title: "%s"', label),
    sprintf('description: "%s"', esc_json(sprintf("When to use the %s in survey research, how to plan it in SurveyStudio or R, sample size, assumptions and reporting.", label))),
    "---", "",
    sprintf("[Documentation](../docs.html) / [Choose a method](../docs/methods/choose-a-method.html) / %s", label), "",
    sprintf("**When do I use the %s?** %s", label, when), "",
    "## Is it the right test?", "",
    sprintf("Check the path on the [chart for %s](../docs/methods/choose-a-method.html).", tolower(l$chart$title)),
    if (length(l$siblings)) sprintf("Alternatives on the same branch: %s.", paste(vapply(l$siblings, link_to, ""), collapse = ", ")),
    if (length(l$next_ids)) sprintf("It extends to %s.", paste(vapply(l$next_ids, link_to, ""), collapse = ", ")), "",
    "## How do I plan it?", "",
    "In SurveyStudio, open **Plan** on the Design screen, add a research question and use **Help me choose a method**, or pick the method from the list. Then set each role to its question.", "",
    if (file.exists(shot)) c(sprintf("![SurveyStudio's Plan dialog with the %s planned.](../../docs/methods/%s.png){width=90%%}", label, id), ""),
    if (!is.null(res)) c("In R, the same plan:", "", block_code(res$.block), ""),
    "## How many respondents do I need?", "",
    if (isTRUE(size$supported)) size$message else size$message %||% "No sample-size calculation is built in for this method.", "",
    "## What if the assumptions fail?", "",
    if (!is.na(alt)) sprintf("surveyframe checks the %s's assumptions when the responses arrive and names any that fail in the result. A plan can declare the alternative before the data, %s, which is then reported instead, with the planned result beside it.",
                             label, link_to(alt))
    else "surveyframe reports the result with its advisory. The result's notes name each assumption it checked.", "",
    if (!is.null(small)) c("## What if my sample is small?", "", small, ""),
    if (!is.null(res)) c("## How do I read and report it?", "",
                         if (has_apa) c(sprintf("From the `%s` demo, in APA 7 style:", res$.demo), "", sprintf("> %s", apa_md(res$apa)), "")
                         else c(sprintf("From the `%s` demo:", res$.demo), ""),
                         md_table(res$table), "",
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
            esc_json(label), esc_json(when)),
    "</script>",
    "```")
  writeLines(enc2utf8(rmd), file.path(out_dir, paste0(l$slug, ".Rmd")), useBytes = TRUE)
}
cat("Wrote", length(leaves), "test pages to", out_dir, "\n")

# The Choose a method page: the question, answered first, then each chart as a
# question with its picture and its paths in words, each linking to its test
# page, so search engines and answer engines can read what the pictures show.
chart_q <- c(difference = "Which test compares groups or conditions?",
             relationship = "Which test measures a relationship?",
             prediction = "Which model predicts an outcome?",
             measurement = "How do I check a scale or a measurement model?",
             describe = "How do I describe the data first?",
             weights = "How do I weight decision criteria?",
             rank = "How do I rank alternatives?",
             text = "How do I analyse open answers?")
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
    vapply(ps, function(p) sprintf("| %s | %s |", paste(p$path[-1], collapse = " \u2192 "), link_to(p$id)), ""), "")
}
page_faq <- list(
  list(q = "Which test compares 2 groups?", a = "An independent t test suits a roughly normal scale score with at least 30 per group. A smaller group or an ordinal answer calls for the Mann-Whitney U test. For the same people measured twice, use the paired t test or the Wilcoxon signed-rank test."),
  list(q = "Can I use a t test on Likert items?", a = "A single Likert item is ordinal, so plan a rank test such as Mann-Whitney U. A mean of several Likert items is usually roughly normal and suits a t test."),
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
