# R/plan_document.R
# The pre-analysis plan: render_report(instrument) with no data writes a plan a
# student can submit to OSF, Zenodo or an ethics committee, not a results
# page. 1 document, built here as a list of blocks, written as Markdown for
# Quarto (HTML, PDF, Word, OpenDocument) and as HTML for the built-in
# fallback, so both engines say the same thing:
#   1 title page: title, authors, version, date, the hash and how to verify
#   2 study  3 participant information  4 the questionnaire, branching in
#   words  5 scales and scoring  6 the pre-declared analyses  7 models and
#   amendments  8 references  9 to complete before submission.

sframe_verify_url <- "https://surveyframe.org/verify/"

# Item types in words.
sframe_type_words <- c(
  likert = "Rating scale", single_choice = "Single choice",
  multiple_choice = "Multiple choice", numeric = "Number",
  text = "Short text", textarea = "Long text", date = "Date",
  matrix = "Grid of rating scales", slider = "Slider", ranking = "Ranking",
  rating = "Star rating", pairwise_comparison = "Pairwise comparison",
  criteria_weight = "Criteria weights")

# Methods in plain words, for a reader who does not know the codes.
sframe_method_words <- function(method) {
  words <- c(
    frequency = "Frequencies and percentages", descriptives = "Descriptive statistics",
    missing_data = "Missing-data summary", quality = "Response quality checks",
    scale_descriptives = "Scale score descriptive statistics",
    reliability_alpha = "Cronbach's alpha (internal consistency)",
    reliability_omega = "McDonald's omega (internal consistency)",
    item_diagnostics = "Item diagnostics", crosstab = "Cross-tabulation",
    t_test_ind = "Welch's t test (independent samples)", mann_whitney = "Mann-Whitney U test",
    t_test_pair = "Paired samples t test", wilcoxon_pair = "Wilcoxon signed-rank test",
    mcnemar = "McNemar test", anova_one = "One-way ANOVA",
    kruskal_wallis = "Kruskal-Wallis test", anova_two = "Two-way ANOVA",
    ancova = "Analysis of covariance (ANCOVA)", repeated_anova = "Repeated-measures ANOVA",
    friedman = "Friedman test", chi_square = "Chi-squared test of association",
    fisher_exact = "Fisher's exact test", correlation_pearson = "Pearson correlation",
    correlation_spearman = "Spearman rank correlation",
    correlation_kendall = "Kendall rank correlation", partial_correlation = "Partial correlation",
    regression_linear = "Linear regression", regression_logistic_binary = "Binary logistic regression",
    regression_logistic_ordinal = "Ordinal logistic regression",
    regression_logistic_multinomial = "Multinomial logistic regression",
    firth_logistic = "Firth logistic regression", cochran_q = "Cochran's Q test",
    efa_readiness = "Factorability checks (KMO and Bartlett's test)",
    efa_solution = "Exploratory factor analysis", cfa_lavaan_syntax = "Confirmatory factor analysis (lavaan syntax)",
    sem_lavaan_syntax = "Structural equation model (lavaan syntax)",
    seminr_syntax = "PLS structural equation model (seminr syntax)",
    pls_sem = "PLS structural equation model (seminr syntax)", mediation = "Mediation analysis",
    moderation = "Moderation analysis", term_freq = "Word frequencies",
    ngram_freq = "Phrase frequencies", term_context = "Words in context",
    co_occurrence = "Word co-occurrence", co_occurrence_network = "Word co-occurrence network",
    tidy_sentiment = "Sentiment analysis", quanteda_dfm = "Document-feature matrix",
    topic_model_lda = "Topic model (LDA)", stm_topics = "Structural topic model",
    ahp = "Analytic hierarchy process (AHP)", anp = "Analytic network process (ANP)",
    dematel = "DEMATEL", topsis = "TOPSIS", vikor = "VIKOR", moora = "MOORA",
    smart = "SMART", waspas = "WASPAS", promethee = "PROMETHEE II", electre = "ELECTRE I")
  if (method %in% names(words)) words[[method]] else sframe_method_label(method)
}

# A plan block's method in words, as it runs. The independent samples t test
# runs as Welch's unless the block sets options$var_equal to TRUE.
sframe_block_method_words <- function(block) {
  m <- sframe_analysis_method(block)
  if (identical(m, "t_test_ind") && isTRUE(block$options$var_equal)) {
    return("Student's t test (independent samples, equal variances)")
  }
  sframe_method_words(m)
}

# When an assumption check fails, by the rules sframe_block_assumptions()
# applies, for each method that may declare an alternative.
sframe_assumption_fail_words <- function(method) {
  normal <- "Shapiro-Wilk p under .001, or under .05 with an absolute skewness of 1 or more"
  switch(method,
    t_test_ind = , anova_one = paste0(
      "a group's scores are clearly not normal (", normal, "), or a group has fewer than 30 respondents"),
    t_test_pair = paste0(
      "the paired differences are clearly not normal (", normal, "), or there are fewer than 30 pairs"),
    repeated_anova = paste0(
      "a measure is clearly not normal (", normal, "), or fewer than 30 respondents answer it"),
    correlation_pearson = paste0(
      "either variable is clearly not normal (", normal, "), has fewer than 30 respondents ",
      "or has a value more than 3 standard deviations from its mean"),
    chi_square = , crosstab = paste0(
      "more than 20% of the expected counts are under 5, or any expected count is under 1"),
    regression_logistic_binary = "the rarer outcome has fewer than 10 cases per predictor",
    "")
}

