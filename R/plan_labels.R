# R/plan_labels.R
#
# The label each analysis block carries in the plan, the registration
# answers and the report. When the study links blocks to objectives, a
# measurement block that serves none (reliability, item diagnostics, data
# quality, or a question written as "Measurement check: ...") is labelled
# "Check 1", "Check 2", and the other blocks are counted as research
# questions. A research question left unlinked stays an RQ, so the report
# can name it as serving no objective. A plan with no linked block keeps
# "RQ 1", "RQ 2" by place, as before.

sframe_plan_is_check <- function(b) {
  fam <- as.character(b$family %||% "")[1]
  q <- as.character(b$research_question %||% "")[1]
  isTRUE(fam %in% c("measurement", "reliability", "data_quality")) ||
    startsWith(sframe_analysis_method(b), "reliability_") ||
    isTRUE(grepl("^\\s*Measurement check\\s*:", q, ignore.case = TRUE))
}

sframe_plan_labels <- function(plan) {
  n <- length(plan)
  if (!n) return(character(0))
  obj <- vapply(plan, function(b) {
    o <- as.character(b$objective %||% "")[1]
    if (is.na(o)) "" else o
  }, character(1))
  linked <- nzchar(obj) & obj != "__none"
  if (!any(linked)) return(paste0("RQ ", seq_len(n)))
  check <- !linked & vapply(plan, sframe_plan_is_check, logical(1))
  out <- character(n)
  out[!check] <- paste0("RQ ", seq_len(sum(!check)))
  out[check] <- paste0("Check ", seq_len(sum(check)))
  out
}

# The question text without a number the user typed in front of it, so a
# block whose question reads "RQ1: To what extent ..." prints once as
# "RQ 1: To what extent ...", and a check's "Measurement check: internal
# consistency" prints as "Check 1: internal consistency".
sframe_plan_question <- function(q, label = "") {
  q <- as.character(q %||% "")[1]
  if (is.na(q)) return("")
  q <- sub("^\\s*(RQ|Research question)\\s*[0-9]+[a-z]?\\s*[:.)-]\\s*", "", q, ignore.case = TRUE)
  if (!startsWith(label, "Check")) return(q)
  sub("^\\s*Measurement check\\s*:\\s*", "", q, ignore.case = TRUE)
}

# "RQ 1: question", or the label alone when the block has no question.
sframe_plan_heading <- function(label, q) {
  q <- sframe_plan_question(q, label)
  if (nzchar(q)) paste0(label, ": ", q) else label
}

# "both items" for a pair, "the one item" for one, "all 5 items" for more,
# so a scale's missing-answer rule reads as a sentence.
sframe_all_items_words <- function(n) {
  n <- as.integer(n)
  if (n == 1L) "the one item" else if (n == 2L) "both items" else paste("all", n, "items")
}

# The first letter in upper case, the rest left as written.
sframe_capitalise <- function(x) {
  paste0(toupper(substr(x, 1, 1)), substr(x, 2, nchar(x)))
}

# How many blocks of the plan are research questions and how many are checks,
# counted from the same labels the plan prints, so a summary and the plan
# never disagree.
sframe_plan_counts <- function(plan) {
  lab <- sframe_plan_labels(plan %||% list())
  c(research_questions = sum(startsWith(lab, "RQ")),
    checks = sum(startsWith(lab, "Check")))
}
