# R/report_trust_lines.R
#
# The sentences a report prints beside the sample sentence about what the
# responses can and cannot show: that no one checked who answered, and when
# the answers arrived. Both engines print the same sentences, in the study
# section or at the start of Results.

# Arrival times as UTC date-times. Text in ISO 8601 form is read with its
# offset, so 10:02+04:00 is 06:02 UTC, and text with no offset is read as
# UTC. A missing or unreadable value is NA.
sframe_arrival_times <- function(x) {
  n <- length(x)
  out <- as.POSIXct(rep(NA_real_, n), origin = "1970-01-01", tz = "UTC")
  if (!n) return(out)
  if (inherits(x, "POSIXt")) {
    out <- as.POSIXct(x)
    attr(out, "tzone") <- "UTC"
    return(out)
  }
  if (!is.character(x) && !is.factor(x)) return(out)
  v <- trimws(as.character(x))
  re <- paste0("^([0-9]{4}-[0-9]{2}-[0-9]{2})[T ]([0-9]{2}:[0-9]{2})(:[0-9]{2}(\\.[0-9]+)?)?",
               "[ ]*(Z|[+-][0-9]{2}(:?[0-9]{2})?)?$")
  ok <- !is.na(v) & grepl(re, v, perl = TRUE)
  if (!any(ok)) return(out)
  m <- regmatches(v[ok], regexec(re, v[ok], perl = TRUE))
  part <- function(k) vapply(m, function(p) p[k], character(1))
  secs <- part(4)
  base <- as.POSIXct(paste0(part(2), " ", part(3), ifelse(nzchar(secs), secs, ":00")),
                     tz = "UTC", format = "%Y-%m-%d %H:%M:%OS")
  zone <- part(6)
  offset <- vapply(zone, function(z) {
    if (!nzchar(z) || z == "Z") return(0)
    sign <- if (substr(z, 1, 1) == "-") -1 else 1
    digits <- gsub("[^0-9]", "", z)
    hh <- as.numeric(substr(digits, 1, 2))
    mm <- if (nchar(digits) >= 4) as.numeric(substr(digits, 3, 4)) else 0
    if (hh > 23 || mm > 59) return(NA_real_)
    sign * (hh * 3600 + mm * 60)
  }, numeric(1), USE.NAMES = FALSE)
  out[ok] <- base - offset
  out
}

# "Respondents' identity was not verified." with how many responses carry
# an arrival time and the first and last date, printed when the responses
# came through a surveyframe collector, which adds sframe_received_at.
# Counted over every response received, before the plan's exclusions.
sframe_report_identity_sentence <- function(data) {
  d <- sframe_unscreened(data)
  if (!is.data.frame(d) || !nrow(d) || !"sframe_received_at" %in% names(d)) return(NULL)
  n <- nrow(d)
  t <- sframe_arrival_times(d$sframe_received_at)
  k <- sum(!is.na(t))
  head <- "Respondents' identity was not verified."
  if (k == 0L) {
    return(paste(head, if (n == 1L) "The 1 response carries no readable arrival time."
                       else sprintf("None of the %d responses carries a readable arrival time.", n)))
  }
  who <- if (k == n) {
    if (n == 1L) "The 1 response carries the time it arrived" else
      sprintf("All %d responses carry the time they arrived", n)
  } else {
    sprintf("%d of %d responses carry the time they arrived", k, n)
  }
  first <- sframe_plan_date_when(min(t, na.rm = TRUE), time = FALSE)
  last <- sframe_plan_date_when(max(t, na.rm = TRUE), time = FALSE)
  span <- if (identical(first, last)) paste0("on ", first) else paste0("from ", first, " to ", last)
  paste0(head, " ", who, ", ", span, " (UTC).")
}

# The standard report leaves out the data quality section, so it says in 1
# or 2 sentences what the checks flagged. The numbers come from the quality
# result the Quality screen shows, over every response received. Each
# respondent counts once in the total, and the counts for each check can
# pass it when 1 respondent met 2 checks.
sframe_report_quality_summary <- function(qr, exclusions_off = FALSE) {
  if (!inherits(qr, "sframe_quality_report")) return(NULL)
  n <- as.integer(qr$summary$n_respondents %||% 0L)
  if (n < 1L) return(NULL)
  total <- as.integer(qr$summary$n_flagged %||% 0L)
  no_cut <- if (is.null(qr$timing$threshold_seconds)) "No cut-off for fast answers was set."
  if (total == 0L) {
    first <- if (n == 1L) "The quality checks did not flag the 1 response." else
      sprintf("The quality checks flagged none of the %d responses.", n)
    return(paste(c(first, no_cut), collapse = " "))
  }
  phrase <- c("Attention check" = "failed an attention check",
              "Too fast" = "answered too fast",
              "Straight-lining" = "gave the same answer throughout",
              "Missing answers" = "left too many questions unanswered",
              "Duplicate" = "repeated an earlier response",
              "Screening answer" = "gave an answer the plan excludes",
              "Removed response" = "removed by an amendment",
              "Outside the accepted range" = "gave an answer outside the accepted range")
  flags <- qr$flags
  why <- character(0)
  if (is.data.frame(flags) && nrow(flags)) {
    for (chk in intersect(names(phrase), unique(flags$check))) {
      why <- c(why, paste(length(unique(flags$row[flags$check == chk])), phrase[[chk]]))
    }
    met <- tapply(flags$check, flags$row, function(v) length(unique(v)))
    if (any(met > 1)) why <- c(why, paste(sum(met > 1), "met more than 1 of these"))
  }
  ex <- as.integer(qr$summary$n_excluded %||% 0L)
  excluded <- if (isTRUE(exclusions_off)) {
    "The plan's exclusions were switched off."
  } else if (ex == 0L) {
    if (total == 1L) "The plan excluded none." else "The plan excluded none of them."
  } else if (ex >= total) {
    if (total == 1L) "The plan excluded it." else "The plan excluded all of them."
  } else {
    sprintf("The plan excluded %d of them.", ex)
  }
  first <- sprintf("The quality checks flagged %d of %d %s%s.", total, n,
                   sframe_plural(n, "response"),
                   if (length(why)) paste0(": ", sframe_and_list(why)) else "")
  paste(c(first, excluded, no_cut), collapse = " ")
}