# The alternative a block declares for a failed assumption check, and the
# rule that switches to it, in 1 or 2 sentences, or "" when it declares none.
sframe_block_fallback_words <- function(block) {
  alt <- if (is.list(block$options)) block$options[["if_assumptions_fail"]]
  alt <- as.character(unlist(alt %||% character(0)))[1]
  if (is.na(alt) || !nzchar(alt)) return("")
  m <- sframe_analysis_method(block)
  rule <- sframe_assumption_fail_words(m)
  paste0("If an assumption check fails, ", sframe_method_in_sentence(sframe_method_words(alt)),
         " is reported in place of ", sframe_method_in_sentence(sframe_block_method_words(block)),
         ", with the planned result beside it.",
         if (nzchar(rule)) paste0(" A check fails when ", rule, "."))
}

# The rules a data quality question applies, 1 sentence each, saying which
# exclude and which only flag: the speed cut-off, missing answers,
# straight-lining within each scale or grid or across the whole survey,
# duplicate submissions, answers outside the accepted range and the
# screening answers. Empty for any other block. The attention checks are
# stated with the checks.
sframe_quality_rule_words <- function(block, instrument) {
  if (!identical(tryCatch(sframe_analysis_method(block), error = function(e) ""), "quality")) {
    return(character(0))
  }
  o <- if (is.list(block$options)) block$options else list()
  num <- function(x, default = NULL) {
    v <- suppressWarnings(as.numeric(unlist(x %||% default)))
    if (length(v) == 1 && is.finite(v)) v else default
  }
  exclude <- as.character(unlist(o$exclude %||% character(0)))
  fate <- function(kind) if (kind %in% exclude) "is excluded." else "is flagged, and kept."
  out <- character(0)
  time_min <- num(o$time_min)
  ratio <- num(o$speed_ratio)
  share <- function(r) {
    named <- c("0.5" = "half", "0.25" = "a quarter", "0.2" = "a fifth")
    if (abs(r - 1 / 3) < 1e-6) return("a third")
    key <- format(r)
    if (key %in% names(named)) named[[key]] else paste0(format(round(r * 100, 1)), "%")
  }
  if (!is.null(time_min) || !is.null(ratio)) {
    cut <- c(if (!is.null(time_min)) paste(format(time_min), "seconds"),
             if (!is.null(ratio)) paste(share(ratio), "of the median completion time"))
    out <- c(out, paste0("A respondent who takes less than ", paste(cut, collapse = " or less than "),
                         if (length(cut) == 2) ", whichever cut-off is larger," else "",
                         " ", fate("speed")))
  }
  miss <- num(o$missing_threshold, 0.2)
  out <- c(out, paste0("A respondent who leaves more than ", format(round(miss * 100, 1)),
                       "% of the questions shown unanswered ", fate("missing")))
  min_items <- num(o$straightline_min_items, 4)
  scope <- as.character(unlist(o$straightline_scope %||% "scale"))[1]
  if (scope %in% c("scale", "both")) {
    out <- c(out, paste0("A respondent who gives the same answer to every item of a scale or grid of ",
                         format(min_items), " or more items ", fate("straightline")))
  }
  if (scope %in% c("survey", "both")) {
    out <- c(out, paste0("A respondent who gives the same answer to every rating question in the survey ",
                         fate("straightline")))
  }
  window <- num(o$duplicate_window, 60)
  out <- c(out, paste0("A repeated respondent id",
                       if (window > 0) paste0(", or a submission with the same answers as an earlier one ",
                                              "started within ", format(window), " minutes of it,") else "",
                       " ", if ("duplicate" %in% exclude) "is excluded, keeping the first." else fate("duplicate")))
  if ("range" %in% exclude) {
    out <- c(out, "A respondent with an answer outside a question's accepted range is excluded.")
  }
  answers <- o$exclude_answers
  if (is.list(answers) || is.character(answers)) {
    for (id in names(answers)) {
      it <- Filter(function(x) identical(x$id, id), instrument$items %||% list())
      if (!length(it)) next
      vals <- as.character(unlist(answers[[id]], use.names = FALSE))
      cs <- sframe_item_choice_set(instrument, it[[1]])
      labs <- if (!is.null(cs)) stats::setNames(as.character(unlist(cs$labels)),
                                               as.character(unlist(cs$values))) else character(0)
      words <- paste0("\u201c", ifelse(vals %in% names(labs), unname(labs[vals]), vals), "\u201d")
      words <- if (length(words) > 1) {
        paste(paste(words[-length(words)], collapse = ", "), "or", words[length(words)])
      } else words
      out <- c(out, paste0("A respondent who answers ", words, " to \u201c",
                           as.character(it[[1]]$label %||% id)[1],
                           "\u201d is excluded, whatever else they answer."))
    }
  }
  removed <- as.character(unlist(o$exclude_respondents %||% character(0), use.names = FALSE))
  if (length(removed)) {
    out <- c(out, paste0(if (length(removed) == 1) "The response of respondent " else
                           "The responses of respondents ",
                         sframe_and_list(removed),
                         if (length(removed) == 1) " was" else " were",
                         " removed from the analysis by an amendment and ",
                         if (length(removed) == 1) "is" else "are", " excluded."))
  }
  out
}

# A method's words inside a sentence: "the" in front, and a lower case first
# letter, except for a name such as Pearson or a possessive such as Welch's.
sframe_method_in_sentence <- function(words) {
  if (grepl("^[A-Z][A-Za-z]+'s ", words)) return(words)
  named <- "^(Pearson|Spearman|Kendall|Mann|Wilcoxon|Kruskal|Friedman|Firth|McNemar)"
  if (!grepl(named, words)) words <- paste0(tolower(substr(words, 1, 1)), substring(words, 2))
  paste("the", words)
}

# --- blocks -----------------------------------------------------------------
# Each block is a list with a type. Text from the instrument is plain text and
# is escaped by each writer. md = TRUE marks text already in Markdown (the
# method references), which the HTML writer converts.
sframe_pb <- function(type, ...) list(type = type, ...)

