# R/table_spec.R
#
# One table spec and 3 renderers. A result table is formatted once, by
# sframe_apa_cells(), which attaches the spec: each column's kind, heading,
# alignment and spanning group, the rows set in under the row above, the
# footnote marks and the notes. The HTML, Typst and Markdown renderers here
# read that spec, so a table shows the same numbers, headings and notes in
# every report format, SurveyStudio and render_results().
#
# A result declares what a heading cannot tell through the table's
# "sframe_format" attribute (see sframe_table_decl()):
#   digits     decimals for every number column
#   digits_by  decimals for named columns, c(estimate = 3)
#   bounded, unbounded  columns that can or cannot exceed 1
#   kinds      a kind for named columns: "p", "bounded", "count", "number"
#              or "text"
#   verbatim   headings kept as typed
#   groups     spanning headings, list("95% CI" = c("ci_low", "ci_high"))
#   indent     an integer for each row, 1 sets the row in under the one above
#   marks      footnote marks, data.frame(row, col, mark)
#   notes      list(general, specific = c(a = "..."), probability)
#   labels     headings for named columns, as HTML

# Declares a table's layout on a raw result table. Fields given replace
# those already declared, and the rest are kept.
sframe_table_decl <- function(x, ...) {
  if (!is.data.frame(x)) return(x)
  decl <- attr(x, "sframe_format") %||% list()
  new <- list(...)
  for (k in names(new)) decl[[k]] <- new[[k]]
  attr(x, "sframe_format") <- decl
  x
}

# The figure space (U+2007) is as wide as a digit and the punctuation space
# (U+2008) as wide as a full stop, in a font with tabular figures, so padding
# with them lines decimals up in every format.
.sframe_figure_space <- "\u2007"
.sframe_point_space <- "\u2008"

# A right-aligned column's cells padded on the right so their decimal points
# line up: "12" beside "3.45" becomes "12" with a point space and 2 figure
# spaces. A column whose cells already share 1 number of decimals is left as
# it is, as is a column holding text.
sframe_decimal_align <- function(v) {
  v <- as.character(v)
  v[is.na(v)] <- ""
  num <- grepl("^[<>=]?\\s*[-\u2212]?[0-9]*\\.?[0-9]+$", v)
  if (!any(num)) return(v)
  frac <- ifelse(grepl(".", v, fixed = TRUE), nchar(sub("^[^.]*\\.", "", v)), -1L)
  frac[!num] <- NA_integer_
  if (length(unique(frac[num])) < 2L) return(v)
  width <- max(frac[num])
  pad <- ifelse(frac < 0, paste0(.sframe_point_space, strrep(.sframe_figure_space, width)),
                strrep(.sframe_figure_space, pmax(0L, width - frac)))
  ifelse(num, paste0(v, pad), v)
}

# The formatted cells of a table and its spec, from a data frame with or
# without the spec sframe_apa_cells() attaches. A table with no spec keeps
# its values as they print, so nothing is rounded here that a caller left
# unrounded.
sframe_tbl_parts <- function(x, conf_level = 0.95) {
  spec <- attr(x, "sframe_table_spec")
  if (!is.null(spec) && nrow(spec$columns) != ncol(x)) spec <- NULL
  if (is.null(spec)) {
    spec <- sframe_table_spec(x, conf_level)
    x[] <- lapply(x, function(v) {
      s <- if (is.numeric(v)) format(v, trim = TRUE, digits = getOption("digits")) else as.character(v)
      s[is.na(v) | s == "NA"] <- ""
      s
    })
  }
  cells <- as.data.frame(lapply(x, function(v) {
    v <- as.character(v)
    v[is.na(v)] <- ""
    v
  }), stringsAsFactors = FALSE, check.names = FALSE)
  names(cells) <- names(x)
  n <- nrow(cells)
  indent <- spec$indent
  if (length(indent) != n) indent <- integer(n)
  list(cells = cells, columns = spec$columns, indent = as.integer(indent),
       marks = spec$marks, notes = spec$notes %||% list(), note = spec$note)
}

# The notes under a table, in the order APA 7 sets them: the general note
# (the caller's, then the abbreviations), specific notes by mark, then the
# probability note.
sframe_tbl_notes <- function(parts, note = NULL, own_heads = FALSE) {
  general <- c(if (!is.null(note) && length(note) && any(nzchar(note))) note[nzchar(note)],
               parts$notes$general,
               if (!own_heads) parts$note)
  general <- general[!is.na(general) & nzchar(general)]
  specific <- parts$notes$specific %||% character(0)
  list(general = if (length(general)) paste(general, collapse = " ") else "",
       specific = specific,
       probability = parts$notes$probability %||% "")
}

