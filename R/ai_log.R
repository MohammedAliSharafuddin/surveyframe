# R/ai_log.R

# The AI-disclosure ledger: 1 entry for each use of a generative AI tool in a
# study, with what it was used for, which model, when, and whether its output
# was accepted and edited. sframe_bundle() hashes the ledger into the chain,
# so a ledger removed or changed after the bundle was made fails
# verify_bundle(). sframe_author_declaration() words the ledger as the
# statement a journal asks of authors.

.sframe_ai_uses <- c("questionnaire", "translation", "coding", "analysis", "writing",
                     "editing", "literature", "other")

#' Record 1 use of a generative AI tool
#'
#' @param use What the tool was used for: `"questionnaire"`, `"translation"`,
#'   `"coding"` (of open answers), `"analysis"`, `"writing"`, `"editing"`,
#'   `"literature"` or `"other"`.
#' @param model The tool or model, as its provider names it.
#' @param action What was asked of it, in a sentence.
#' @param accepted Whether its output was kept.
#' @param edited Whether its output was changed by a person before it was
#'   kept.
#' @param time When it was used. Defaults to now. Written in UTC.
#' @return An `sframe_ai_entry` object for [sframe_ai_log()].
#' @export
#' @family Provenance functions
#' @examples
#' sframe_ai_entry("translation", "Example model 1", "Drafted the Spanish wording of 12 items.",
#'                 accepted = TRUE, edited = TRUE,
#'                 time = as.POSIXct("2027-01-10 09:00", tz = "UTC"))
sframe_ai_entry <- function(use, model, action, accepted, edited, time = Sys.time()) {
  use <- rlang::arg_match(use, .sframe_ai_uses)
  for (nm in c("model", "action")) {
    v <- get(nm)
    if (!is.character(v) || length(v) != 1 || is.na(v) || !nzchar(trimws(v))) {
      sframe_abort_validation(paste0("`", nm, "` must be 1 non-empty text."))
    }
  }
  for (nm in c("accepted", "edited")) {
    v <- get(nm)
    if (!is.logical(v) || length(v) != 1 || is.na(v)) sframe_abort_validation(paste0("`", nm, "` must be TRUE or FALSE."))
  }
  if (!inherits(time, "POSIXt")) time <- tryCatch(as.POSIXct(time, tz = "UTC"), error = function(e) NA)
  if (length(time) != 1 || is.na(time)) sframe_abort_validation("`time` must be 1 date and time.")
  structure(list(use = use, model = trimws(model), action = trimws(action), accepted = accepted,
                 edited = edited, time = format(time, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")),
            class = "sframe_ai_entry")
}

#' The AI-disclosure ledger of a study
#'
#' Gathers [sframe_ai_entry()] records into 1 ledger, in time order. Pass it
#' to [sframe_bundle()] so it is hashed with the study, and to
#' [sframe_author_declaration()] for the statement a journal asks for. An
#' empty ledger records that no generative AI tool was used.
#'
#' @param ... [sframe_ai_entry()] records, or a list of them.
#' @return An `sframe_ai_log` object: `$entries`, a data frame with 1 row
#'   per use.
#' @export
#' @family Provenance functions
#' @examples
#' t1 <- as.POSIXct("2027-01-10 09:00", tz = "UTC")
#' t2 <- as.POSIXct("2027-01-11 14:30", tz = "UTC")
#' log <- sframe_ai_log(
#'   sframe_ai_entry("translation", "Example model 1", "Drafted the Spanish wording.",
#'                   accepted = TRUE, edited = TRUE, time = t1),
#'   sframe_ai_entry("editing", "Example model 1", "Suggested shorter item wording.",
#'                   accepted = FALSE, edited = FALSE, time = t2))
#' log
#' sframe_author_declaration(log)
sframe_ai_log <- function(...) {
  entries <- list(...)
  if (length(entries) == 1 && is.list(entries[[1]]) && !inherits(entries[[1]], "sframe_ai_entry")) entries <- entries[[1]]
  bad <- !vapply(entries, inherits, logical(1), "sframe_ai_entry")
  if (any(bad)) sframe_abort_validation("Every entry of an AI log must come from sframe_ai_entry().")
  df <- if (length(entries)) {
    do.call(rbind, lapply(entries, function(e) as.data.frame(unclass(e), stringsAsFactors = FALSE)))
  } else {
    data.frame(use = character(0), model = character(0), action = character(0), accepted = logical(0),
               edited = logical(0), time = character(0), stringsAsFactors = FALSE)
  }
  df <- df[order(df$time), , drop = FALSE]
  rownames(df) <- NULL
  structure(list(entries = df), class = "sframe_ai_log")
}

# The ledger as canonical JSON, so its sha256 is the same on any machine.
sframe_ai_log_json <- function(log) {
  e <- log$entries
  rows <- lapply(seq_len(nrow(e)), function(i) sframe_canonical_payload(as.list(e[i, , drop = FALSE])))
  json <- jsonlite::toJSON(list(ledger = "surveyframe AI-disclosure ledger", ledger_version = 1L,
                                declaration = sframe_author_declaration(log), entries = rows),
                           auto_unbox = TRUE, pretty = FALSE, null = "null")
  sub("\"entries\":\\{\\}", "\"entries\":[]", as.character(json))
}

#' @export
print.sframe_ai_log <- function(x, ...) {
  e <- x$entries
  cat("AI-disclosure ledger: ", sframe_count_noun(nrow(e), "use"), "\n", sep = "")
  for (i in seq_len(nrow(e))) {
    cat(sprintf("  %s  %-13s %s: %s (%s%s)\n", substr(e$time[i], 1, 10), e$use[i], e$model[i], e$action[i],
                if (e$accepted[i]) "kept" else "not kept", if (e$edited[i]) ", edited" else ""))
  }
  invisible(x)
}

#' @export
as.data.frame.sframe_ai_log <- function(x, ...) x$entries

#' The authors' statement on the use of generative AI
#'
#' Words an [sframe_ai_log()] ledger as the statement journals ask authors
#' to make: which tools were used, for what, and that the authors reviewed
#' the output and take responsibility for the work. An empty ledger gives a
#' statement that no generative AI tool was used. The statement describes
#' the ledger only, so record every use in it.
#'
#' @param log An [sframe_ai_log()] ledger.
#' @return 1 paragraph as a character string.
#' @export
#' @family Provenance functions
#' @examples
#' sframe_author_declaration(sframe_ai_log())
sframe_author_declaration <- function(log) {
  if (!inherits(log, "sframe_ai_log")) sframe_abort_validation("`log` must come from sframe_ai_log().")
  e <- log$entries
  if (!nrow(e)) {
    return("The authors did not use any generative AI tool in this study or in preparing this work.")
  }
  words <- c(questionnaire = "drafting questionnaire items", translation = "translating questionnaire wording",
             coding = "coding open answers", analysis = "the analysis", writing = "drafting text",
             editing = "editing text", literature = "searching the literature", other = "other tasks")
  parts <- vapply(unique(e$model), function(m) {
    uses <- unique(e$use[e$model == m])
    paste0(m, " for ", sframe_and_list(unname(words[uses])))
  }, character(1))
  kept <- sum(e$accepted)
  paste0(
    "The authors used ", sframe_and_list(unname(parts)), ". ",
    "The AI-disclosure ledger records ", sframe_count_noun(nrow(e), "use"), ", of which the authors kept ",
    kept, if (kept) paste0(", ", sum(e$accepted & e$edited), " of them after editing") else "", ". ",
    "The authors reviewed every output they kept and take full responsibility for the content of this work.")
}