sframe_plan_blocks <- function(instrument, title = NULL, authors = NULL,
                               references = NULL) {
  meta <- instrument$meta %||% list()
  out <- list()
  # The instrument's references, the caller's, and each planned method's,
  # so a [@key] in any text resolves to (Author, Year) and the list at the
  # end holds every work the plan relies on.
  ref_index <- sframe_reference_index(instrument, references)
  for (k in c(sframe_plan_method_keys(instrument), "r_core", "surveyframe")) {
    if (is.null(ref_index[[k]])) ref_index[[k]] <- sframe_builtin_reference(k)
  }
  # The instrument's references a part of it cites: "study", "model:<id>",
  # "plan:<block id>", as cited_by records them, written as [@a; @b].
  cites <- function(target) {
    keys <- vapply(Filter(function(r) target %in% (r$cited_by %||% character(0)),
                          instrument$references %||% list()),
                   function(r) as.character(r$id), character(1))
    if (length(keys)) paste0("[", paste0("@", keys, collapse = "; "), "]") else ""
  }
  # The resolver writes HTML entities, turned back into text here so each
  # writer escapes once.
  cite <- function(x) {
    if (!length(x) || !length(ref_index)) return(x)
    out <- sframe_resolve_citations(x, ref_index)
    ifelse(out == x, x, sframe_html_unescape(out))
  }
  add <- function(...) {
    b <- sframe_pb(...)
    if (!isTRUE(b$md)) {
      if (!is.null(b$text)) b$text <- cite(b$text)
      if (!is.null(b$items)) b$items <- cite(b$items)
      # Question wording and answer options may cite a reference too.
      if (!is.null(b$entries)) b$entries <- lapply(b$entries, function(q) {
        q$text <- cite(q$text)
        if (length(q$options)) q$options <- cite(q$options)
        q
      })
    }
    out[[length(out) + 1L]] <<- b
  }
  hash <- sframe_hash_value(instrument)
  authors_raw <- authors %||% meta$authors
  authors <- sframe_author_lines(authors_raw)

  # 1 Title page
  add("title", text = title %||% sframe_plan_title(instrument))
  add("kv", label = "Questionnaire", text = meta$title %||% "Untitled")
  if (length(authors)) add("kv", label = if (length(authors) == 1) "Author" else "Authors",
                              text = paste(authors, collapse = "; "))
  add("kv", label = "Version", text = as.character(meta$version %||% instrument$version %||% ""))
  add("kv", label = "Date", text = sframe_plan_date())
  if (!is.null(sealed <- sframe_seal_sentence(instrument))) add("kv", label = "Status", text = sealed)
  # On its own line, as code, so a PDF neither hyphenates it nor runs it
  # past the margin.
  add("kv", label = "Questionnaire hash (SHA-256)", text = "")
  add("p", text = paste0("`", hash, "`"), md = TRUE)
  add("p", text = paste0(sframe_written_by(authors_raw, "This plan"),
                         " using surveyframe [@surveyframe] in R [@r_core]. It describes the questionnaire file ",
                         "with the SHA-256 hash above: a .sframe file with this hash holds exactly these ",
                         "questions, scales and planned analyses, and can be checked at ",
                         sframe_verify_url, " or with read_sframe() in R."))

  # 2 Study
  add("h2", text = "Study")
  st <- instrument$study %||% list()
  if (nzchar(meta$description %||% "")) add("kv", label = "Purpose", text = meta$description)
  if (nzchar(st$problem %||% "")) add("kv", label = "Research problem", text = st$problem)
  objs <- st$objectives %||% list()
  trace <- sframe_report_study(instrument)$trace
  if (length(objs) && !(is.data.frame(trace) && nrow(trace))) {
    add("kv", label = "Objectives", text = "")
    add("list", items = vapply(objs, function(o) {
      paste0(o$id %||% "", if (nzchar(o$id %||% "")) ": ", o$text %||% o$objective %||% "")
    }, character(1)))
  }
  if (is.data.frame(trace) && nrow(trace)) {
    add("table", caption = "Objectives and the research questions that serve them", df = trace)
  }
  if (nzchar(cites("study"))) add("kv", label = "The study draws on", text = cites("study"))
  smp <- st$sampling %||% list()
  if (length(smp)) {
    method <- smp$method %||% ""
    if (identical(method, "other")) method <- smp$method_other %||% "other"
    if (nzchar(smp$population %||% "")) add("kv", label = "Population", text = smp$population)
    if (nzchar(method)) add("kv", label = "Sampling method", text = gsub("_", " ", method))
    if (length(smp$planned_n) == 1 && !is.na(smp$planned_n)) {
      add("kv", label = "Planned sample size", text = as.character(smp$planned_n))
    }
  }
  kept <- st$storage %||% list()
  if (nzchar(sframe_storage_label(kept$place))) {
    add("kv", label = "Where the answers are stored", text = sframe_storage_label(kept$place))
  }
  if (nzchar(kept$access %||% "")) add("kv", label = "Who can see the answers", text = kept$access)
  if (nzchar(kept$retention %||% "")) add("kv", label = "How long the answers are kept", text = kept$retention)
  if (!nzchar(meta$description %||% "") && !length(st)) {
    add("p", text = "The questionnaire records no study description.")
  }

  # 3 Participant information
  add("h2", text = "Participant information")
  rd <- instrument$render %||% list()
  wl <- rd$welcome %||% list()
  if (nzchar(wl$title %||% "")) add("kv", label = "Welcome title", text = wl$title)
  if (nzchar(wl$intro_text %||% "")) add("kv", label = "Introduction", text = wl$intro_text)
  if (nzchar(wl$consent_text %||% "")) {
    add("kv", label = if (isTRUE(wl$consent_required)) "Consent (required to start)" else "Consent",
        text = wl$consent_text)
  }
  if (nzchar(rd$thankyou$message %||% "")) add("kv", label = "Thank-you message", text = rd$thankyou$message)
  if (!length(wl) && is.null(rd$thankyou$message)) {
    add("p", text = "The questionnaire holds no welcome, consent or thank-you text.")
  }

  # 4 The questionnaire
  add("h2", text = "The questionnaire", new_page = TRUE)
  add("p", text = "The questions in the order respondents see them.")
  choices <- instrument$choices %||% list()
  names(choices) <- vapply(choices, function(cs) cs$id %||% "", character(1))
  items <- instrument$items %||% list()
  labels <- stats::setNames(vapply(items, function(it) it$label %||% it$id, character(1)),
                            vapply(items, function(it) it$id, character(1)))
  # Each question on its own numbered line with its id and type, and its
  # answer options below it, 1 per line. A run of Likert items that share 1
  # answer set prints the set once, above the run.
  set_of <- function(it) if (identical(it$type, "likert")) it$choice_set %||% "" else ""
  run_len <- function(k) {
    cs <- set_of(items[[k]]); if (!nzchar(cs)) return(1L)
    j <- k
    while (j < length(items) && identical(set_of(items[[j + 1L]]), cs)) j <- j + 1L
    j - k + 1L
  }
  n <- 0L
  qs <- list()
  shared_until <- 0L
  flush <- function() if (length(qs)) {
    add("questions", entries = qs, start = qs[[1]]$n); qs <<- list()
  }
  for (k in seq_along(items)) {
    it <- items[[k]]
    if (identical(it$type, "section_break")) {
      flush(); add("h3", text = it$label %||% "Section")
      if (nzchar(it$section_intro %||% "")) add("p", text = it$section_intro)
      next
    }
    if (identical(it$type, "text_block")) { flush(); add("p", text = it$label %||% ""); next }
    n <- n + 1L
    cs <- choices[[it$choice_set %||% ""]]
    opts <- if (!is.null(cs)) as.character(cs$labels %||% cs$values) else NULL
    if (k > shared_until && !is.null(opts) && run_len(k) >= 2L) {
      flush()
      shared_until <- k + run_len(k) - 1L
      add("optionset", text = sprintf("Questions %d to %d share these answer options:",
                                      n, n + run_len(k) - 1L), items = opts)
    }
    if (k <= shared_until) opts <- NULL
    range_txt <- sframe_item_range_text(it)
    rules <- Filter(function(b) identical(b$item_id, it$id), instrument$branching %||% list())
    rule_txt <- paste(vapply(rules, sframe_branch_words, character(1), labels = labels, choices = choices,
                             items = items), collapse = " ")
    notes <- paste0(if (nzchar(range_txt)) paste0("Accepted values ", range_txt, ".") else "",
                    if (nzchar(range_txt) && nzchar(rule_txt)) " " else "", rule_txt)
    qs[[length(qs) + 1L]] <- list(
      n = n, text = it$label %||% it$id, id = it$id,
      type = paste0(sframe_type_words[[it$type]] %||% it$type,
                    if (isTRUE(it$required)) ", required" else ""),
      notes = notes, options = opts)
  }
  flush()

  # 5 Scales and scoring
  add("h2", text = "Scales and scoring")
  scales <- instrument$scales %||% list()
  if (length(scales)) {
    df <- data.frame(
      Scale = vapply(scales, function(s) paste0(s$label %||% s$id, " (", s$id, ")"), character(1)),
      Items = vapply(scales, function(s) paste(unlist(s$items), collapse = ", "), character(1)),
      Reversed = vapply(scales, function(s) {
        r <- unlist(s$reverse_items %||% character(0)); if (length(r)) paste(r, collapse = ", ") else "none"
      }, character(1)),
      Score = vapply(scales, function(s) if (identical(s$method, "sum")) "sum" else "mean", character(1)),
      `Missing answers` = vapply(scales, function(s) {
        k <- s$min_valid %||% length(s$items)
        if (k >= length(s$items)) paste(sframe_all_items_words(length(s$items)), "needed")
        else paste("at least", k, "of", length(s$items), "items")
      }, character(1)),
      check.names = FALSE, stringsAsFactors = FALSE)
    # The source each scale was adapted from, where a reference cites it.
    src <- vapply(scales, function(s) cite(cites(paste0("scale:", s$id))), character(1))
    if (any(nzchar(src))) df$Source <- src
    add("table", caption = "Scales and how they are scored", df = df)
  } else {
    add("p", text = "The questionnaire has no scales.")
  }

  # 6 Pre-declared analyses
  add("h2", text = "Pre-declared analysis plan", new_page = TRUE)
  plan <- instrument$analysis_plan %||% list()
  if (!length(plan)) add("p", text = "The questionnaire plans no analyses yet.")
  plan_labels <- sframe_plan_labels(plan)
  for (i in seq_along(plan)) {
    b <- plan[[i]]
    m <- sframe_analysis_method(b)
    # Each research question kept on 1 printed page where it fits.
    add("group", open = TRUE)
    add("h3", text = sframe_plan_heading(plan_labels[i], b$research_question))
    d <- sframe_plan_declaration(b)
    for (l in names(d)) add("kv", label = l, text = d[[l]])
    add("kv", label = "Method", text = sframe_block_method_words(b))
    fallback <- sframe_block_fallback_words(b)
    if (nzchar(fallback)) add("kv", label = "If assumptions fail", text = fallback)
    screening <- sframe_quality_rule_words(b, instrument)
    if (length(screening)) add("kv", label = "Screening rules", text = paste(screening, collapse = " "))
    vars <- sframe_analysis_vars(b)
    model_ids <- vapply(instrument$models %||% list(), function(md) md$id %||% "", character(1))
    for (v in intersect(vars, model_ids)) {
      add("kv", label = "Model", text = sframe_model_words(instrument$models[[match(v, model_ids)]]))
    }
    vars <- setdiff(vars, model_ids)
    # Each variable by its label, with its id for matching the data's
    # columns, where the line listed bare ids such as sat_1, sat_2.
    if (length(vars)) {
      labs <- sframe_label_lookup(instrument)[vars]
      shown <- ifelse(is.na(labs) | labs == vars, vars, paste0(labs, " (", vars, ")"))
      add("kv", label = "Variables", text = sframe_join_labels(shown))
    } else if (nzchar(every <- sframe_plan_vars_text(b, instrument))) {
      add("kv", label = "Variables", text = every)
    }
    if (identical(m, "ahp")) {
      n_crit <- sframe_plan_ahp_criteria(instrument, b)
      if (!is.na(n_crit)) add("kv", label = "Note", text = sframe_ahp_plan_note(n_crit))
    }
    alpha <- b$options$alpha
    if (sframe_method_uses_alpha(m)) {
      add("kv", label = "Significance level", text = if (is.numeric(alpha) && length(alpha) == 1) {
        paste0("alpha = ", alpha)
      } else "alpha = .05, the package default")
    }
    # An AHP block past 10 criteria, said before the survey is deployed.
    ahp_warn <- if (identical(m, "ahp")) sframe_ahp_limit_notes(list(analysis_plan = list(b), items = items)) else character(0)
    if (length(ahp_warn)) add("kv", label = "Warning", text = ahp_warn[1])
    # The method's references and the block's own in one citation, as APA
    # writes it, "(Cohen, 1988; Field, 2018)", where each key was cited on
    # its own and printed "(Field, 2018) (Cohen, 1988)".
    keys <- setdiff(sframe_method_citation_keys(m), c("r_core", "surveyframe"))
    own <- vapply(Filter(function(r) paste0("plan:", b$id %||% "") %in% (r$cited_by %||% character(0)),
                         instrument$references %||% list()),
                  function(r) as.character(r$id), character(1))
    keys <- unique(c(keys, own))
    if (length(keys)) {
      add("kv", label = if (length(keys) > 1) "Method references" else "Method reference",
          text = paste0("[", paste0("@", keys, collapse = "; "), "]"))
    }
    add("group", open = FALSE)
  }

  # 6b The preregistration fields the study declares.
  pr <- instrument$study$preregistration %||% list()
  filled <- Filter(function(f) nzchar(trimws(as.character(pr[[f]] %||% "")[1])), sframe_preregistration_fields)
  alphas <- unique(unlist(lapply(plan, function(b) b$options$alpha)))
  if (length(filled) || length(alphas)) {
    add("h2", text = "Preregistration")
    for (f in filled) add("kv", label = sframe_prereg_labels[[f]], text = as.character(pr[[f]])[1])
    if (length(alphas)) add("kv", label = "Significance level", text = paste0("alpha = ", paste(alphas, collapse = ", ")))
  }
  # 7 Models and amendments
  models <- instrument$models %||% list()
  if (length(models)) {
    add("h2", text = "Models")
    add("list", items = vapply(models, function(md) {
      own <- cites(paste0("model:", md$id %||% ""))
      paste0(sframe_model_words(md), if (nzchar(own)) paste0(" It draws on ", own, "."))
    }, character(1)))
  }
  add("h2", text = "Amendments")
  am <- sframe_report_amendments(instrument)
  if (!is.null(am)) {
    add("table", caption = "Amendments, in the order they were recorded",
        df = am[, c("Date", "Kind", "Reason", "What changed", "Author"), drop = FALSE])
    for (k in seq_len(nrow(am))) {
      if (nzchar(am$`Deviation report`[k])) {
        add("kv", label = sprintf("Deviation report, amendment %d", k), text = am$`Deviation report`[k])
      }
    }
  } else {
    add("p", text = "None. This is the questionnaire as first planned.")
  }

  # 8 References, with R and surveyframe, which every plan relies on
  for (k in c("r_core", "surveyframe")) ref_index[[k]] <- ref_index[[k]] %||% sframe_builtin_reference(k)
  ref_html <- vapply(ref_index, function(r) {
    sframe_format_reference_html(r) %||% sprintf(
      "Reference '%s' (type %s) could not be formatted. Add its details, or cite it as written.",
      htmltools_escape(r$id), htmltools_escape(r$type %||% "unknown"))
  }, character(1))
  ref_md <- vapply(ref_html, sframe_html_to_md, character(1))
  keep <- !duplicated(ref_md) & nzchar(ref_md)
  ord <- order(tolower(ref_md[keep]))
  add("h2", text = "References")
  add("refs", md = TRUE, items = unname(ref_md[keep][ord]), html = unname(ref_html[keep][ord]))

  out
}

