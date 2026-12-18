# How the decision family reports its results: names in sentences, numbers
# in notes, where the weights and the performance matrix came from, and the
# format every MCDA table shares. One place, so the 10 methods say these
# things the same way.

# A criterion or alternative as a sentence or note names it, by the
# package's one rule for labels in text: a short name stays plain, and a
# question or a long label is set in quotation marks.
sframe_decision_names <- function(x) sframe_quote_long_label(as.character(x))

# A question as a note names it: by its wording, never its internal id.
sframe_question_text <- function(instrument, id) {
  id <- as.character(id %||% "")[1]
  label <- ""
  for (it in instrument$items %||% list()) {
    if (identical(it$id, id)) { label <- as.character(it$label %||% "")[1]; break }
  }
  if (is.na(label) || !nzchar(label)) return(sprintf("question %s", id))
  sprintf("the question \u201c%s\u201d", gsub("[.?!:]+$", "", label))
}

# A number that cannot exceed 1 (a weight, a closeness coefficient, a net
# flow), as APA 7 prints it: 3 decimals with no leading zero.
sframe_decision_num <- function(x, digits = 3) {
  sframe_apa_number(as.numeric(x), digits, bounded = TRUE, count = FALSE)
}

# The format every MCDA table carries (see sframe_apa_cells()): 3 decimals,
# since scores sit close together, and the columns that cannot exceed 1
# printed without their leading zero.
sframe_decision_table <- function(table, bounded = character(0), unbounded = character(0)) {
  rownames(table) <- NULL
  attr(table, "sframe_format") <- list(digits = 3, bounded = bounded, unbounded = unbounded)
  table
}

# The span of a column of results, for a note: "from .312 to .801". A value
# that cannot exceed 1 drops its leading zero, as APA 7 prints it.
sframe_decision_range <- function(x) {
  x <- as.numeric(x)
  x <- x[is.finite(x)]
  if (!length(x)) return("")
  fmt <- if (all(abs(x) <= 1)) function(v) sframe_decision_num(v)
         else function(v) formatC(v, format = "f", digits = 3)
  sprintf("from %s to %s", fmt(min(x)), fmt(max(x)))
}

# The weight vector a ranking used, for the table note: each criterion's
# weight and where the weights came from, in a few words. The method itself
# is explained on its page on surveyframe.org (sframe_decision_method_url()).
sframe_decision_weights_note <- function(criteria, weights, resolved, instrument) {
  shown <- paste(sframe_decision_names(criteria), sframe_decision_num(weights))
  sprintf("Weights: %s (%s).", sframe_and_list(shown),
          sframe_decision_weights_source(resolved, instrument))
}

# Where a ranking's weights came from, as a phrase.
sframe_decision_weights_source <- function(resolved, instrument) {
  if (!identical(resolved$weights_source, "collected")) return("declared in the plan")
  cw <- resolved$collected_weights
  q <- sframe_question_text(instrument, cw$item_id)
  dropped <- if ((cw$n_dropped %||% 0) > 0) sprintf(", %d dropped", cw$n_dropped) else ""
  if (identical(cw$source, "pairwise")) {
    sprintf("eigenvector of the geometric mean judgements of %s on %s%s",
            sframe_count_noun(cw$n_respondents, "respondent"), q, dropped)
  } else {
    sprintf("mean point allocations of %s on %s%s",
            sframe_count_noun(cw$n_respondents, "respondent"), q, dropped)
  }
}

# Where a ranking's performance matrix came from, as a sentence.
sframe_decision_matrix_source <- function(resolved, instrument) {
  if (!identical(resolved$matrix_source, "collected")) {
    return("Performance matrix: declared in the plan.")
  }
  rated <- resolved$rated
  ids <- resolved$performance_items %||% character(0)
  qs <- vapply(ids, function(i) sub("^the question ", "", sframe_question_text(instrument, i)), "")
  sprintf("Performance matrix: respondent %s of %s.",
          rated$statistic %||% "mean", sframe_and_list(qs))
}

# The figure note every MCDA chart carries: how to read its order. Where the
# numbers came from is in the table note beside it.
sframe_decision_figure_note <- function(resolved, instrument, extra = NULL) {
  paste(extra, collapse = " ")
}

# The notes of a ranking runner, as reader-facing sentences: the resolver's
# notes that are not replaced by the weights and matrix sentences.
sframe_decision_kept_notes <- function(notes) {
  notes <- unlist(notes)
  notes[!is.na(notes) & nzchar(notes) &
          !grepl("^(Weights come from|The performance matrix is the respondent)", notes)]
}

# The note under a ranking table: the table's abbreviations, the weights it
# used and their source, where the performance matrix came from, and any
# note the inputs raised.
sframe_decision_table_note <- function(method_text, resolved, checked, instrument, extra = NULL) {
  paste(c(method_text, extra,
          sframe_decision_weights_note(resolved$criterion_labels %||% resolved$criteria,
                                       checked$weights, resolved, instrument),
          sframe_decision_matrix_source(resolved, instrument),
          sframe_decision_kept_notes(c(resolved$notes, checked$note))),
        collapse = " ")
}

