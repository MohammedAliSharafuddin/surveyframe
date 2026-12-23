# R/registration_layout.R
#
# The registration answers as a typeset document. sframe_registration_doc()
# builds it once from the instrument, the answers and the registry profile:
# a cover table, a box of the questions the registry's own form answers with
# a list, and each question with the registry's prompt under it. The
# questionnaire, the indices, the models and the inference criteria are
# tables, and the hypotheses a list under each research question. The HTML
# and the Markdown writers below lay out the same document, and Word and PDF
# are rendered from the Markdown by Quarto.

# A paragraph part: text, with an optional lead label set in the sans face.
sframe_rd_p <- function(text, lead = NULL) list(type = "p", text = text, lead = lead)

# A named entry of a declaration, or "" when the block does not declare it.
sframe_decl_get <- function(d, name) if (name %in% names(d)) as.character(d[[name]])[1] else ""

sframe_registration_doc <- function(instrument, ans, prof) {
  refs <- sframe_reference_index(instrument, NULL)
  for (k in c("r_core", "surveyframe")) refs[[k]] <- refs[[k]] %||% sframe_builtin_reference(k)
  cite <- function(x) sframe_html_unescape(sframe_resolve_citations(x, refs))
  concepts <- sframe_registration_concepts(instrument)
  meta <- instrument$meta %||% list()
  items <- Filter(function(it) !(it$type %in% c("section_break", "text_block")), instrument$items %||% list())
  ids <- vapply(items, function(it) it$id, character(1))
  item_lab <- stats::setNames(vapply(items, function(it) it$label %||% it$id, character(1)), ids)
  scales <- instrument$scales %||% list()
  scale_lab <- stats::setNames(vapply(scales, function(s) s$label %||% s$id, character(1)),
                               vapply(scales, function(s) s$id, character(1)))
  var_words <- function(v) {
    v <- as.character(unlist(v))
    ifelse(v %in% names(scale_lab), paste0(scale_lab[v], " (", v, ")"),
           ifelse(v %in% names(item_lab) & item_lab[v] != v,
                  paste0(sub("\\?$", "", item_lab[v]), " (", v, ")"), v))
  }
  plan <- instrument$analysis_plan %||% list()
  plan_lab <- sframe_plan_labels(plan)

  # Rating scales are named once in a note under the questionnaire table.
  notes <- character(0)
  options_words <- function(it) {
    cs <- it$choice_set %||% ""
    ch <- Filter(function(c) identical(c$id, cs), instrument$choices %||% list())
    if (!nzchar(cs) || !length(ch)) return("")
    lab <- as.character(unlist(ch[[1]]$labels))
    if (identical(it$type, "likert") && length(lab) > 3) {
      if (!cs %in% names(notes)) {
        notes[[cs]] <<- paste(paste(seq_along(lab), lab), collapse = ", ")
      }
      paste0("1 to ", length(lab), " (", letters[match(cs, names(notes))], ")")
    } else paste(lab, collapse = ", ")
  }

  rich <- list(
    measured_variables = function() {
      if (!length(items)) return(list(sframe_rd_p(concepts$measured_variables)))
      df <- data.frame(
        ID = ids, Question = unname(item_lab),
        Type = vapply(items, function(it) tolower(sframe_type_words[[it$type]] %||% it$type), character(1)),
        `Response options` = vapply(items, options_words, character(1)),
        check.names = FALSE, stringsAsFactors = FALSE)
      list(list(type = "table", class = "items", df = df,
                note = if (length(notes)) paste0("(", letters[seq_along(notes)], ") ", notes, ".")))
    },
    indices = function() {
      if (!length(scales)) return(list())
      df <- data.frame(
        Scale = vapply(scales, function(s) paste0(s$label %||% s$id, " (", s$id, ")"), character(1)),
        Items = vapply(scales, function(s) paste(unlist(s$items), collapse = ", "), character(1)),
        Reversed = vapply(scales, function(s) {
          r <- unlist(s$reverse_items %||% character(0)); if (length(r)) paste(r, collapse = ", ") else "none"
        }, character(1)),
        Score = vapply(scales, function(s) if (identical(s$method, "sum")) "sum" else "mean", character(1)),
        `Missing answers` = vapply(scales, function(s) {
          k <- s$min_valid %||% length(s$items); n <- length(s$items)
          if (k >= n) sframe_all_items_words(n) else paste("at least", k, "of", n)
        }, character(1)),
        check.names = FALSE, stringsAsFactors = FALSE)
      if (all(df$Reversed == "none")) df$Reversed <- NULL
      list(list(type = "table", class = "indices", df = df))
    },
    hypotheses = function() {
      rq <- which(!startsWith(plan_lab, "Check"))
      if (!length(rq)) return(list(sframe_rd_p(sframe_registration_missing("hypotheses"))))
      lapply(rq, function(i) {
        b <- plan[[i]]
        d <- sframe_plan_declaration(b)
        h1 <- as.character(sframe_decl_get(d, "Alternative hypothesis (H1)"))
        h1 <- trimws(strsplit(h1, "(?<=\\.)\\s+(?=H[0-9]+[a-z]?:)", perl = TRUE)[[1]])
        hs <- list()
        if (nzchar(sframe_decl_get(d, "Null hypothesis (H0)"))) hs <- list(c("H0", cite(sframe_decl_get(d, "Null hypothesis (H0)"))))
        for (h in h1[nzchar(h1)]) {
          k <- if (grepl("^H[0-9]+[a-z]?:", h)) sub(":.*", "", h) else "H1"
          hs[[length(hs) + 1L]] <- c(k, cite(sub("^H[0-9]+[a-z]?:\\s*", "", h)))
        }
        list(type = "rq", label = plan_lab[i],
             text = cite(sframe_plan_question(b$research_question %||% "", plan_lab[i])),
             hyps = hs)
      })
    },
    models = function() {
      if (!length(plan) && !length(instrument$models)) return(list(sframe_rd_p(concepts$models)))
      out <- list()
      if (length(plan)) {
        df <- data.frame(
          ` ` = plan_lab,
          Test = vapply(plan, sframe_block_method_words, character(1)),
          Variables = vapply(plan, function(b) {
            r <- Filter(length, sframe_analysis_roles(b))
            paste(vapply(names(r), function(n) paste0(gsub("_", " ", n), ": ",
                                                      paste(var_words(r[[n]]), collapse = ", ")),
                         character(1)), collapse = "\n")
          }, character(1)),
          check.names = FALSE, stringsAsFactors = FALSE)
        out <- list(list(type = "table", class = "models", df = df))
        # A declared alternative and the rule that switches to it.
        for (i in seq_along(plan)) {
          fallback <- sframe_block_fallback_words(plan[[i]])
          if (nzchar(fallback)) out[[length(out) + 1L]] <- sframe_rd_p(fallback, lead = plan_lab[i])
        }
      }
      for (md in instrument$models %||% list()) {
        out[[length(out) + 1L]] <- sframe_rd_p(sframe_model_words(md), lead = "Model")
      }
      out
    },
    inference = function() {
      if (!length(plan)) return(list(sframe_rd_p(sframe_registration_missing("inference"))))
      rule <- vapply(plan, function(b) {
        r <- sframe_written_text(b$decision_rule)
        if (!nzchar(r)) r <- sframe_decl_get(sframe_plan_declaration(b), "Planned decision rule")
        a <- b$options$alpha
        if (sframe_method_uses_alpha(sframe_analysis_method(b)) && !grepl("alpha", r, ignore.case = TRUE)) {
          r <- paste0("alpha = ", if (is.numeric(a) && length(a) == 1) sub("^0\\.", ".", format(a)) else ".05",
                      if (nzchar(r)) ". " else ".", r)
        }
        cite(r)
      }, character(1))
      keep <- nzchar(rule)
      if (!any(keep)) return(list(sframe_rd_p(sframe_registration_missing("inference"))))
      list(list(type = "table", class = "infer",
                df = data.frame(` ` = plan_lab[keep], `Decision rule` = rule[keep],
                                check.names = FALSE, stringsAsFactors = FALSE)))
    })

  lead_strip <- function(s) sub("^The questionnaire says:\\s*", "", s)
  number <- isTRUE(prof$number_questions)
  qnum <- function(i) if (number) paste0("Q", i) else ""
  is_form <- function(q) isTRUE(q$choose) || grepl("Chosen on the form", q$hint %||% "", fixed = TRUE)
  optional <- function(title) grepl("(optional)", title, fixed = TRUE)
  clean_title <- function(title) sub("\\s*\\(optional\\)$", "", title)

  form <- list()
  sections <- list()
  for (i in seq_along(prof$questions)) {
    q <- prof$questions[[i]]
    if (is_form(q)) {
      said <- if (isTRUE(q$choose)) lead_strip(ans$answer[i]) else ""
      form[[length(form) + 1L]] <- list(
        n = qnum(i), title = clean_title(q$title),
        pick = q$pick %||% sub("^Optional\\.\\s*", "", q$hint %||% "Chosen on the form."),
        said = if (nzchar(said)) cite(said) else "")
      next
    }
    # The title heads the cover table.
    if (identical(q$answer, list("title")) || identical(unlist(q$answer), "title")) next
    keys <- unlist(q$answer %||% list())
    filled <- Filter(function(k) length(concepts[[k]]) && any(nzchar(concepts[[k]])), keys)
    parts <- list()
    if (!length(keys)) {
      parts <- list(list(type = "empty", text = sub("^Optional\\.\\s*", "", q$hint %||% "Optional.")))
    } else if (!length(filled)) {
      parts <- list(list(type = "empty", text = sframe_registration_missing(keys[1])))
    } else {
      for (k in filled) {
        if (!is.null(rich[[k]])) {
          parts <- c(parts, rich[[k]]())
        } else {
          lead <- if (length(filled) > 1) sframe_registration_concept_label(k)
          paras <- as.character(concepts[[k]])
          paras <- paras[nzchar(paras)]
          for (j in seq_along(paras)) {
            parts[[length(parts) + 1L]] <- sframe_rd_p(cite(paras[j]), if (j == 1) lead)
          }
        }
      }
    }
    sec <- q$section %||% ""
    if (!length(sections) || !identical(sections[[length(sections)]]$title, sec)) {
      sections[[length(sections) + 1L]] <- list(title = sec, questions = list())
    }
    s <- length(sections)
    sections[[s]]$questions[[length(sections[[s]]$questions) + 1L]] <- list(
      n = qnum(i), title = clean_title(q$title), optional = optional(q$title),
      asks = q$asks %||% "", parts = parts)
  }

  # References: the citation keys in the answers, the plain-text citations
  # such as "(Davis, 1989)" that match a reference, surveyframe and R.
  text <- paste(c(ans$answer, unlist(concepts)), collapse = " ")
  keys <- unique(c("surveyframe", "r_core", unlist(regmatches(
    text, gregexpr("(?<=@)[A-Za-z0-9_][A-Za-z0-9_:.#$%&+?<>~/-]*[A-Za-z0-9_]|(?<=@)[A-Za-z0-9_]", text, perl = TRUE)))))
  keys <- intersect(keys, names(refs))
  plain <- cite(text)
  typed <- Filter(function(k) {
    t <- gsub("^\\(|\\)$", "", cite(paste0("[@", k, "]")))
    nzchar(t) && !startsWith(t, "@") && !startsWith(t, "[") && grepl(t, plain, fixed = TRUE)
  }, setdiff(names(refs), keys))
  keys <- c(keys, typed)
  ref_html <- vapply(refs[keys], function(r) sframe_format_reference_html(r) %||% "", character(1))
  ref_md <- vapply(ref_html, sframe_html_to_md, character(1))
  keep <- nzchar(ref_md) & !duplicated(ref_md)
  ord <- order(tolower(ref_md[keep]))

  long_date <- function(d) {
    d <- tryCatch(as.Date(d), error = function(e) NA)
    if (is.na(d)) "" else paste(as.integer(format(d, "%d")), format(d, "%B %Y"))
  }
  registry <- paste0(prof$name, ", ", prof$url, ".")
  if (!is.null(prof$template_doi) || !identical(prof$url, "https://surveyframe.org")) {
    registry <- paste0(registry, " Questions checked against the live form on ", long_date(prof$checked),
                       if (nzchar(prof$version %||% "")) paste0(", ", prof$version), ".")
  }
  list(
    title = paste0(prof$name, " answers"),
    study = meta$title %||% "Untitled",
    cover = list(
      Study = meta$title %||% "Untitled",
      Authors = sframe_author_lines(meta$authors),
      Questionnaire = paste0("Version ", meta$version %||% "", ", the attached .sframe file"),
      `SHA-256` = sframe_hash_value(instrument),
      Registry = registry,
      Prepared = cite(paste0(
        sframe_written_by(meta$authors, "These answers", "were"),
        " using surveyframe [@surveyframe] in R [@r_core] from the questionnaire file, version ",
        meta$version %||% "", ", on ", long_date(Sys.Date()), "."))),
    form = form, sections = sections,
    refs_md = unname(ref_md[keep][ord]), refs_html = unname(ref_html[keep][ord]))
}