# "This plan was written by A and B", or "This plan was written" when the
# instrument names no author. `authors` as meta$authors holds them.
sframe_written_by <- function(authors, what, verb = "was") {
  names <- vapply(sframe_author_list(authors), function(a) as.character(a$name %||% "")[1], character(1))
  names <- names[!is.na(names) & nzchar(trimws(names))]
  if (!length(names)) return(paste(what, verb, "written"))
  who <- if (length(names) == 1) names else
    paste(paste(names[-length(names)], collapse = ", "), "and", names[length(names)])
  paste(what, verb, "written by", who)
}

# What a preregistration also asks for that the instrument does not yet
# say: each empty preregistration field, the significance level when no
# block sets one, the decision rule of a block with hypotheses and none,
# a data quality question when exclusion rules are written in words only and
# a missing data answer that disagrees with a scale's own rule.
# SurveyStudio lists them beside its plan buttons and render_report() names
# them in a message, so the plan itself states only what was planned.
sframe_plan_todo <- function(instrument) {
  plan <- instrument$analysis_plan %||% list()
  pr <- instrument$study$preregistration %||% list()
  filled <- Filter(function(f) nzchar(trimws(as.character(pr[[f]] %||% "")[1])), sframe_preregistration_fields)
  todo <- unname(unlist(sframe_prereg_labels[setdiff(sframe_preregistration_fields, filled)]))
  if (!length(unlist(lapply(plan, function(b) b$options$alpha)))) todo <- c(todo, "Significance level")
  no_rule <- which(vapply(plan, function(b) {
    d <- sframe_plan_declaration(b)
    any(grepl("hypothesis", names(d))) && !"Planned decision rule" %in% names(d)
  }, logical(1)))
  n_crit <- vapply(plan, function(b) {
    if (identical(sframe_analysis_method(b), "ahp")) sframe_plan_ahp_criteria(instrument, b) else NA_integer_
  }, integer(1))
  over <- which(!is.na(n_crit) & n_crit > sframe_comparison_max)
  c(todo, if (length(no_rule)) paste0("Decision rule, RQ ", no_rule),
    if (sframe_exclusions_unplanned(instrument))
      "A data quality question for the exclusion rules, which are in words only, so the Quality screen excludes no one",
    vapply(sframe_missing_rule_conflicts(instrument), function(cf) paste0(
      "Missing data to match scale '", cf$scale, "': the preregistration says ", cf$text_rule,
      ", and the scale needs ", cf$scale_rule), character(1)),
    if (length(over)) paste0("Criteria, RQ ", over, ": ", n_crit[over],
                             " is more than AHP's limit of ", sframe_comparison_max))
}

