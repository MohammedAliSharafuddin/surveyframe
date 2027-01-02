# R/plan_declaration.R
#
# What a plan block declared before the data, and what was written after the
# results. Every report prints the declaration before the result and
# the interpretation after it, under labels that say which is which, so the
# reader can tell the prospective contract from the narrative.

# The 2 sentences SurveyBuilder and SurveyStudio saved for every
# hypothesis-testing block before 0.4.3. No researcher wrote them, so they
# are no declaration.
sframe_unwritten_hypotheses <- c("No effect or association is present.",
                                 "An effect or association is present.")

sframe_interpretation_label <- "Interpretation (written after the results)"

sframe_written_text <- function(x) {
  if (is.character(x) && length(x) == 1 && !is.na(x)) trimws(x) else ""
}

# The declaration as label = text, holding only what was written. Accepts a
# plan block or a run_analysis_plan() result, which carries the same fields.
sframe_plan_declaration <- function(block) {
  hyp <- if (is.list(block$hypotheses)) block$hypotheses else list()
  h0 <- sframe_written_text(hyp$null)
  h1 <- sframe_written_text(hyp$alternative)
  if (h0 %in% sframe_unwritten_hypotheses) h0 <- ""
  if (h1 %in% sframe_unwritten_hypotheses) h1 <- ""
  out <- c("Null hypothesis (H0)" = h0,
           "Alternative hypothesis (H1)" = h1,
           "Planned decision rule" = sframe_written_text(block$decision_rule))
  out[nzchar(out)]
}

# The interpretation passed to the report for this block, else the one the
# block holds. One identical to the decision rule was copied from it by an
# earlier interface, and is no interpretation.
sframe_written_interpretation <- function(block, interpretations = list()) {
  id <- as.character(block$block_id %||% block$id %||% "")[1]
  text <- if (nzchar(id) && id %in% names(interpretations)) {
    sframe_written_text(interpretations[[id]])
  } else ""
  if (!nzchar(text)) text <- sframe_written_text(block$interpretation)
  if (identical(text, sframe_written_text(block$decision_rule))) "" else text
}

# A labelled field as HTML: the label and the text on 1 line when the text
# is 1 paragraph, else the label above it. The text may hold Markdown.
sframe_labelled_html <- function(label, text, keys = character(0)) {
  html <- sframe_field_html(text, keys)
  if (!nzchar(html)) return("")
  if (grepl("^<p>", html) && !grepl("</p>\\s*<", html)) {
    sub("^<p>", sprintf("<p><strong>%s:</strong> ", label), html)
  } else {
    paste0(sprintf("<p><strong>%s:</strong></p>", label), html)
  }
}

# The same for the Quarto template, as Markdown.
# An interpretation, as the paragraph it is: the report prints it after the
# result and its chart with no label, as a paper does.
sframe_unlabelled_md <- function(md) {
  if (!nzchar(md)) return("")
  paste0(md, "\n\n")
}

sframe_labelled_md <- function(label, md) {
  if (!nzchar(md)) return("")
  if (grepl("\n", md, fixed = TRUE)) sprintf("**%s:**\n\n%s\n\n", label, md)
  else sprintf("**%s:** %s\n\n", label, md)
}

# The declaration as HTML paragraphs, one per field written, or "".
sframe_declaration_html <- function(block, keys = character(0)) {
  d <- sframe_plan_declaration(block)
  if (length(d) == 0) return("")
  paste(vapply(names(d), function(l) sframe_labelled_html(l, d[[l]], keys), character(1)),
        collapse = "\n")
}

# Every block's declaration and written interpretation, keyed by block id,
# for the Quarto template, with the label the interpretation prints under.
sframe_plan_declarations <- function(instrument, interpretations = list(),
                                     keys = sframe_md_keys(instrument)) {
  plan <- instrument$analysis_plan %||% list()
  blocks <- lapply(plan, function(b) {
    d <- sframe_plan_declaration(b)
    interp <- sframe_written_interpretation(b, interpretations)
    # The same fields as safe Markdown, printed by the template.
    list(declaration = d,
         interpretation = interp,
         declaration_md = vapply(names(d), function(l) sframe_labelled_md(l, sframe_field_md(d[[l]], keys)),
                                 character(1)),
         interpretation_md = sframe_unlabelled_md(sframe_field_md(interp, keys)))
  })
  names(blocks) <- vapply(plan, function(b) as.character(b$id %||% "")[1], character(1))
  list(interpretation_label = sframe_interpretation_label, blocks = blocks)
}