# The cells with any footnote mark appended, as `wrap(mark)` writes a mark.
sframe_tbl_marked <- function(parts, esc, wrap) {
  out <- as.data.frame(lapply(parts$cells, esc), stringsAsFactors = FALSE, check.names = FALSE)
  m <- parts$marks
  if (is.data.frame(m) && nrow(m)) {
    for (k in seq_len(nrow(m))) {
      j <- if (is.character(m$col[k])) match(m$col[k], names(out)) else as.integer(m$col[k])
      i <- as.integer(m$row[k])
      if (!is.na(j) && !is.na(i) && i >= 1 && i <= nrow(out)) {
        out[[j]][i] <- paste0(out[[j]][i], wrap(as.character(m$mark[k])))
      }
    }
  }
  out
}

# The spanning header: for each top cell, the columns it covers, NA for a
# column with no group.
sframe_tbl_header_runs <- function(group) {
  runs <- list(); k <- 1L
  while (k <= length(group)) {
    g <- group[k]
    span <- 1L
    if (nzchar(g)) {
      while (k + span <= length(group) && identical(group[k + span], g)) span <- span + 1L
    }
    runs[[length(runs) + 1L]] <- list(start = k, span = span, group = g)
    k <- k + span
  }
  runs
}

# A heading under a spanning group, with the group's words taken off:
# "95% CI LL" under "95% CI" reads "LL".
sframe_tbl_sub_heading <- function(heading, group) {
  out <- heading
  g <- nzchar(group)
  out[g] <- sub(".*CI (lower|upper|<em>LL</em>|<em>UL</em>|\\*LL\\*|\\*UL\\*|_LL_|_UL_)$", "\\1", heading[g])
  fixed <- g & out == heading
  # A declared group named something else: its prefix comes off the heading.
  for (i in which(fixed)) {
    pre <- paste0(group[i], " ")
    if (startsWith(heading[i], pre)) out[i] <- substring(heading[i], nchar(pre) + 1L)
  }
  low <- out %in% c("lower", "upper")
  out[low] <- paste0(toupper(substr(out[low], 1, 1)), substring(out[low], 2))
  out
}

#' @noRd
sframe_tbl_html <- function(x, caption = NULL, note = NULL, col_names = NULL,
                            class = NULL, conf_level = 0.95) {
  if (!is.data.frame(x) || nrow(x) == 0) return("")
  parts <- sframe_tbl_parts(x, conf_level)
  cols <- parts$columns
  own <- !is.null(col_names)
  heads <- if (own) htmltools_escape_each(col_names) else cols$heading_html
  right <- cols$align == "right"
  # A column with a long text in it, a question's wording, is marked, so a page
  # read on a phone can keep it wide enough to read and scroll the table. It
  # shrank to its longest word, and a question ran 1 word to a line.
  long <- !right & vapply(parts$cells, function(v) any(nchar(as.character(v)) > 24L, na.rm = TRUE), logical(1))
  align <- ifelse(right, " class=\"num\"", ifelse(long, " class=\"sf-text\"", ""))
  grouped <- !own && any(nzchar(cols$group))
  header <- if (grouped) {
    top <- vapply(sframe_tbl_header_runs(cols$group), function(r) {
      if (nzchar(r$group)) {
        sprintf("<th scope=\"colgroup\" colspan=\"%d\" class=\"num\">%s</th>", r$span, htmltools_escape(r$group))
      } else {
        sprintf("<th scope=\"col\" rowspan=\"2\"%s>%s</th>", align[r$start], heads[r$start])
      }
    }, character(1))
    g <- nzchar(cols$group)
    subs <- sframe_tbl_sub_heading(heads[g], cols$group[g])
    paste0("<tr>", paste(top, collapse = ""), "</tr><tr>",
           paste(sprintf("<th scope=\"col\" class=\"num\">%s</th>", subs), collapse = ""), "</tr>")
  } else {
    paste0("<tr>", paste(sprintf("<th scope=\"col\"%s>%s</th>", align, heads), collapse = ""), "</tr>")
  }
  for (j in which(right)) parts$cells[[j]] <- sframe_decimal_align(parts$cells[[j]])
  cells <- sframe_tbl_marked(parts, function(v) unname(htmltools_escape_each(trimws(v, "left"))),
                             function(m) sprintf("<sup>%s</sup>", htmltools_escape(m)))
  rows <- vapply(seq_len(nrow(cells)), function(i) {
    td <- sprintf("<td%s>%s</td>", align, unlist(cells[i, ], use.names = FALSE))
    if (parts$indent[i] > 0) {
      td[1] <- sprintf("<td%s style=\"padding-left:%.1fem\">%s</td>", align[1],
                       0.75 + 1.5 * parts$indent[i], cells[[1]][i])
    }
    sprintf("<tr>%s</tr>", paste(td, collapse = ""))
  }, character(1))
  cap <- if (!is.null(caption) && nzchar(caption)) sframe_apa_caption(caption) else ""
  cls <- if (!is.null(class) && nzchar(class)) sprintf(" class=\"%s\"", class) else ""
  tbl <- sprintf("<table%s>%s<thead>%s</thead><tbody>%s</tbody></table>",
                 cls, cap, header, paste(rows, collapse = "\n"))
  notes <- sframe_tbl_notes(parts, note, own)
  note_html <- c(
    if (nzchar(notes$general)) sprintf("<p class=\"tbl-note\"><em>Note.</em> %s</p>", htmltools_escape(notes$general)),
    if (length(notes$specific)) sprintf("<p class=\"tbl-note\"><sup>%s</sup> %s</p>",
                                        htmltools_escape_each(names(notes$specific)),
                                        htmltools_escape_each(unname(notes$specific))),
    if (nzchar(notes$probability)) sprintf("<p class=\"tbl-note\">%s</p>", htmltools_escape(notes$probability)))
  paste0(tbl, paste(note_html, collapse = ""))
}