# The number of criteria an AHP block's pairwise item compares, or NA.
sframe_plan_ahp_criteria <- function(instrument, block) {
  ref <- as.character(unlist(block$roles[["pairwise"]] %||% character(0)))[1]
  if (is.na(ref) || !nzchar(ref)) return(NA_integer_)
  hit <- Filter(function(it) identical(it$id, ref), instrument$items %||% list())
  if (!length(hit)) return(NA_integer_)
  length(hit[[1]]$comparison_items %||% character(0))
}

# Studio's Check screen: 1 sentence per AHP block, naming its item, how
# many criteria it compares and the limit of 10, with the reason.
sframe_ahp_check_sentences <- function(instrument) {
  plan <- instrument$analysis_plan %||% list()
  out <- character(0)
  for (b in plan) {
    if (!identical(sframe_analysis_method(b), "ahp")) next
    n <- sframe_plan_ahp_criteria(instrument, b)
    if (is.na(n)) next
    ref <- as.character(unlist(b$roles[["pairwise"]]))[1]
    out <- c(out, paste0(
      "AHP, ", b$id %||% "", ": item ", ref, " compares ", n, " criteria",
      if (n > sframe_comparison_max) paste0(", more than the limit of ", sframe_comparison_max) else
        paste0(", within the limit of ", sframe_comparison_max),
      ". ", sframe_ahp_limit_reason()))
  }
  out
}