# The registration document's own type, laid over the A4 page rules.
sframe_registration_css <- paste(
  "html { font-size: 10.5pt; }",
  "body { font-family: Charter, 'Charis SIL', 'Bitstream Charter', Cambria, Georgia, serif; color: #1f2328;",
  "  line-height: 1.45; max-width: 44rem; margin: 2rem auto; padding: 0 1rem; font-variant-numeric: lining-nums; }",
  "h1, h2, h3, th, .sf-qn, .sf-asks, .sf-opt, .sf-form, .sf-lead, .sf-rq-n, .sf-h, .sf-subtitle, table.sf-cover th {",
  "  font-family: Inter, system-ui, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif; }",
  "h1 { font-size: 20pt; font-weight: 700; line-height: 1.2; margin: 0 0 0.2rem; }",
  ".sf-subtitle { color: #4b5563; font-size: 11pt; margin: 0 0 1.2rem; }",
  "h2 { font-size: 13pt; font-weight: 650; margin: 1.8rem 0 0.6rem; padding-bottom: 0.25rem; border-bottom: 1.5px solid #1f2328; }",
  "h3 { font-size: 10.5pt; font-weight: 600; margin: 0 0 0.1rem; }",
  ".sf-q { margin: 0 0 1.1rem; break-inside: avoid-page; }",
  ".sf-qn { display: inline-block; min-width: 2.4rem; color: #0e7c7a; font-weight: 600; }",
  ".sf-opt { font-size: 7.5pt; font-weight: 500; text-transform: uppercase; letter-spacing: 0.05em; color: #6b7280;",
  "  border: 1px solid #d1d5db; border-radius: 3px; padding: 0 0.3em; margin-left: 0.4em; vertical-align: 1px; }",
  ".sf-asks { font-size: 8.5pt; line-height: 1.35; color: #6b7280; font-style: italic; margin: 0 0 0.35rem 2.4rem; }",
  ".sf-q > p, .sf-q > table, .sf-q > div { margin-left: 2.4rem; }",
  "p { margin: 0 0 0.45rem; }",
  ".sf-empty { color: #6b7280; font-style: italic; }",
  ".sf-lead { font-weight: 600; font-size: 9pt; margin-right: 0.3em; }",
  "table.sf-t { border-collapse: collapse; width: calc(100% - 2.4rem); font-size: 9pt; margin: 0.3rem 0 0.6rem; }",
  "table.sf-t th { text-align: start; font-weight: 600; font-size: 8pt; color: #374151; border-top: 1.5px solid #1f2328;",
  "  border-bottom: 1px solid #1f2328; padding: 0.3rem 0.5rem 0.3rem 0; }",
  "table.sf-t td { vertical-align: top; padding: 0.3rem 0.5rem 0.3rem 0; border-bottom: 0.5px solid #e5e7eb; }",
  "table.sf-t tbody tr:last-child td { border-bottom: 1.5px solid #1f2328; }",
  "table.sf-t tr { break-inside: avoid; }",
  "table.items td:first-child, table.items td:nth-child(3), table.items td:nth-child(4) { white-space: nowrap; }",
  "table.items td:nth-child(3), table.items td:nth-child(4) { color: #4b5563; }",
  "table.models td:first-child, table.infer td:first-child { white-space: nowrap; width: 4.5em; font-weight: 700; }",
  ".sf-tnote { font-size: 8.5pt; color: #4b5563; margin-top: -0.3rem; }",
  "code { font-family: 'DejaVu Sans Mono', Menlo, Consolas, monospace; font-size: 8pt; }",
  "table.sf-cover { border-collapse: collapse; width: 100%; font-size: 9.5pt; margin: 0 0 1.4rem; }",
  "table.sf-cover th { width: 7.5rem; text-align: start; vertical-align: top; font-weight: 600; font-size: 8.5pt; color: #4b5563;",
  "  padding: 0.35rem 0.8rem 0.35rem 0; border-bottom: 0.5px solid #e5e7eb; }",
  "table.sf-cover td { padding: 0.35rem 0; border-bottom: 0.5px solid #e5e7eb; }",
  "table.sf-cover tr:first-child > * { border-top: 1.5px solid #1f2328; }",
  "table.sf-cover tr:last-child > * { border-bottom: 1.5px solid #1f2328; }",
  "code.sf-hash { word-break: break-all; }",
  ".sf-form { background: #f3f7f7; border: 1px solid #c7dede; border-radius: 6px; padding: 0.8rem 1rem 0.4rem;",
  "  margin: 0 0 1.2rem; break-inside: avoid; font-size: 9pt; }",
  ".sf-form h2 { font-size: 11pt; border: none; margin: 0 0 0.2rem; padding: 0; }",
  ".sf-form > p { color: #4b5563; margin: 0 0 0.6rem; }",
  ".sf-form dt { font-weight: 600; margin-top: 0.35rem; }",
  ".sf-form dd { margin: 0.05rem 0 0 2.4rem; font-family: Charter, 'Charis SIL', 'Bitstream Charter', Cambria, Georgia, serif; font-size: 9.5pt; }",
  ".sf-said { color: #4b5563; }",
  ".sf-rq { margin: 0 0 0.7rem; }",
  ".sf-rq-q { font-weight: 600; margin-bottom: 0.2rem; }",
  ".sf-rq-n { color: #0e7c7a; margin-right: 0.5em; }",
  "ul.sf-hyp { list-style: none; padding: 0; margin: 0 0 0 2.4rem; }",
  "ul.sf-hyp li { display: grid; grid-template-columns: 2.6em 1fr; margin: 0 0 0.2rem; }",
  ".sf-h { font-weight: 600; font-size: 9pt; color: #374151; padding-top: 1px; }",
  ".references .csl-entry { padding-left: 2em; text-indent: -2em; font-size: 9.5pt; margin: 0 0 0.35rem; }",
  "@media screen and (max-width: 40rem) {",
  "  .sf-q > p, .sf-q > table, .sf-q > div, .sf-asks, ul.sf-hyp { margin-left: 0; }",
  "  table.sf-t { width: 100%; display: block; overflow-x: auto; }",
  "  table.items td:nth-child(2) { min-width: 12rem; } }",
  sep = "\n")