# The sentences that follow the sample sentence, as plain text, in the order
# they print. NULL entries are left out.
sframe_report_sample_extras <- function(data, instrument, include_quality = FALSE) {
  if (is.null(data) || !is.data.frame(data)) return(list())
  qr <- tryCatch(sframe_report_quality(data, instrument), error = function(e) NULL)
  Filter(Negate(is.null), list(
    quality_summary = if (!isTRUE(include_quality)) sframe_report_quality_summary(
      qr, exclusions_off = isTRUE(attr(data, "sframe_no_exclusions"))),
    identity = sframe_report_identity_sentence(data),
    place = sframe_report_place_sentence(qr),
    burst = sframe_report_burst_sentence(qr)
  ))
}

# The sample paragraph: the sample sentence and the sentences that follow it.
sframe_report_sample_paragraph <- function(sample, extras) {
  if (is.null(sample)) return(NULL)
  paste(c(sample, unlist(extras, use.names = FALSE)), collapse = " ")
}

# The Quarto engine's sample paragraph, from the content render_report()
# computed. Content saved before the extras existed has none.
sframe_report_sample_md <- function(content, include_quality = NULL) {
  if (!length(content$sample_md)) return(NULL)
  extras <- content$sample_extras_md %||% list()
  if (isTRUE(include_quality)) extras$quality_summary <- NULL
  paste(c(content$sample_md, unlist(extras, use.names = FALSE)), collapse = " ")
}

# 1 clause for each burst: "42 responses arrived between 10:02 and 10:12
# UTC on 3 March 2027".
# With markers for the places the link was shared, it ends with the places the
# burst came from. `names` holds the researcher's names for them.
sframe_burst_clauses <- function(bursts, names = NULL) {
  tb <- bursts$table
  if (!is.data.frame(tb) || !nrow(tb)) return(character(0))
  vapply(seq_len(nrow(tb)), function(k) {
    a <- tb$first[k]; b <- tb$last[k]
    day_a <- sframe_plan_date_when(a, time = FALSE)
    day_b <- sframe_plan_date_when(b, time = FALSE)
    hm <- function(t) format(t, "%H:%M", tz = "UTC")
    when <- if (identical(day_a, day_b)) {
      sprintf("between %s and %s UTC on %s", hm(a), hm(b), day_a)
    } else {
      sprintf("between %s UTC on %s and %s UTC on %s", hm(a), day_a, hm(b), day_b)
    }
    split <- sframe_place_split(if (length(bursts$places) >= k) bursts$places[[k]], names)
    paste0(sframe_count_noun(tb$n[k], "response"), " arrived ", when, if (nzchar(split)) paste0(", ", split))
  }, character(1))
}

# The report's burst sentences, printed when the check found a burst.
sframe_report_burst_sentence <- function(qr) {
  b <- if (inherits(qr, "sframe_quality_report")) qr$bursts
  if (!isTRUE(b$checked)) return(NULL)
  cl <- sframe_burst_clauses(b)
  if (!length(cl)) return(NULL)
  shown <- utils::head(cl, 3)
  more <- length(cl) - length(shown)
  first <- paste0(paste(shown, collapse = " and "),
                  if (more > 0) sprintf(", with %d more %s", more, sframe_plural(more, "burst")), ".")
  one <- length(cl) == 1L
  paste(first,
        if (one) "A class, a reminder or a popular post can explain this."
        else "A class, a reminder or a popular post can explain these.",
        if (one) "Check it against how the link was shared."
        else "Check them against how the link was shared.")
}

# The burst lines the print method and SurveyStudio's Quality screen show.
sframe_burst_lines <- function(bursts, names = NULL) {
  if (is.null(bursts)) return(character(0))
  if (is.null(bursts$count)) return("Bursts: the check is turned off.")
  head <- sprintf("Bursts of %d or more responses within %s minutes, by arrival time:",
                  bursts$count, format(bursts$minutes))
  if (!isTRUE(bursts$checked)) {
    return(paste(head, "not checked, since no response carries an arrival time."))
  }
  cl <- sframe_burst_clauses(bursts, names)
  c(paste(head, if (length(cl)) sframe_count_noun(length(cl), "burst") else "none."),
    cl,
    if (bursts$n_no_time > 0)
      sprintf("%s with no readable arrival time left out.",
              sframe_count_noun(bursts$n_no_time, "response")),
    if (length(cl)) "A burst never excludes anyone. Check it against how the link was shared.")
}