# The plan document's note on an AHP block: how many criteria it compares,
# and why the limit is 10 (sframe_ahp_limit_reason(), with pandoc citations).
sframe_ahp_plan_note <- function(n) {
  paste0("The pairwise item compares ", n, " criteria. ",
         if (n > sframe_comparison_max) paste0("That is more than the limit of ", sframe_comparison_max, ". ") else "",
         "A consistency ratio can be computed for up to 10 criteria, where the ",
         "random index table ends [@saaty_1987, p. 171], and Saaty advises comparing ",
         "fewer than 10 elements, so that each priority stays above about 10% and ",
         "small errors in the judgements do not change the order [@saaty_1987, p. 172].")
}

# The built-in reference keys a method cites, and every planned method's.
sframe_method_citation_keys <- function(method) {
  keys <- vapply(Filter(function(cit) method %in% cit$use, .sframe_citations),
                 function(cit) cit$key, character(1))
  unname(keys[keys %in% names(.sframe_citation_csl)])
}

sframe_plan_method_keys <- function(instrument) {
  unique(unlist(lapply(instrument$analysis_plan %||% list(), function(b) {
    sframe_method_citation_keys(sframe_analysis_method(b))
  })))
}

# The works every report cites without being added: surveyframe and R, then
# each planned method's reference, with what cites it. SurveyStudio's
# References screen lists them beside the instrument's own, so the user
# sees every work the report will list. A data frame: key, apa (Markdown,
# APA 7) and cited_for.
sframe_auto_references <- function(instrument) {
  keys <- c("surveyframe", "r_core")
  cited_for <- c(surveyframe = "Every report and plan", r_core = "Every report and plan")
  for (b in instrument$analysis_plan %||% list()) {
    m <- sframe_analysis_method(b)
    for (k in sframe_method_citation_keys(m)) {
      what <- sframe_method_words(m)
      cited_for[[k]] <- if (k %in% names(cited_for)) paste(unique(c(strsplit(cited_for[[k]], "; ")[[1]], what)), collapse = "; ") else what
      keys <- c(keys, k)
    }
  }
  keys <- unique(keys)
  # Each work's APA text, with the version and years filled in as
  # sframe_citations_for_test() fills them.
  fill <- c("{version}" = tryCatch(as.character(utils::packageVersion("surveyframe")), error = function(e) ""),
            "{year}" = .sframe_release_year(), "{r_year}" = R.version$year)
  text_of <- function(k) {
    a <- as.character(.sframe_citations[[k]]$apa %||% k)[1]
    for (f in names(fill)) a <- gsub(f, fill[[f]], a, fixed = TRUE)
    a
  }
  data.frame(key = keys, apa = vapply(keys, text_of, character(1)),
             cited_for = unname(cited_for[keys]), stringsAsFactors = FALSE, row.names = NULL)
}