sframe_registration_html <- function(doc, instrument) {
  e <- function(x) unname(htmltools_escape_each(as.character(x)))
  e1 <- function(x) paste(e(x), collapse = "<br>")
  table <- function(p) {
    df <- p$df
    head <- paste0("<tr>", paste0("<th>", e(names(df)), "</th>", collapse = ""), "</tr>")
    body <- vapply(seq_len(nrow(df)), function(r) {
      cells <- vapply(seq_along(df), function(c) {
        v <- e(df[[c]][r])
        if (identical(names(df)[c], "ID")) v <- paste0("<code>", v, "</code>")
        gsub("\n", "<br>", v, fixed = TRUE)
      }, character(1))
      paste0("<tr>", paste0("<td>", cells, "</td>", collapse = ""), "</tr>")
    }, character(1))
    paste0("<table class=\"sf-t ", p$class %||% "", "\"><thead>", head, "</thead><tbody>",
           paste(body, collapse = ""), "</tbody></table>",
           if (length(p$note)) paste0("<p class=\"sf-tnote\">", e1(p$note), "</p>") else "")
  }
  part <- function(p) switch(p$type,
    p = paste0("<p>", if (length(p$lead)) paste0("<span class=\"sf-lead\">", e(p$lead), "</span>"), e(p$text), "</p>"),
    empty = paste0("<p class=\"sf-empty\">", e(p$text), "</p>"),
    table = table(p),
    rq = paste0("<div class=\"sf-rq\"><p class=\"sf-rq-q\"><span class=\"sf-rq-n\">", e(p$label), "</span>",
                e(p$text), "</p><ul class=\"sf-hyp\">",
                paste0(vapply(p$hyps, function(h) paste0("<li><span class=\"sf-h\">", e(h[1]), "</span><span>",
                                                         e(h[2]), "</span></li>"), character(1)), collapse = ""),
                "</ul></div>"))
  cover <- vapply(names(doc$cover), function(k) {
    v <- if (identical(k, "SHA-256")) paste0("<code class=\"sf-hash\">", e(doc$cover[[k]]), "</code>") else e1(doc$cover[[k]])
    paste0("<tr><th>", e(k), "</th><td>", v, "</td></tr>")
  }, character(1))
  form <- if (length(doc$form)) paste0(
    "<aside class=\"sf-form\"><h2>Choose these on the registry's form</h2>",
    "<p>The form answers these questions from its own lists. Pick the option that fits.</p><dl>",
    paste(vapply(doc$form, function(f) paste0(
      "<dt>", if (nzchar(f$n)) paste0("<span class=\"sf-qn\">", e(f$n), "</span>"), e(f$title), "</dt><dd>",
      e(f$pick), if (nzchar(f$said)) paste0(" <span class=\"sf-said\">The questionnaire says: ", e(f$said), "</span>"),
      "</dd>"), character(1)), collapse = ""), "</dl></aside>") else ""
  body <- unlist(lapply(doc$sections, function(s) c(
    if (nzchar(s$title)) paste0("<h2>", e(s$title), "</h2>"),
    vapply(s$questions, function(q) paste0(
      "<section class=\"sf-q\"><h3>", if (nzchar(q$n)) paste0("<span class=\"sf-qn\">", e(q$n), "</span>"),
      e(q$title), if (isTRUE(q$optional)) "<span class=\"sf-opt\">optional</span>", "</h3>",
      if (nzchar(q$asks)) paste0("<p class=\"sf-asks\">", e(q$asks), "</p>"),
      paste(vapply(q$parts, part, character(1)), collapse = ""), "</section>"), character(1)))))
  c("<!doctype html>", "<html lang=\"en\"><head><meta charset=\"utf-8\">",
    "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">",
    sprintf("<title>%s: %s</title>", e(doc$title), e(doc$study)),
    "<style>", sframe_print_css(doc$study, sframe_short_hash(instrument)), sframe_registration_css, "</style>",
    "</head><body>", sframe_print_link,
    sprintf("<h1>%s</h1>", e(doc$title)), sprintf("<p class=\"sf-subtitle\">%s</p>", e(doc$study)),
    paste0("<table class=\"sf-cover\"><tbody>", paste(cover, collapse = ""), "</tbody></table>"),
    form, body,
    "<h2>References</h2>",
    sprintf("<div class=\"references\">%s</div>",
            paste(sprintf("<div class=\"csl-entry\">%s</div>", doc$refs_html), collapse = "\n")),
    sframe_print_fit_script, "</body></html>")
}