# A method's page on surveyframe.org, where its generic explanation lives.
sframe_decision_method_url <- function(test) {
  anchor <- c(ahp = "analytic-hierarchy-process-ahp", anp = "analytic-network-process-anp",
              dematel = "dematel", topsis = "topsis", vikor = "vikor", moora = "moora",
              smart = "smart", waspas = "waspas", promethee = "promethee", electre = "electre")
  test <- as.character(test %||% "")[1]
  if (is.na(test) || !test %in% names(anchor)) return(NA_character_)
  paste0("https://surveyframe.org/articles/docs/methods/decisions.html#", anchor[[test]])
}

# The reference key of each method's original source, cited once in the
# result sentence.
sframe_decision_source_key <- function(test) {
  keys <- c(ahp = "saaty_1980", anp = "saaty_1996", dematel = "gabus_1972",
            topsis = "hwang_1981", vikor = "opricovic_2004", moora = "brauers_2006",
            smart = "edwards_1977", waspas = "zavadskas_2012", promethee = "brans_1985",
            electre = "roy_1968")
  test <- as.character(test %||% "")[1]
  if (is.na(test) || !test %in% names(keys)) NA_character_ else keys[[test]]
}

# The result sentence with the method's original source cited after the
# method's name, once.
sframe_decision_cite <- function(apa, test) {
  key <- sframe_decision_source_key(test)
  if (is.na(key) || !nzchar(apa %||% "")) return(apa)
  cite <- sframe_intext_citation(key)
  if (!nzchar(cite) || grepl(cite, apa, fixed = TRUE)) return(apa)
  name <- c(ahp = "AHP", anp = "ANP", dematel = "DEMATEL", topsis = "TOPSIS",
            vikor = "VIKOR", moora = "MOORA", smart = "SMART", waspas = "WASPAS",
            promethee = "PROMETHEE", electre = "ELECTRE")[[test]]
  at <- regexpr(paste0("\\b", name, "( [IV]+)?\\b"), apa, perl = TRUE)
  if (at < 0) return(paste(apa, cite))
  end <- at + attr(at, "match.length") - 1L
  rest <- substr(apa, end + 1L, nchar(apa))
  # A name already followed by its own brackets, as in "MOORA (ratio
  # system)", takes the citation at the end of its first sentence.
  if (startsWith(rest, " (")) {
    stop_at <- regexpr("\\.(\\s|$)", rest, perl = TRUE)
    if (stop_at > 0) {
      return(paste0(substr(apa, 1, end), substr(rest, 1, stop_at - 1L), " ", cite,
                    substr(rest, stop_at, nchar(rest))))
    }
  }
  paste0(substr(apa, 1, end), " ", cite, rest)
}

# A sentence or 2 on what the method does, for Studio's "About this method"
# tooltip. Reports cite the method's page in its place.
sframe_decision_about <- function(test) {
  switch(as.character(test %||% ""),
    ahp = "AHP derives criterion weights from pairwise judgements on Saaty's 1 to 9 scale, as the principal eigenvector of the judgement matrix, and checks their consistency with the consistency ratio.",
    anp = "ANP extends AHP to criteria that influence each other. It weights a supermatrix of priorities and raises it to its limit, whose columns give the weights.",
    dematel = "DEMATEL turns judgements of how strongly each factor influences every other factor into a total-relation matrix. Prominence (D + R) shows how central a factor is and relation (D \u2212 R) whether it is a cause or an effect.",
    topsis = "TOPSIS ranks alternatives by their distance from an ideal and an anti-ideal alternative. The closeness coefficient is higher for an alternative nearer the ideal.",
    vikor = "VIKOR ranks alternatives by a compromise between group utility (S) and the largest individual regret (R). Lower Q is better, and 2 acceptance conditions decide whether the first alternative stands alone.",
    moora = "MOORA ranks alternatives on ratio-normalised scores, benefit criteria minus cost criteria, and checks the ranking against the distance from a reference point.",
    smart = "SMART rescales each criterion to a utility from 0 to 1 and ranks alternatives by the weighted sum of their utilities.",
    waspas = "WASPAS blends a weighted sum and a weighted product of normalised scores, with \u03bb setting the share of each.",
    promethee = "PROMETHEE II compares every pair of alternatives on each criterion and ranks them by net flow, how much each outranks the others minus how much it is outranked.",
    electre = "ELECTRE I keeps the alternatives no other alternative outranks. An alternative outranks another when enough weight agrees (concordance) and no criterion strongly disagrees (discordance).",
    "")
}