# Where one of the questionnaire's own references is used, in words, for the
# References screen's "Cited by" column. Joins the places its cited_by names
# with the research questions whose plan names it as a source or cites it for
# the test or its fallback. "Questionnaire" shows when no single part is named.
sframe_reference_uses <- function(ref, instrument) {
  id <- as.character(ref$id %||% "")[1]
  plan <- instrument$analysis_plan %||% list()
  labels <- sframe_plan_labels(plan)
  plan_ids <- vapply(plan, function(b) as.character(b$id %||% "")[1], character(1))
  named <- vapply(plan, function(b) {
    fallback <- b$options$if_assumptions_fail %||% character(0)
    keys <- c(unlist(b$reporting_references), unlist(b$citations),
              unlist(lapply(c(sframe_analysis_method(b), fallback), sframe_method_citation_keys)))
    id %in% keys
  }, logical(1))
  targets <- as.character(unlist(ref$cited_by %||% character(0)))
  named <- named | paste0("plan:", plan_ids) %in% targets
  words <- vapply(targets[!grepl("^(plan:|instrument$)", targets)], function(target) {
    at <- sub("^[a-z]+:", "", target)
    switch(sub(":.*$", "", target),
      study = "Study",
      item = paste("Item", at),
      model = paste("Model", at),
      scale = {
        s <- Find(function(s) identical(as.character(s$id), at), instrument$scales %||% list())
        paste("Scale", s$label %||% at)
      },
      hypothesis = {
        i <- match(at, plan_ids)
        paste("Hypotheses of", if (is.na(i)) at else labels[i])
      },
      target)
  }, character(1), USE.NAMES = FALSE)
  out <- unique(c(words, labels[named]))
  if (length(out)) paste(out, collapse = ", ") else "Questionnaire"
}

# The plan's date in words, 14 November 2026, as plan.qmd's title shows it.
sframe_plan_date <- function(date = Sys.Date()) {
  sub("^0", "", format(as.Date(date), "%d %B %Y"))
}

sframe_plan_title <- function(instrument) {
  paste0("Pre-analysis plan: ", instrument$meta$title %||% "Untitled")
}

# A branching rule in words, for the questionnaire section.
sframe_branch_words <- function(b, labels, choices, items) {
  dep <- b$depends_on %||% ""
  dep_item <- Filter(function(it) identical(it$id, dep), items)
  cs <- if (length(dep_item)) choices[[dep_item[[1]]$choice_set %||% ""]] else NULL
  vals <- as.character(unlist(b$value))
  # A list of values may be stored as 1 comma-separated text.
  if (length(vals) == 1 && identical(b$operator, "%in%")) vals <- trimws(strsplit(vals, ",", fixed = TRUE)[[1]])
  if (!is.null(cs)) {
    lab <- stats::setNames(as.character(cs$labels %||% cs$values), as.character(cs$values))
    vals <- ifelse(vals %in% names(lab), lab[vals], vals)
  }
  op <- switch(b$operator %||% "==", "==" = "is", "!=" = "is not", "%in%" = "is one of",
               ">" = "is more than", "<" = "is less than", ">=" = "is at least",
               "<=" = "is at most", b$operator)
  what <- if (identical(b$action, "hide")) "Hidden when" else "Shown only when"
  paste0(what, " '", labels[[dep]] %||% dep, "' ", op, " ",
         paste(vals, collapse = if (length(vals) > 2) ", " else " or "), ".")
}

sframe_html_to_md <- function(h) {
  h <- gsub("</?(em|i)>", "*", h)
  sframe_html_unescape(gsub("<[^>]+>", "", h))
}

sframe_html_unescape <- function(h) {
  for (e in list(c("&ndash;", "\u2013"), c("&mdash;", "\u2014"), c("&nbsp;", " "),
                 c("&lt;", "<"), c("&gt;", ">"), c("&quot;", "\""), c("&#39;", "'"),
                 c("&amp;", "&"))) {
    h <- gsub(e[1], e[2], h, fixed = TRUE)
  }
  h
}

# --- writers ------------------------------------------------------------------
sframe_md_escape <- function(x) gsub("([\\\\`*_\\[\\]<>#|$])", "\\\\\\1", x, perl = TRUE)

sframe_plan_md <- function(blocks) {
  txt <- function(b) if (isTRUE(b$md)) b$text else sframe_md_escape(b$text)
  unlist(lapply(blocks, function(b) switch(b$type,
    title = character(0),
    group = character(0),
    h2 = c(paste("##", sframe_md_escape(b$text)), ""),
    h3 = c(paste("###", sframe_md_escape(b$text)), ""),
    p = c(txt(b), ""),
    kv = c(paste0("**", b$label, ":** ", txt(b)), ""),
    list = c(paste0("- ", if (isTRUE(b$md)) b$items else sframe_md_escape(b$items)), ""),
    refs = c(paste0("- ", b$items), ""),
    olist = c(paste0(seq(b$start, length.out = length(b$items)), ". ", sframe_md_escape(b$items)), ""),
    questions = unlist(lapply(b$entries, function(q) c(
      paste0(q$n, ". ", sframe_md_escape(q$text), " (`", q$id, "`, ", q$type, ")",
             if (nzchar(q$notes)) paste0(". ", sframe_md_escape(q$notes)) else ""),
      if (length(q$options)) c("", paste0("    - ", sframe_md_escape(q$options))),
      ""))),
    optionset = c(sframe_md_escape(b$text), "", paste0("- ", sframe_md_escape(b$items)), ""),
    table = c(sframe_md_pipe_table(b$df), "", paste0(": ", b$caption), ""),
    fill = c(paste0("**", b$label, ":** ", sframe_md_escape(b$text)), "",
             if (is.null(b$value)) "\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_"
             else paste0("Stated in the questionnaire file: ", sframe_md_escape(b$value)), ""))))
}