# Markdown as Pandoc's pipe tables write it. A pipe table has no spanning
# heading, so an interval's bounds keep their full headings ("95% CI LL"),
# and an indented row starts with 2 no-break spaces for each level.
sframe_md_cell <- function(v) gsub("|", "\\|", v, fixed = TRUE)

#' @noRd
sframe_tbl_markdown <- function(x, col_names = NULL, conf_level = 0.95) {
  if (!is.data.frame(x) || nrow(x) == 0) return(character(0))
  parts <- sframe_tbl_parts(x, conf_level)
  cols <- parts$columns
  heads <- if (is.null(col_names)) cols$heading_md else as.character(col_names)
  right <- cols$align == "right"
  for (j in which(right)) parts$cells[[j]] <- sframe_decimal_align(parts$cells[[j]])
  cells <- sframe_tbl_marked(parts, function(v) sframe_md_cell(trimws(v, "left")),
                             function(m) paste0("^", m, "^"))
  ind <- parts$indent > 0
  if (any(ind)) cells[[1]][ind] <- paste0(strrep("\u00a0\u00a0", parts$indent[ind]), cells[[1]][ind])
  heads <- sframe_md_cell(heads)
  m <- rbind(heads, as.matrix(cells))
  width <- pmax(3L, apply(m, 2, function(col) max(nchar(col, type = "width"))))
  padc <- function(s, w, r) {
    gap <- strrep(" ", pmax(0L, w - nchar(s, type = "width")))
    if (r) paste0(gap, s) else paste0(s, gap)
  }
  line <- function(v) paste0("|", paste(mapply(padc, v, width, right), collapse = "|"), "|")
  rule <- paste0("|", paste(ifelse(right, paste0(strrep("-", width - 1L), ":"),
                                   paste0(":", strrep("-", width - 1L))), collapse = "|"), "|")
  c(line(heads), rule, apply(as.matrix(cells), 1, line))
}

# The notes of a Markdown table, as 1 paragraph each.
sframe_tbl_markdown_notes <- function(x, note = NULL, own_heads = FALSE, conf_level = 0.95) {
  if (!is.data.frame(x)) return(character(0))
  notes <- sframe_tbl_notes(sframe_tbl_parts(x, conf_level), note, own_heads)
  c(if (nzchar(notes$general)) paste("*Note.*", sframe_md_escape(notes$general)),
    if (length(notes$specific)) paste0("^", names(notes$specific), "^ ", sframe_md_escape(unname(notes$specific))),
    if (nzchar(notes$probability)) sframe_md_escape(notes$probability))
}

# Text for a Typst content block: the characters Typst reads as markup are
# escaped with a backslash.
sframe_typst_escape <- function(x) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  # A minus before a number is set as the minus sign (U+2212), as Typst sets
  # it in running text. Any other hyphen is escaped, so 2 never make a dash.
  x <- gsub("(?<![0-9A-Za-z])-(?=[0-9.])", "\u2212", x, perl = TRUE)
  gsub("([\\\\#$*_`<>@\\[\\]~=/'\"-])", "\\\\\\1", x, perl = TRUE)
}