# What AHP and ANP report about the consistency of their judgements (Saaty,
# 1980): CR, lambda max, CI and RI for the matrix the weights came from,
# how the respondents' matrices were aggregated, and how many of them were
# inconsistent. `sentence` is the clause for the result line, `note` the
# table note's sentences.
sframe_decision_consistency <- function(m, resolved, instrument) {
  n <- nrow(m)
  reciprocal <- all(abs(diag(m) - 1) < 1e-8) && all(abs(m * t(m) - 1) < 1e-6)
  out <- list(sentence = "", note = character(0), cr = NA_real_, lambda_max = NA_real_)
  if (reciprocal) {
    eig <- sframe_principal_eigen(m)
    # At least n for a positive reciprocal matrix; eigen() can land a hair
    # below it (see sframe_consistency_ratio()).
    lambda <- max(n, eig$lambda_max %||% NA_real_)
    ci <- (lambda - n) / (n - 1)
    ri <- if (n <= length(sframe_saaty_ri)) sframe_saaty_ri[[n]] else NA_real_
    cr <- if (!is.na(ri) && ri > 0) ci / ri else NA_real_
    out$cr <- cr
    out$lambda_max <- lambda
    out$note <- if (is.na(cr)) {
      sprintf("\u03bbmax = %.3f and CI = %.3f. The consistency ratio is not available for %d criteria. AHP should compare fewer than 10 elements, so that each priority stays above about 10 per cent (R. W. Saaty, 1987, p. 172), and the random index table ends at %d.",
              lambda, ci, n, length(sframe_saaty_ri))
    } else {
      sprintf(paste0("CR = %.3f, \u03bbmax = %.3f, CI = %.3f and RI = %.2f for %d criteria ",
                     "(R. W. Saaty, 1987, p. 171). Acceptable CR: below 0.10."),
              cr, lambda, ci, ri, n)
    }
  }
  agg <- resolved$aggregate
  if (identical(resolved$matrix_source, "collected") && !is.null(agg)) {
    q <- sframe_question_text(instrument, resolved$pairwise_item)
    cons <- agg$consistency
    above <- if (!is.null(cons)) sum(!is.na(cons$cr) & cons$cr >= 0.10) else NA
    total <- if (!is.null(cons)) length(cons$cr) else agg$n_respondents
    out$aggregation <- sprintf(
      "the geometric mean of the judgements of %s on %s",
      sframe_count_noun(agg$n_respondents, "respondent"), q)
    out$note <- c(out$note, sprintf("Judgements: geometric mean of %s on %s.",
                                    sframe_count_noun(agg$n_respondents, "respondent"), q),
                  if (!is.na(above)) sprintf(
                    "Of the %s, %s had a consistency ratio at or above 0.10%s.",
                    sframe_count_noun(total, "respondent matrix", "respondent matrices"),
                    if (above == 0) "none" else above,
                    if ((agg$n_dropped_consistency %||% 0) > 0) " and were dropped" else ""))
    out$above <- above
    out$total <- total
  }
  out
}

# ---------------------------------------------------------------------------
# Calculation steps
# ---------------------------------------------------------------------------

# The working behind an MCDA result, in the order the method computes it:
# an ordered list of steps, each list(id, title, table, note). A table holds
# numbers only, beside 1 column of row labels, and a note is 1 short line
# built from the data. Everything comes from what the compute function
# already returned (`result$computed`), so nothing is computed twice and the
# steps can never disagree with the result. A result without its working,
# as an older saved result is, gets no steps.
sframe_decision_steps <- function(result) {
  fit <- result$computed
  if (!is.list(fit) || !length(result$test)) return(NULL)
  steps <- switch(result$test,
    topsis    = sframe_steps_topsis(result, fit),
    vikor     = sframe_steps_vikor(result, fit),
    moora     = sframe_steps_moora(result, fit),
    smart     = sframe_steps_smart(result, fit),
    waspas    = sframe_steps_waspas(result, fit),
    promethee = sframe_steps_promethee(result, fit),
    electre   = sframe_steps_electre(result, fit),
    ahp       = sframe_steps_ahp(result, fit),
    anp       = sframe_steps_anp(result, fit),
    dematel   = sframe_steps_dematel(result, fit),
    NULL)
  if (is.null(steps)) return(NULL)
  steps <- Filter(Negate(is.null), steps)
  # A step's column of the same name as a result table's column prints as
  # that column does: VIKOR's R with no leading zero, DEMATEL's R with one.
  fmt <- attr(result$table, "sframe_format")
  if (is.null(fmt)) return(steps)
  lapply(steps, function(st) {
    if (!is.data.frame(st$table)) return(st)
    nm <- names(st$table)
    b <- intersect(nm, fmt$bounded)
    u <- intersect(nm, fmt$unbounded)
    if (length(b) || length(u)) {
      attr(st$table, "sframe_format") <- list(digits = 3, bounded = b, unbounded = u)
    }
    st
  })
}

# A runner's result with its steps attached.
sframe_decision_with_steps <- function(result) {
  result$steps <- tryCatch(sframe_decision_steps(result), error = function(e) NULL)
  # The result sentence cites the method's original source, and the
  # method's page on surveyframe.org carries its explanation.
  result$apa <- sframe_decision_cite(result$apa, result$test)
  result$docs_url <- sframe_decision_method_url(result$test)
  result
}

sframe_step <- function(id, title, table, note) {
  list(id = id, title = title, table = table, note = note)
}

# A matrix as a step table: its row names first, then 1 numeric column per
# matrix column.
sframe_step_matrix <- function(m, head) {
  m <- as.matrix(m)
  rn <- rownames(m) %||% as.character(seq_len(nrow(m)))
  cn <- colnames(m) %||% paste0("V", seq_len(ncol(m)))
  out <- data.frame(x = as.character(rn), stringsAsFactors = FALSE)
  names(out) <- head
  for (j in seq_len(ncol(m))) out[[cn[j]]] <- as.numeric(m[, j])
  rownames(out) <- NULL
  out
}

# Named numeric columns beside 1 column of labels.
sframe_step_columns <- function(labels, head, cols) {
  out <- data.frame(x = as.character(labels), stringsAsFactors = FALSE)
  names(out) <- head
  for (nm in names(cols)) {
    out[[nm]] <- if (is.logical(cols[[nm]])) unname(cols[[nm]]) else as.numeric(cols[[nm]])
  }
  rownames(out) <- NULL
  out
}