# A pipe table, escaped, with no knitr needed.
sframe_md_pipe_table <- function(df) {
  esc <- function(x) gsub("|", "\\|", sframe_md_escape(as.character(x)), fixed = TRUE)
  c(paste0("| ", paste(esc(names(df)), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    apply(df, 1, function(r) paste0("| ", paste(esc(r), collapse = " | "), " |")))
}

# The A4 page for the plan and the registration answers. Chrome draws the
# footer boxes when it prints: the title and the questionnaire's short hash
# on the left and the page number on the right. The title sits in a CSS
# string, so a quote, a backslash or a "<" in it is escaped.
sframe_print_css <- function(title, hash) {
  s <- gsub("\\", "\\\\", paste(as.character(title), collapse = " "), fixed = TRUE)
  s <- gsub("\"", "\\\"", s, fixed = TRUE)
  s <- gsub("<", "\\3c ", s, fixed = TRUE)
  s <- gsub("[\r\n]+", " ", s)
  foot <- "font: 8pt system-ui, sans-serif; color: #52606d;"
  paste(
    "@page {",
    "  size: A4;",
    "  margin: 20mm 18mm;",
    sprintf("  @bottom-left { content: \"%s \\00b7  %s\"; %s }", s, hash, foot),
    sprintf("  @bottom-right { content: \"Page \" counter(page) \" of \" counter(pages); %s }", foot),
    "}",
    ".sf-long { overflow-wrap: anywhere; }",
    "@media print {",
    "  .sf-print-link { display: none; }",
    "  .sf-new-page { break-before: page; }",
    "  .sf-keep { break-inside: avoid; }",
    "  h1, h2, h3 { break-after: avoid; }",
    "  caption, thead { break-after: avoid; }",
    "  figure { break-inside: avoid; }",
    "  figcaption { break-after: avoid; }",
    "  tbody tr:first-child { break-before: avoid; }",
    "  table { display: table; width: 100%; table-layout: auto; overflow-x: visible; }",
    "  th, td { overflow-wrap: break-word; }",
    "  table.sf-fit { zoom: var(--sf-fit); }",
    "  td.num, th.num { overflow-wrap: normal; white-space: nowrap; }",
    "  p, li { orphans: 3; widows: 3; }",
    "}",
    sep = "\n")
}

# A link at the top of the page to print it or save it as a PDF, shown on
# screen only. The browser build has no Quarto, so this HTML is the copy
# people print.
sframe_print_link <- "<p class=\"sf-print-link\"><a href=\"#\" onclick=\"window.print(); return false;\">Print or save as PDF</a></p>"

# Marks a table cell holding a string of 16 or more characters with no
# space, such as a hash, a link or a long item ID, so that only that cell
# may break inside a word, and shrinks in print a table still wider than
# the A4 text width. A number, a short ID and a header keep their words.
sframe_print_fit_script <- paste0(
  "<script>(function(){function mark(){document.querySelectorAll('td,th').forEach(function(c){",
  "if(/\\S{16,}/.test(c.textContent))c.classList.add('sf-long');});",
  "document.querySelectorAll('table').forEach(function(t){var w0=t.style.width;t.style.width='min-content';",
  "var w=t.getBoundingClientRect().width;t.style.width=w0;if(w>630){t.classList.add('sf-fit');",
  "t.style.setProperty('--sf-fit',(630/w).toFixed(3));}});}",
  "if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',mark);else mark();})();</script>")

# Text put in before the first match of a fixed string, taken literally.
sframe_insert_before <- function(x, at, text) {
  i <- regexpr(at, x, fixed = TRUE)
  if (i < 0) return(x)
  paste0(substr(x, 1, i - 1), text, substring(x, i))
}

sframe_plan_html <- function(blocks) {
  e <- htmltools_escape
  # Lists are escaped 1 entry at a time: htmltools_escape() joins a vector
  # into 1 string, which put every question in a single list item.
  each <- function(x) unname(htmltools_escape_each(as.character(x)))
  md_html <- function(x) {
    x <- gsub("`([^`]+)`", "<code>\\1</code>", each(x))
    gsub("\\*([^*]+)\\*", "<em>\\1</em>", x)
  }
  txt <- function(b) if (isTRUE(b$md)) md_html(b$text) else e(b$text)
  paste(unlist(lapply(blocks, function(b) switch(b$type,
    title = character(0),
    group = if (isTRUE(b$open)) "<div class=\"sf-keep\">" else "</div>",
    h2 = sprintf("<h2%s>%s</h2>", if (isTRUE(b$new_page)) " class=\"sf-new-page\"" else "", e(b$text)),
    h3 = sprintf("<h3>%s</h3>", e(b$text)),
    p = sprintf("<p%s>%s</p>", if (is.null(b$class)) "" else sprintf(" class=\"%s\"", b$class), txt(b)),
    kv = sprintf("<p><strong>%s:</strong> %s</p>", e(b$label), txt(b)),
    list = sprintf("<ul>%s</ul>", paste(sprintf("<li>%s</li>",
                   if (isTRUE(b$md)) md_html(b$items) else each(b$items)), collapse = "")),
    refs = sprintf("<div class=\"references\">%s</div>",
                   paste(sprintf("<div class=\"csl-entry\">%s</div>", b$html), collapse = "\n")),
    olist = sprintf("<ol start=\"%d\">%s</ol>", b$start, paste(sprintf("<li>%s</li>", each(b$items)), collapse = "")),
    questions = sprintf("<ol class=\"sf-questions\" start=\"%d\">%s</ol>", b$start,
      paste(vapply(b$entries, function(q) sprintf("<li>%s <code>%s</code> (%s)%s%s</li>",
        e(q$text), e(q$id), e(q$type), if (nzchar(q$notes)) paste0(". ", e(q$notes)) else "",
        if (length(q$options)) sprintf("<ul class=\"sf-options\">%s</ul>",
          paste(sprintf("<li>%s</li>", each(q$options)), collapse = "")) else ""),
        character(1)), collapse = "")),
    optionset = sprintf("<p>%s</p><ul class=\"sf-options\">%s</ul>", e(b$text),
                        paste(sprintf("<li>%s</li>", each(b$items)), collapse = "")),
    table = .render_report_table(b$df, b$caption),
    fill = sprintf("<p><strong>%s:</strong> %s</p>%s", e(b$label), e(b$text),
                   if (is.null(b$value)) "<p class=\"sf-fill\">&nbsp;</p>"
                   else sprintf("<p>Stated in the questionnaire file: %s</p>", e(b$value)))))),
    collapse = "\n")
}