# Planned or exploratory. A result carries a significance
# test when its APA line gives a p value or its table has a p column. One
# that does, from a block that declared no H0 and no H1 before the data, is
# exploratory, and both reports say so before the result. The 2 placeholder
# sentences count as not declared. A missing hypothesis stays valid.
sframe_exploratory_label <- "Exploratory: no hypothesis declared before the data"

sframe_result_has_p <- function(result) {
  apa <- paste(as.character(result$apa %||% ""), collapse = " ")
  if (grepl("(^|[^A-Za-z])p [<=>]", apa)) return(TRUE)
  tbl <- result[["table"]]
  is.data.frame(tbl) && any(grepl("^p$|^p\\.value$|^p_value$|^Pr\\(>", names(tbl), ignore.case = TRUE))
}

sframe_result_exploratory <- function(result) {
  if (!is.list(result) || !is.null(result$error)) return(FALSE)
  d <- sframe_plan_declaration(result)
  declared <- any(c("Null hypothesis (H0)", "Alternative hypothesis (H1)") %in% names(d))
  sframe_result_has_p(result) && !declared
}


# What a result means for its planned decision rule, as plain sentences.
# A rule that sets a p threshold ("Reject H0 if p < .05") is applied to the
# test's p: "H0 rejected: p = .003 is below .05." A result with more than one
# term (a regression's predictors, a factorial ANOVA's effects) gives one
# sentence per term, after the whole model's where the result has one. A rule
# with no p threshold, or a result with no p to set against it, gives one
# sentence that leaves the judgement to the reader. A result with no rule, or
# one that failed, gives character(0). Before 0.4.4 the report printed the
# rule and the result and never said which way the rule went.
sframe_result_decision <- function(result) {
  if (!is.list(result) || !is.null(result$error)) return(character(0))
  rule <- sframe_written_text(result$decision_rule)
  if (!nzchar(rule)) return(character(0))
  judge <- "The rule sets no p value threshold, so judge this result against the rule as written."
  threshold <- sframe_rule_threshold(rule, result$options)
  if (is.null(threshold)) return(judge)
  ps <- sframe_result_decision_p(result)
  if (length(ps) == 0) {
    return("The result gives no p value to set against the rule, so judge it against the rule as written.")
  }
  vapply(seq_along(ps), function(i) {
    sframe_decision_sentence(ps[[i]], threshold, names(ps)[i])
  }, character(1))
}

# The p threshold a written rule sets, as list(value, op), or NULL. Reads
# "p < .05", "p <= 0.01", "p <= .01" written with the less-or-equal sign,
# "p-value < .05" and "p < alpha",
# where alpha is the block's own options$alpha, else .05.
sframe_rule_threshold <- function(rule, options = list()) {
  rule <- gsub("\u2264", "<=", rule, fixed = TRUE)
  rule <- gsub("\u03b1", "alpha", rule, fixed = TRUE)
  m <- regmatches(rule, regexec(
    "(?i)(?<![A-Za-z])p(?:[ -]?values?)?\\s*(<=|<)\\s*(0?\\.[0-9]+|alpha)(?![0-9])",
    rule, perl = TRUE))[[1]]
  if (length(m) < 3) return(NULL)
  value <- if (tolower(m[3]) == "alpha") sframe_alpha(if (is.list(options)) options else list())
           else as.numeric(m[3])
  if (!is.finite(value) || value <= 0 || value >= 1) return(NULL)
  list(value = value, op = m[2])
}