# Every ordered pair of 2 different rows of a square matrix, long: the row,
# the column, then 1 numeric column per layer.
sframe_step_pairs <- function(labels, layers, head = c("Alternative", "Compared with")) {
  n <- length(labels)
  idx <- expand.grid(b = seq_len(n), a = seq_len(n))
  idx <- idx[idx$a != idx$b, c("a", "b")]
  out <- data.frame(x = labels[idx$a], y = labels[idx$b], stringsAsFactors = FALSE)
  names(out) <- head
  for (nm in names(layers)) out[[nm]] <- as.numeric(layers[[nm]][cbind(idx$a, idx$b)])
  rownames(out) <- NULL
  out
}

sframe_step_num <- function(x) formatC(as.numeric(x), format = "f", digits = 3)

# The first name at the top of a score, by its rank or its value.
sframe_step_top <- function(names, values, high = TRUE) {
  best <- if (high) max(values) else min(values)
  sframe_and_list(sframe_decision_names(names[values == best]))
}

sframe_step_direction <- function(types) {
  nb <- sum(types == "benefit")
  sprintf("%d benefit and %d cost", nb, length(types) - nb)
}

# The decision matrix and its shape, the first step of every ranking method.
sframe_step_decision_matrix <- function(result) {
  x <- result$decision_matrix
  if (!is.matrix(x)) return(NULL)
  sframe_step("matrix", "Decision matrix", sframe_step_matrix(x, "Alternative"),
    sprintf("%s rated on %s, %s.",
            sframe_count_noun(nrow(x), "alternative"),
            sframe_count_noun(ncol(x), "criterion", "criteria"),
            sframe_step_direction(result$criteria_types)))
}

sframe_step_weights_note <- function(result) {
  w <- result$weights
  crit <- colnames(result$decision_matrix) %||% result$criteria
  sprintf("Each column is multiplied by its weight, from %s for %s to %s for %s.",
          sframe_step_num(min(w)), sframe_decision_names(crit[which.min(w)]),
          sframe_step_num(max(w)), sframe_decision_names(crit[which.max(w)]))
}

sframe_step_rank <- function(result, score, score_name, high = TRUE) {
  alts <- result$alternatives
  ranks <- as.integer(result$ranks)
  ord <- order(ranks)
  tied <- sum(duplicated(ranks) | duplicated(ranks, fromLast = TRUE))
  cols <- list(as.numeric(score)[ord], ranks[ord])
  names(cols) <- c(score_name, "Rank")
  sframe_step("rank", "Ranking", sframe_step_columns(alts[ord], "Alternative", cols),
    if (tied == 0) sprintf("%s ranks first, and no 2 alternatives share a rank.",
                           sframe_step_top(alts, score, high))
    else sprintf("%s ranks first, and %d alternatives share a rank with another.",
                 sframe_step_top(alts, score, high), tied))
}

sframe_steps_topsis <- function(result, fit) {
  alts <- result$alternatives
  list(
    sframe_step_decision_matrix(result),
    sframe_step("normalised", "Vector-normalised matrix",
      sframe_step_matrix(fit$normalised, "Alternative"),
      sprintf("Each criterion's values are divided by their Euclidean norm, so their squares sum to 1 across the %d alternatives.",
              nrow(fit$normalised))),
    sframe_step("weighted", "Weighted normalised matrix",
      sframe_step_matrix(fit$weighted, "Alternative"), sframe_step_weights_note(result)),
    sframe_step("ideal", "Ideal and anti-ideal values",
      sframe_step_matrix(rbind(Ideal = fit$ideal, `Anti-ideal` = fit$anti_ideal), "Point"),
      sprintf("The ideal takes the best weighted value of the %s criteria.",
              sframe_step_direction(result$criteria_types))),
    sframe_step("separation", "Distances from the ideal and the anti-ideal",
      sframe_step_columns(alts, "Alternative",
        stats::setNames(list(fit$d_plus, fit$d_minus), c("D+", "D\u2212"))),
      sprintf("%s is nearest the ideal, at D+ = %s.",
              sframe_step_top(alts, fit$d_plus, high = FALSE), sframe_step_num(min(fit$d_plus)))),
    sframe_step("closeness", "Closeness coefficient",
      sframe_step_columns(alts, "Alternative", list(`Closeness coefficient` = fit$scores)),
      sprintf("The coefficients run from %s to %s.",
              sframe_step_num(min(fit$scores)), sframe_step_num(max(fit$scores)))),
    sframe_step_rank(result, fit$scores, "Closeness coefficient")
  )
}