sframe_registration_md <- function(doc) {
  m <- sframe_md_escape
  table <- function(p) {
    df <- p$df
    df[] <- lapply(df, function(v) gsub("\n", "; ", v, fixed = TRUE))
    # Column widths in proportion to their longest entry, so Pandoc gives
    # the question text room where it would split every column evenly.
    w <- vapply(seq_along(df), function(j) min(60L, max(10L, nchar(c(names(df)[j], df[[j]])) + 4L)), integer(1))
    tab <- sframe_md_pipe_table(df)
    tab[2] <- paste0("|", paste(strrep("-", w), collapse = "|"), "|")
    c(tab, "", if (length(p$note)) c(paste0("*", m(p$note), "*"), ""))
  }
  part <- function(p) switch(p$type,
    p = c(paste0(if (length(p$lead)) paste0("**", m(p$lead), ":** "), m(p$text)), ""),
    empty = c(paste0("*", m(p$text), "*"), ""),
    table = table(p),
    rq = c(paste0("**", m(p$label), ": ", m(p$text), "**"), "",
           vapply(p$hyps, function(h) paste0("- **", m(h[1]), ":** ", m(h[2])), character(1)), ""))
  cover <- unlist(lapply(names(doc$cover), function(k) {
    v <- doc$cover[[k]]
    v <- if (identical(k, "SHA-256")) paste0("`", v, "`") else paste(m(v), collapse = "; ")
    c(paste0("**", m(k), ":** ", v), "")
  }))
  form <- if (length(doc$form)) c("## Choose these on the registry's form", "",
    "The form answers these questions from its own lists. Pick the option that fits.", "",
    vapply(doc$form, function(f) paste0(
      "- **", trimws(paste(f$n, m(f$title))), ":** ", m(f$pick),
      if (nzchar(f$said)) paste0(" The questionnaire says: ", m(f$said))), character(1)), "")
  body <- unlist(lapply(doc$sections, function(s) c(
    if (nzchar(s$title)) c(paste("##", m(s$title)), ""),
    unlist(lapply(s$questions, function(q) c(
      paste0("### ", trimws(paste(q$n, m(q$title))), if (isTRUE(q$optional)) " (optional)"), "",
      if (nzchar(q$asks)) c(paste0("*", m(q$asks), "*"), ""),
      unlist(lapply(q$parts, part))))))))
  c(paste0("# ", m(doc$title)), "", paste0("*", m(doc$study), "*"), "", cover, form, body,
    "## References", "", paste0("- ", doc$refs_md), "")
}