# The p values a result's decision reads, named by the term each belongs to
# ("" for a result with one p). A result whose table lists terms (a
# Predictor, Term or effect column beside a p column) gives the whole
# model's p first, where it has one, then each term's, leaving out the
# intercept, an ordinal model's thresholds and the residual row.
sframe_result_decision_p <- function(result) {
  single <- function(x) {
    x <- suppressWarnings(as.numeric(unname(x)))
    if (length(x) == 1 && is.finite(x)) x else NULL
  }
  tbl <- result[["table"]]
  term_col <- if (is.data.frame(tbl)) {
    intersect(c("Predictor", "Term", "effect", "Effect"), names(tbl))[1]
  } else NA
  if (!is.na(term_col) && "p" %in% names(tbl)) {
    p <- suppressWarnings(as.numeric(tbl[["p"]]))
    terms <- as.character(tbl[[term_col]])
    keep <- is.finite(p) & !terms %in% c("(Intercept)", "Residuals", "")
    coef <- result$coefficients
    if (is.data.frame(coef) && "threshold" %in% names(coef) && nrow(coef) == nrow(tbl)) {
      keep <- keep & !as.logical(coef$threshold)
    }
    labels <- sframe_decision_term_label(terms)
    if ("Outcome" %in% names(tbl)) {
      labels <- paste0(labels, " (", as.character(tbl$Outcome), ")")
    }
    out <- as.list(p[keep])
    names(out) <- labels[keep]
    model <- single(result[["p"]]) %||% single(result$chi_p) %||% single(result$lr_p)
    if (length(out) > 0) {
      if (!is.null(model)) out <- c(list("the whole model" = model), out)
      return(out)
    }
  }
  p <- single(result[["p"]])
  if (is.null(p) && is.data.frame(tbl) && "p" %in% names(tbl)) {
    tp <- suppressWarnings(as.numeric(tbl[["p"]]))
    tp <- tp[is.finite(tp)]
    if (length(tp) == 1) p <- tp
  }
  if (is.null(p)) list() else list(p)
}

# A term's label in quotes, each side of an interaction quoted on its own.
sframe_decision_term_label <- function(terms) {
  vapply(strsplit(terms, " \u00d7 ", fixed = TRUE), function(parts) {
    paste0("\"", parts, "\"", collapse = " \u00d7 ")
  }, character(1))
}

# One decision sentence: "H0 rejected: p = .003 is below .05.", or with a
# term, "H0 not rejected for \"Age\": p = .21 is not below .05.".
sframe_decision_sentence <- function(p, threshold, term = "") {
  a <- threshold$value
  at_or_below <- identical(threshold$op, "<=")
  rejected <- if (at_or_below) p <= a else p < a
  a_text <- sub("^0\\.", ".", format(a, scientific = FALSE))
  p_text <- if (a > .001 && p < .001) {
    "< .001"
  } else if (a <= .001) {
    paste("=", sub("^0\\.", ".", format(signif(p, 2), scientific = FALSE)))
  } else if (p > .999) {
    "> .999"
  } else {
    paste("=", sframe_p_digits(p, a))
  }
  relation <- if (at_or_below) {
    if (rejected) "is at or below" else "is above"
  } else {
    if (rejected) "is below" else "is not below"
  }
  sprintf("H0 %s%s: p %s %s %s.", if (rejected) "rejected" else "not rejected",
          if (nzchar(term %||% "")) paste0(" for ", term) else "",
          p_text, relation, a_text)
}

# The decision as HTML for the report and SurveyStudio: 1 paragraph, or a
# list with one line per term. "" when there is none.
sframe_decision_html <- function(result) {
  lines <- sframe_result_decision(result)
  if (length(lines) == 0) return("")
  html <- sframe_apa_html(lines)
  if (length(html) == 1) return(sprintf("<p class=\"sf-decision\">%s</p>", html))
  paste0("<ul class=\"sf-decision\">", paste0("<li>", html, "</li>", collapse = ""), "</ul>")
}

# The same as Markdown for the Word, OpenDocument and PDF reports.
sframe_decision_md <- function(result) {
  lines <- sframe_result_decision(result)
  if (length(lines) == 0) return("")
  md <- sframe_apa_markdown(lines)
  if (length(md) == 1) paste0(md, "\n\n") else paste0(paste0("- ", md, collapse = "\n"), "\n\n")
}