sframe_steps_vikor <- function(result, fit) {
  alts <- result$alternatives
  q_ord <- order(fit$Q)
  best <- alts[q_ord[1]]
  stab <- min(rank(fit$S, ties.method = "min")[q_ord[1]],
              rank(fit$R, ties.method = "min")[q_ord[1]])
  cond <- data.frame(
    Condition = c("Acceptable advantage", "Acceptable stability"),
    Value = c(unname(fit$Q[q_ord[2]] - fit$Q[q_ord[1]]), stab),
    Threshold = c(fit$dq, 1),
    Met = as.numeric(c(fit$acceptable_advantage, fit$acceptable_stability)),
    stringsAsFactors = FALSE)
  list(
    sframe_step_decision_matrix(result),
    sframe_step("best_worst", "Best and worst values",
      sframe_step_matrix(rbind(Best = fit$f_best, Worst = fit$f_worst), "Value"),
      sprintf("Best: the highest of %d benefit and the lowest of %d cost criteria.",
              sum(result$criteria_types == "benefit"), sum(result$criteria_types != "benefit"))),
    sframe_step("srq", "S, R and Q",
      sframe_step_columns(alts, "Alternative", list(S = fit$S, R = fit$R, Q = fit$Q)),
      sprintf("Q blends S and R with v = %s, and %s has the lowest Q, %s.",
              format(fit$v), sframe_decision_names(best), sframe_step_num(min(fit$Q)))),
    sframe_step("conditions", "Acceptance conditions", cond,
      if (isTRUE(fit$acceptable_advantage) && isTRUE(fit$acceptable_stability))
        sprintf("Both conditions hold, so %s is the compromise solution.", sframe_decision_names(best))
      else sprintf("At least 1 condition fails, so the compromise set is %s.",
                   sframe_and_list(sframe_decision_names(fit$compromise))))
  )
}

sframe_steps_moora <- function(result, fit) {
  alts <- result$alternatives
  ref <- rbind(`Reference point` = fit$reference_point, fit$deviations)
  ref_tab <- sframe_step_matrix(ref, "Row")
  ref_tab[["Largest deviation"]] <- c(NA, as.numeric(fit$reference_scores))
  weighted <- sframe_step_matrix(fit$weighted, "Alternative")
  weighted[["Benefit sum"]] <- as.numeric(fit$beneficial_sum)
  weighted[["Cost sum"]] <- as.numeric(fit$cost_sum)
  weighted[["Ratio score"]] <- as.numeric(fit$scores)
  list(
    sframe_step_decision_matrix(result),
    sframe_step("normalised", "Ratio-normalised matrix",
      sframe_step_matrix(fit$normalised, "Alternative"),
      sprintf("Each value is divided by its criterion's Euclidean norm over %d alternatives.",
              length(alts))),
    sframe_step("weighted", "Weighted matrix and ratio scores", weighted,
      sprintf("%s has the highest ratio score, %s.",
              sframe_step_top(alts, fit$scores), sframe_step_num(max(fit$scores)))),
    sframe_step("reference", "Reference point scores", ref_tab,
      sprintf("%s has the smallest largest deviation, %s, and ranks first by the reference point.",
              sframe_step_top(alts, fit$reference_scores, high = FALSE),
              sframe_step_num(min(fit$reference_scores)))),
    sframe_step_rank(result, fit$scores, "Ratio score")
  )
}

sframe_steps_smart <- function(result, fit) {
  alts <- result$alternatives
  summed <- sframe_step_matrix(fit$utility, "Alternative")
  summed[["Weighted sum"]] <- as.numeric(fit$scores)
  list(
    sframe_step_decision_matrix(result),
    sframe_step("utility", "Utility of each value",
      sframe_step_matrix(fit$normalised, "Alternative"),
      sprintf("Each of the %d criteria runs from 0 for its worst to 1 for its best alternative.",
              ncol(fit$normalised))),
    sframe_step("weighted_sum", "Weighted utilities and their sum", summed,
      sprintf("%s has the highest weighted sum, %s.",
              sframe_step_top(alts, fit$scores), sframe_step_num(max(fit$scores)))),
    sframe_step_rank(result, fit$scores, "Weighted sum")
  )
}

sframe_steps_waspas <- function(result, fit) {
  alts <- result$alternatives
  list(
    sframe_step_decision_matrix(result),
    sframe_step("normalised", "Normalised matrix",
      sframe_step_matrix(fit$normalised, "Alternative"),
      sprintf("On the %d benefit criteria each value is divided by the criterion's maximum. On the %d cost criteria the criterion's minimum is divided by each value.",
              sum(result$criteria_types == "benefit"), sum(result$criteria_types != "benefit"))),
    sframe_step("wsm", "Weighted sum model",
      sframe_step_columns(alts, "Alternative", list(WSM = fit$wsm_scores)),
      sprintf("%s has the highest weighted sum, %s.",
              sframe_step_top(alts, fit$wsm_scores), sframe_step_num(max(fit$wsm_scores)))),
    sframe_step("wpm", "Weighted product model",
      sframe_step_columns(alts, "Alternative", list(WPM = fit$wpm_scores)),
      sprintf("%s has the highest weighted product, %s.",
              sframe_step_top(alts, fit$wpm_scores), sframe_step_num(max(fit$wpm_scores)))),
    sframe_step("q", "Joint score Q",
      sframe_step_columns(alts, "Alternative",
        list(WSM = fit$wsm_scores, WPM = fit$wpm_scores, Q = fit$scores)),
      sprintf("Q weights the sum by \u03bb = %s and the product by %s.",
              format(fit$lambda), format(1 - fit$lambda))),
    sframe_step_rank(result, fit$scores, "Q")
  )
}