# An HTML heading as Typst markup: italics as #emph[], since an underscore
# closing before a superscript (an italic R before its square) leaves Typst
# reading the emphasis as unclosed, subscripts and
# superscripts as functions, entities decoded, the rest escaped.
sframe_typst_heading <- function(html) {
  vapply(html, function(h) {
    toks <- regmatches(h, gregexpr("<em>[^<]*</em>|<sub>[^<]*</sub>|<sup>[^<]*</sup>|<[^>]+>|[^<]+", h))[[1]]
    dec <- function(s) sframe_typst_escape(sframe_html_heading_md(s))
    out <- vapply(toks, function(t) {
      if (startsWith(t, "<em>")) paste0("#emph[", dec(gsub("</?em>", "", t)), "]")
      else if (startsWith(t, "<sub>")) paste0("#sub[", dec(gsub("</?sub>", "", t)), "]")
      else if (startsWith(t, "<sup>")) paste0("#super[", dec(gsub("</?sup>", "", t)), "]")
      else if (startsWith(t, "<")) ""
      else dec(t)
    }, character(1))
    paste(out, collapse = "")
  }, character(1), USE.NAMES = FALSE)
}

#' @noRd
sframe_tbl_typst <- function(x, note = NULL, col_names = NULL, conf_level = 0.95) {
  if (!is.data.frame(x) || nrow(x) == 0) return("")
  parts <- sframe_tbl_parts(x, conf_level)
  cols <- parts$columns
  own <- !is.null(col_names)
  heads <- if (own) sframe_typst_escape(col_names) else sframe_typst_heading(cols$heading_html)
  right <- cols$align == "right"
  al <- ifelse(right, "right", "left")
  k <- ncol(parts$cells)
  grouped <- !own && any(nzchar(cols$group))
  head_cells <- if (grouped) {
    runs <- sframe_tbl_header_runs(cols$group)
    top <- vapply(runs, function(r) {
      if (nzchar(r$group)) sprintf("table.cell(colspan: %d, align: center)[%s]", r$span, sframe_typst_escape(r$group))
      else sprintf("table.cell(rowspan: 2, align: %s + bottom)[%s]", al[r$start], heads[r$start])
    }, character(1))
    lines <- vapply(Filter(function(r) nzchar(r$group), runs), function(r) {
      sprintf("table.hline(start: %d, end: %d, stroke: 0.5pt)", r$start - 1L, r$start - 1L + r$span)
    }, character(1))
    g <- nzchar(cols$group)
    subs <- sframe_tbl_sub_heading(heads[g], cols$group[g])
    c(top, lines, sprintf("[%s]", subs))
  } else sprintf("[%s]", heads)
  for (j in which(right)) parts$cells[[j]] <- sframe_decimal_align(parts$cells[[j]])
  cells <- sframe_tbl_marked(parts, function(v) sframe_typst_escape(trimws(v, "left")),
                             function(m) paste0("#super[", sframe_typst_escape(m), "]"))
  ind <- parts$indent > 0
  if (any(ind)) cells[[1]][ind] <- paste0(sprintf("#h(%.1fem)", 1.5 * parts$indent[ind]), cells[[1]][ind])
  body <- apply(as.matrix(cells), 1, function(r) paste(sprintf("[%s]", r), collapse = ", "))
  notes <- sframe_tbl_notes(parts, note, own)
  note_typ <- c(
    if (nzchar(notes$general)) paste0("_Note._ ", sframe_typst_escape(notes$general)),
    if (length(notes$specific)) paste0("#super[", sframe_typst_escape(names(notes$specific)), "] ",
                                       sframe_typst_escape(unname(notes$specific))),
    if (nzchar(notes$probability)) sframe_typst_escape(notes$probability))
  paste(c(
    "#table(",
    sprintf("  columns: %d,", k),
    sprintf("  align: (%s),", paste(al, collapse = ", ")),
    "  stroke: none,",
    "  inset: (x: 6pt, y: 4pt),",
    "  table.hline(stroke: 1pt),",
    sprintf("  table.header(%s),", paste(head_cells, collapse = ", ")),
    "  table.hline(stroke: 0.5pt),",
    paste0("  ", body, ","),
    "  table.hline(stroke: 1pt),",
    ")",
    if (length(note_typ)) paste0("\n#text(size: 0.9em)[", note_typ, "]")
  ), collapse = "\n")
}
