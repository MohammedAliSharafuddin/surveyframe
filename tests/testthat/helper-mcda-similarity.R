# tests/testthat/helper-mcda-similarity.R
# What test-mcda-report-similarity.R compares: the prose 1 MCDA method's
# report prints for 1 dataset, with its numbers and names masked, and the
# longest run of words 2 such reports share.

# The 10 MCDA methods and the hotel supplier fixture's block each takes.
# The ranking methods rank the staff ratings with the point weights (RQ3),
# AHP weighs the pairwise judgements (RQ1) and DEMATEL reads the influence
# item (RQ4). ANP takes the pairwise item as its criteria cluster.
SIMILARITY_METHODS <- c("ahp", "anp", "dematel", "topsis", "vikor", "moora",
                        "smart", "waspas", "promethee", "electre")

similarity_hotel <- function() {
  p <- system.file("extdata", "hotel_supplier_mcdm.sframe", package = "surveyframe")
  r <- system.file("extdata", "hotel_supplier_mcdm_responses.csv", package = "surveyframe")
  if (!nzchar(p) || !nzchar(r)) return(NULL)
  list(instrument = read_sframe(p),
       responses = utils::read.csv(r, stringsAsFactors = FALSE, check.names = FALSE))
}

# The 1 plan block of a dataset that runs `method`, as a 1-block plan.
similarity_block <- function(name, method) {
  if (identical(name, "mcdm_choice")) {
    d <- sframe_demo("mcdm_choice")
    plan <- d$instrument$analysis_plan
    keep <- vapply(plan, function(b) identical(b$method %||% b$test, method), logical(1))
    d$instrument$analysis_plan <- plan[which(keep)[1]]
    return(d)
  }
  d <- similarity_hotel()
  plan <- d$instrument$analysis_plan
  ids <- vapply(plan, function(b) b$id, "")
  from <- switch(method, ahp = "RQ1", dematel = "RQ4", anp = "RQ1", "RQ3")
  block <- plan[[match(from, ids)]]
  block$method <- method
  block$test <- method
  block$id <- "RQ1"
  if (identical(method, "anp")) {
    block$roles <- list(pairwise = "crit_pairs")
  }
  d$instrument$analysis_plan <- list(block)
  d
}

# Every name the report can print for a dataset: the instrument's title,
# its items' wording and row and choice labels, the plan's questions, and
# the result's alternatives and criteria.
similarity_names <- function(d, result) {
  inst <- d$instrument
  item_names <- unlist(lapply(inst$items, function(it) {
    c(it$id, it$label, unlist(it$matrix_items %||% list()), names(it$matrix_items),
      unlist(lapply(it$choices %||% list(), function(ch) ch$label %||% ch)),
      unlist(it$criteria %||% list()), unlist(it$alternatives %||% list()))
  }))
  plan_names <- unlist(lapply(inst$analysis_plan, function(b) c(b$id, b$research_question)))
  out <- c(inst$meta$title, item_names, plan_names,
           result$alternatives, result$criteria, result$criterion_labels)
  out <- unique(as.character(out[!is.na(out)]))
  out <- out[nchar(out) >= 2]
  out[order(nchar(out), decreasing = TRUE)]
}

# The method's own prose in a built-in HTML report: its results section and
# its steps appendix, with tables, code, figures and markup taken out.
similarity_report_text <- function(d) {
  f <- tempfile(fileext = ".html")
  on.exit(unlink(f), add = TRUE)
  suppressMessages(suppressWarnings(render_report(
    d$instrument, d$responses, output_file = f, format = "html",
    include_quality = FALSE, include_reliability = FALSE, include_codebook = FALSE,
    include_missing = FALSE, include_descriptives = FALSE, include_models = FALSE,
    include_study = FALSE, include_distributions = FALSE, include_references = FALSE,
    include_provenance = FALSE, include_reproducibility = FALSE,
    show_code = FALSE, open = FALSE)))
  html <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  similarity_html_prose(html)
}

# The prose of an HTML page. A script or a table can run over many lines,
# so each block is dropped with (?is), whose dot also matches a line break.
similarity_html_prose <- function(html) {
  # The results and the steps appendix, from the first research question's
  # heading to the end of the body.
  start <- regexpr("<h[23][^>]*>[^<]*RQ ?1", html)
  if (start > 0) html <- substr(html, start, nchar(html))
  # An equation is the method's own, shared by every report of it. Quarto
  # writes it as MathML with its TeX inside, so it goes with the tables.
  drop <- c("(?is)<(table|pre|code|script|style|svg|figure|img|math)\\b[^>]*>.*?</\\1>",
            "(?i)<img[^>]*>", "(?s)<!--.*?-->")
  for (re in drop) html <- gsub(re, " ", html, perl = TRUE)
  # A heading, a paragraph or a list item ends a run of prose, so 2 blocks
  # never join into 1 run.
  html <- gsub("</?(h[1-6]|p|li|ul|ol|div|section|details|summary|caption|dt|dd|br)\\b[^>]*>",
               " \u00a7 ", html, perl = TRUE, ignore.case = TRUE)
  # The note label and the method page's address are not prose.
  html <- gsub("<em>Note\\.</em>", " \u00a7 ", html, perl = TRUE)
  html <- gsub("https?://[^\"<\\s]+", " \u00a7 ", html, perl = TRUE)
  text <- gsub("<[^>]+>", " ", html)
  text <- gsub("&nbsp;|&#160;", " ", text)
  text <- gsub("&[a-z]+;|&#[0-9]+;", " ", text)
  gsub("\\s+", " ", text)
}

# The prose as words, with each name and each number replaced by a mark that
# matches nothing, so a shared run stops at it.
similarity_tokens <- function(text, names) {
  for (nm in names) text <- gsub(nm, " \u00a7 ", text, fixed = TRUE)
  words <- regmatches(text, gregexpr("[\\p{L}][\\p{L}'\\x{2019}-]*|\\S*[0-9]\\S*|\u00a7", text, perl = TRUE))[[1]]
  words <- tolower(words)
  words[grepl("[0-9]", words) | words == "\u00a7"] <- NA_character_
  words
}

# The longest run of consecutive words 2 word lists share, ignoring masked
# words, as list(length, words).
similarity_longest_run <- function(a, b) {
  if (!length(a) || !length(b)) return(list(length = 0L, words = ""))
  prev <- integer(length(b) + 1L)
  best <- 0L
  end_a <- 0L
  for (i in seq_along(a)) {
    cur <- integer(length(b) + 1L)
    if (!is.na(a[i])) {
      hit <- which(!is.na(b) & b == a[i])
      cur[hit + 1L] <- prev[hit] + 1L
      m <- max(cur)
      if (m > best) { best <- m; end_a <- i }
    }
    prev <- cur
  }
  list(length = best,
       words = if (best > 0) paste(a[(end_a - best + 1L):end_a], collapse = " ") else "")
}

# The longest prose run the 2 datasets' reports of `method` share.
similarity_for_method <- function(method) {
  sides <- lapply(c("mcdm_choice", "hotel"), function(name) {
    d <- similarity_block(name, method)
    res <- run_analysis_plan(d$responses, d$instrument, plots = FALSE)
    list(d = d, result = res[[1]], text = similarity_report_text(d))
  })
  names_all <- unique(c(similarity_names(sides[[1]]$d, sides[[1]]$result),
                        similarity_names(sides[[2]]$d, sides[[2]]$result)))
  names_all <- names_all[order(nchar(names_all), decreasing = TRUE)]
  similarity_longest_run(similarity_tokens(sides[[1]]$text, names_all),
                         similarity_tokens(sides[[2]]$text, names_all))
}