sframe_steps_promethee <- function(result, fit) {
  alts <- result$alternatives
  crit <- colnames(result$decision_matrix) %||% result$criteria
  layers <- lapply(seq_along(crit), function(j) fit$preference_array[, , j])
  names(layers) <- crit
  global <- fit$global_preference
  dimnames(global) <- list(alts, alts)
  list(
    sframe_step_decision_matrix(result),
    sframe_step("preference", "Preference on each criterion",
      sframe_step_pairs(alts, layers),
      sprintf("%s preference function over %d ordered pairs.",
              fit$preference_type %||% fit$preference_function,
              length(alts) * (length(alts) - 1))),
    sframe_step("global", "Global preference",
      sframe_step_matrix(global, "Alternative"),
      sprintf("Weighted preference of the row over the column, from 0 to %s.",
              sframe_step_num(max(global)))),
    sframe_step("flows", "Outranking flows",
      sframe_step_columns(alts, "Alternative", list(
        `Positive flow` = fit$positive_flow, `Negative flow` = fit$negative_flow,
        `Net flow` = fit$net_flow)),
      sprintf("%s has the highest net flow, %s.",
              sframe_step_top(alts, fit$net_flow), sframe_step_num(max(fit$net_flow)))),
    sframe_step_rank(result, fit$net_flow, "Net flow")
  )
}

sframe_steps_electre <- function(result, fit) {
  alts <- result$alternatives
  name <- function(m) { dimnames(m) <- list(alts, alts); m }
  out <- fit$outranking
  n_links <- sum(out)
  kernel <- alts[fit$kernel]
  off <- row(out) != col(out)
  n_pairs <- length(alts) * (length(alts) - 1)
  list(
    sframe_step_decision_matrix(result),
    sframe_step("concordance", "Concordance",
      sframe_step_matrix(name(fit$concordance), "Alternative"),
      sprintf("%d of %d ordered pairs reach the threshold of %s.",
              sum(fit$concordance >= fit$concordance_threshold & off), n_pairs,
              sframe_step_num(fit$concordance_threshold))),
    sframe_step("discordance", "Discordance",
      sframe_step_matrix(name(fit$discordance), "Alternative"),
      sprintf("%d of %d ordered pairs stay at or below the threshold of %s, with shortfalls divided by each criterion's %s.",
              sum(fit$discordance <= fit$discordance_threshold & off), n_pairs,
              sframe_step_num(fit$discordance_threshold),
              if (identical(fit$discordance_scale, "scale")) "scale" else "range")),
    sframe_step("outranking", "Outranking (1 = the row outranks the column)",
      sframe_step_matrix(name(out * 1), "Alternative"),
      sprintf("%s of the %d ordered pairs pass both thresholds.",
              if (n_links == 0) "None" else as.character(n_links),
              length(alts) * (length(alts) - 1))),
    sframe_step("kernel", "Kernel",
      sframe_step_columns(alts, "Alternative", list(
        Outranks = fit$outrank_count, `Outranked by` = fit$outranked_count,
        `In kernel` = as.logical(fit$kernel))),
      if (!isTRUE(fit$kernel_defined))
        "A cycle in the outranking graph leaves no kernel."
      else sprintf("The kernel is %s.", sframe_and_list(sframe_decision_names(kernel))))
  )
}

sframe_steps_ahp <- function(result, fit) {
  crit <- names(fit$weights) %||% rownames(fit$judgements)
  cons <- data.frame(
    Measure = c("\u03bbmax", "CI", "RI", "CR"),
    Value = c(fit$lambda_max, fit$ci, fit$ri, fit$cr),
    stringsAsFactors = FALSE)
  n <- length(crit)
  list(
    if (is.matrix(fit$judgements)) sframe_step("pairwise", "Pairwise judgement matrix",
      sframe_step_matrix(fit$judgements, "Criterion"),
      sprintf("%d criteria give %d pairwise judgements.", n, n * (n - 1) / 2)),
    if (is.matrix(fit$normalised)) sframe_step("normalised", "Normalised columns",
      sframe_step_matrix(fit$normalised, "Criterion"),
      sprintf("Each of the %d columns is divided by its sum.", n)),
    sframe_step("weights", "Weights",
      sframe_step_columns(crit, "Criterion", list(Weight = fit$weights)),
      sprintf("The principal eigenvector gives %s the largest weight, %s.",
              sframe_step_top(crit, fit$weights), sframe_step_num(max(fit$weights)))),
    sframe_step("consistency", "Consistency", cons,
      if (is.na(fit$cr)) sprintf("No random index exists for %d criteria, so CR is not available.", n)
      else sprintf("CR = %s, %s 0.10.", sframe_step_num(fit$cr),
                   if (fit$cr < 0.10) "below" else "at or above"))
  )
}

sframe_steps_anp <- function(result, fit) {
  nodes <- names(fit$weights)
  name <- function(m) { dimnames(m) <- list(nodes, nodes); m }
  n <- length(nodes)
  list(
    if (is.matrix(fit$supermatrix)) sframe_step("supermatrix", "Supermatrix",
      sframe_step_matrix(name(fit$supermatrix), "Node"),
      sprintf("%d nodes, each column holding the influence on that node.", n)),
    sframe_step("weighted", "Weighted supermatrix",
      sframe_step_matrix(name(fit$normalised), "Node"),
      sprintf("Each of the %d columns is divided by its sum.", n)),
    if (is.matrix(fit$limit)) sframe_step("limit", "Limit supermatrix",
      sframe_step_matrix(name(fit$limit), "Node"),
      if (identical(fit$limit_method, "cesaro"))
        "A periodic network: the limit is its stationary vector."
      else sprintf("The supermatrix powers converged after %s.", sframe_count_noun(fit$iterations, "iteration"))),
    sframe_step("weights", "Weights",
      sframe_step_columns(nodes, "Node", list(Weight = fit$weights)),
      sprintf("%s has the largest limiting weight, %s.",
              sframe_step_top(nodes, fit$weights), sframe_step_num(max(fit$weights))))
  )
}

sframe_steps_dematel <- function(result, fit) {
  crit <- result$criteria %||% rownames(fit$total_relation)
  name <- function(m) { dimnames(m) <- list(crit, crit); m }
  n <- length(crit)
  tr <- fit$total_relation
  off <- row(tr) != col(tr)
  mmde <- result$mmde_threshold
  above_mean <- tr >= fit$threshold & off
  above_mmde <- if (length(mmde) && !is.na(mmde)) tr >= mmde & off else above_mean
  either <- (above_mean | above_mmde) & off
  idx <- which(either, arr.ind = TRUE)
  idx <- idx[order(-tr[idx]), , drop = FALSE]
  links <- data.frame(From = crit[idx[, 1]], To = crit[idx[, 2]],
                      Influence = tr[idx],
                      `Mean threshold` = above_mean[idx],
                      `MMDE threshold` = above_mmde[idx],
                      stringsAsFactors = FALSE, check.names = FALSE)
  only_one <- sum(xor(above_mean, above_mmde) & off)
  loo <- result$leave_one_out
  list(
    if (is.matrix(fit$direct)) sframe_step("direct", "Direct-influence matrix A",
      sframe_step_matrix(name(fit$direct), "Factor"),
      if (length(result$n_respondents) && !is.na(result$n_respondents))
        sprintf("The mean of %s, each covering %d factors.",
                sframe_count_noun(result$n_respondents, "respondent matrix", "respondent matrices"), n)
      else sprintf("%d factors, each row's influence on each column.", n)),
    sframe_step("normalised", "Normalised matrix X",
      sframe_step_matrix(name(fit$normalised), "Factor"),
      sprintf("A divided by its largest row or column sum, %s.",
              sframe_step_num(max(rowSums(fit$direct %||% fit$normalised), colSums(fit$direct %||% fit$normalised))))),
    sframe_step("total", "Total-relation matrix T",
      sframe_step_matrix(name(tr), "Factor"),
      sprintf("T = X(I \u2212 X)\u207b\u00b9, with values from %s to %s.",
              sframe_step_num(min(tr)), sframe_step_num(max(tr)))),
    sframe_step("prominence", "Given and received influence",
      sframe_step_columns(crit, "Factor", stats::setNames(
        list(fit$D, fit$R, fit$prominence, fit$relation),
        c("D", "R", "D + R", "D \u2212 R"))),
      sprintf("%s of the %d factors are net causes, with D \u2212 R above 0.",
              sum(fit$relation > 0), n)),
    sframe_step("threshold", "Relations at or above the threshold", links,
      if (length(mmde) && !is.na(mmde))
        sprintf("%d relations pass the mean threshold of %s and %d the MMDE threshold of %s, and %d pass only 1 of the 2.",
                sum(above_mean), sframe_step_num(fit$threshold), sum(above_mmde),
                sframe_step_num(mmde), only_one)
      else sprintf("%d relations pass the mean threshold of %s.", sum(above_mean),
                   sframe_step_num(fit$threshold))),
    if (is.data.frame(loo) && nrow(loo) > 0) sframe_step("leave_one_out",
      "Leaving out one respondent at a time", loo,
      sprintf("Kendall's \u03c4 on prominence runs from %s to %s, and %s.",
              sframe_step_num(min(loo[["Kendall's \u03c4"]], na.rm = TRUE)),
              sframe_step_num(max(loo[["Kendall's \u03c4"]], na.rm = TRUE)),
              if (max(loo[["Roles changed"]], na.rm = TRUE) == 0) "no factor changes role"
              else if (max(loo[["Roles changed"]], na.rm = TRUE) == 1) "at most 1 factor changes role"
              else sprintf("at most %d factors change role", max(loo[["Roles changed"]], na.rm = TRUE))))
  )
}

# A step's table as a report prints it: 3 decimals, the leading zero
# kept where a step value can exceed 1.
sframe_step_display <- function(table) {
  # A yes or no column, such as whether a relation passes a threshold,
  # prints Yes or No. The CSV keeps it as 1 or 0.
  flag <- vapply(table, is.logical, logical(1))
  table[flag] <- lapply(table[flag], function(x) ifelse(x, "Yes", "No"))
  num <- names(table)[vapply(table, is.numeric, logical(1))]
  # A column the result table bounds by 1 keeps that here (VIKOR's S, R and
  # Q print .229), and every other number keeps its leading zero.
  bounded <- intersect(attr(table, "sframe_format")$bounded %||% character(0), num)
  attr(table, "sframe_format") <- list(digits = 3, bounded = bounded,
                                       unbounded = setdiff(num, bounded))
  table
}

# Each method's equations as 1 compact display block in LaTeX, for the steps
# appendix only. The report body cites the method's source and its page on
# surveyframe.org explains it in words.
sframe_decision_equations <- function(test) {
  rows <- switch(as.character(test %||% ""),
    topsis = c(
      r"(r_{ij} = x_{ij} \big/ \sqrt{\textstyle\sum_i x_{ij}^2}, \quad v_{ij} = w_j r_{ij})",
      r"(D_i^{+} = \sqrt{\textstyle\sum_j (v_{ij} - v_j^{+})^2}, \quad D_i^{-} = \sqrt{\textstyle\sum_j (v_{ij} - v_j^{-})^2}, \quad C_i = D_i^{-} \big/ (D_i^{+} + D_i^{-}))"),
    vikor = c(
      r"(S_i = \textstyle\sum_j w_j \frac{f_j^{*} - f_{ij}}{f_j^{*} - f_j^{-}}, \quad R_i = \max_j w_j \frac{f_j^{*} - f_{ij}}{f_j^{*} - f_j^{-}})",
      r"(Q_i = v \frac{S_i - S^{*}}{S^{-} - S^{*}} + (1 - v) \frac{R_i - R^{*}}{R^{-} - R^{*}}, \quad DQ = 1 \big/ (n - 1))"),
    moora = c(
      r"(r_{ij} = x_{ij} \big/ \sqrt{\textstyle\sum_i x_{ij}^2}, \quad y_i = \textstyle\sum_{j \in B} w_j r_{ij} - \sum_{j \in C} w_j r_{ij})",
      r"(z_i = \max_j \lvert w_j r_j^{*} - w_j r_{ij} \rvert)"),
    smart = c(
      r"(u_{ij} = \frac{x_{ij} - \min_i x_{ij}}{\max_i x_{ij} - \min_i x_{ij}} \text{ (benefit)}, \quad u_{ij} = \frac{\max_i x_{ij} - x_{ij}}{\max_i x_{ij} - \min_i x_{ij}} \text{ (cost)})",
      r"(U_i = \textstyle\sum_j w_j u_{ij})"),
    waspas = c(
      r"(\bar{x}_{ij} = x_{ij} \big/ \max_i x_{ij} \text{ (benefit)}, \quad \bar{x}_{ij} = \min_i x_{ij} \big/ x_{ij} \text{ (cost)})",
      r"(Q_i = \lambda \textstyle\sum_j w_j \bar{x}_{ij} + (1 - \lambda) \prod_j \bar{x}_{ij}^{\,w_j})"),
    promethee = c(
      r"(\pi(a, b) = \textstyle\sum_j w_j P_j(a, b))",
      r"(\phi^{+}(a) = \frac{1}{n - 1} \textstyle\sum_b \pi(a, b), \quad \phi^{-}(a) = \frac{1}{n - 1} \sum_b \pi(b, a), \quad \phi(a) = \phi^{+}(a) - \phi^{-}(a))"),
    electre = c(
      r"(C(a, b) = \textstyle\sum_{j : g_j(a) \ge g_j(b)} w_j, \quad D(a, b) = \max_j \frac{\max(0,\, g_j(b) - g_j(a))}{\delta_j})",
      r"(a \text{ outranks } b \iff C(a, b) \ge c \text{ and } D(a, b) \le d)"),
    ahp = c(
      r"(A w = \lambda_{\max} w, \quad \textstyle\sum_j w_j = 1)",
      r"(CI = \frac{\lambda_{\max} - n}{n - 1}, \quad CR = CI \big/ RI)"),
    anp = c(
      r"(\bar{W}_{ij} = W_{ij} \big/ \textstyle\sum_i W_{ij}, \quad W^{\infty} = \lim_{k \to \infty} \bar{W}^{k})"),
    dematel = c(
      r"(X = A \big/ \max\big(\max_i \textstyle\sum_j a_{ij},\, \max_j \sum_i a_{ij}\big), \quad T = X (I - X)^{-1})",
      r"(D_i = \textstyle\sum_j t_{ij}, \quad R_j = \sum_i t_{ij}, \quad \text{prominence } D_i + R_i, \quad \text{relation } D_i - R_i)"),
    NULL)
  if (is.null(rows)) return(character(0))
  paste0("$$\n\\begin{aligned}\n", paste0("& ", rows, collapse = " \\\\\n"),
         "\n\\end{aligned}\n$$\n")
}

# The steps of 1 result as a long table, for a CSV: step, row, column and
# value, 1 line per number.
sframe_decision_steps_long <- function(steps) {
  parts <- lapply(steps %||% list(), function(s) {
    tbl <- s$table
    if (!is.data.frame(tbl) || nrow(tbl) == 0) return(NULL)
    # The row names every label column before the first number, so a pair
    # step reads "Harbour Suite to Old Mill" and a DEMATEL relation "cost to
    # catering". Plain ASCII keeps the CSV readable in any spreadsheet.
    is_value <- vapply(tbl, function(x) is.numeric(x) || is.logical(x), logical(1))
    first <- which(is_value[-1])[1] + 1L
    if (is.na(first)) return(NULL)
    rows <- do.call(paste, c(lapply(tbl[seq_len(first - 1L)], as.character),
                             sep = " to "))
    num <- names(tbl)[-seq_len(first - 1L)][is_value[-seq_len(first - 1L)]]
    if (!length(num)) return(NULL)
    data.frame(step = s$id,
               row = rep(rows, times = length(num)),
               column = rep(num, each = length(rows)),
               value = unlist(lapply(num, function(j) as.numeric(tbl[[j]])), use.names = FALSE),
               stringsAsFactors = FALSE)
  })
  parts <- Filter(Negate(is.null), parts)
  if (!length(parts)) {
    return(data.frame(step = character(0), row = character(0),
                      column = character(0), value = numeric(0)))
  }
  out <- do.call(rbind, parts)
  rownames(out) <- NULL
  out
}
