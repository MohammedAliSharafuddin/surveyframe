# R/review_pilot.R

# Records of the expert review and the pilot of a questionnaire. Each binds
# to the content hash of the version it is about, so a record cannot be
# passed off as being about a later version. They are kept as files of
# their own beside the .sframe file, and travel in a bundle among its
# extras, because writing them inside the .sframe file needs a new field
# (meta$reviews, meta$pilots) that the file format does not have yet.

.sframe_review_recommendations <- c("accept", "accept with changes", "revise and review again", "reject")

sframe_record_check_date <- function(date) {
  d <- if (inherits(date, "Date")) date else tryCatch(as.Date(date, format = "%Y-%m-%d"), error = function(e) NA)
  if (length(d) != 1 || is.na(d)) sframe_abort_validation("`date` must be 1 date, written as YYYY-MM-DD.")
  format(d, "%Y-%m-%d")
}

sframe_record_check_ids <- function(ids, known, what) {
  bad <- setdiff(ids, known)
  if (length(bad)) {
    sframe_abort_validation(paste0("These ", what, " are not in the questionnaire: ",
                                   paste0("'", bad, "'", collapse = ", "), "."))
  }
}

# Flags as a named list of reasons: each 1 non-empty text.
sframe_record_check_flags <- function(flags, what) {
  if (!length(flags)) return(list())
  if (!is.list(flags) && !is.character(flags) || is.null(names(flags))) {
    sframe_abort_validation(paste0("`", what, "` must be a list named by id, with 1 reason for each."))
  }
  ok <- vapply(flags, function(f) is.character(f) && length(f) == 1 && !is.na(f) && nzchar(trimws(f)), logical(1))
  if (!all(ok)) {
    sframe_abort_validation(paste0("Each entry of `", what, "` must be 1 reason in words. ",
                                   paste0("'", names(flags)[!ok], "'", collapse = ", "), " has none."))
  }
  lapply(as.list(flags), function(f) trimws(f))
}

sframe_record_binding <- function(instrument) {
  list(instrument_hash = sframe_hex(sframe_hash_value(instrument)),
       instrument_version = as.character(instrument$meta$version %||% ""),
       instrument_title = as.character(instrument$meta$title %||% ""))
}

#' Record an expert review of a questionnaire
#'
#' Records 1 reviewer's verdict on 1 version of a questionnaire, with the
#' items and scales they flagged. The record carries the questionnaire's
#' content hash, so [sframe_check_record()] can tell whether it is about the
#' version in hand. Write it with [sframe_write_record()] and pass the file
#' to [sframe_bundle()] among its `extras`.
#'
#' @param instrument The questionnaire, an `sframe` object.
#' @param reviewer Who reviewed it, as they want to be named.
#' @param recommendation `"accept"`, `"accept with changes"`,
#'   `"revise and review again"` or `"reject"`.
#' @param date The date of the review, as a `Date` or `"YYYY-MM-DD"`.
#' @param item_flags A named list: for each item id flagged, the reason.
#' @param scale_flags A named list: for each scale id flagged, the reason.
#' @param comments The reviewer's general comments.
#' @return An `sframe_review` record.
#' @export
#' @family Provenance functions
#' @examples
#' d <- sframe_demo("two_group")
#' rv <- sframe_review(d$instrument, "Reviewer A", "accept with changes", "2027-01-12",
#'                     comments = "Shorten the consent text.")
#' rv
#' sframe_check_record(rv, d$instrument)
sframe_review <- function(instrument, reviewer, recommendation, date, item_flags = list(),
                          scale_flags = list(), comments = "") {
  sframe_check_instrument(instrument)
  if (!is.character(reviewer) || length(reviewer) != 1 || !nzchar(trimws(reviewer))) {
    sframe_abort_validation("`reviewer` must be 1 name.")
  }
  recommendation <- rlang::arg_match(recommendation, .sframe_review_recommendations)
  sframe_record_check_ids(names(item_flags), vapply(instrument$items, `[[`, "", "id"), "item ids")
  sframe_record_check_ids(names(scale_flags), vapply(instrument$scales %||% list(), `[[`, "", "id"), "scale ids")
  structure(c(list(record = "surveyframe review record", record_version = 1L),
              sframe_record_binding(instrument),
              list(reviewer = trimws(reviewer), recommendation = recommendation,
                   date = sframe_record_check_date(date),
                   item_flags = sframe_record_check_flags(item_flags, "item_flags"),
                   scale_flags = sframe_record_check_flags(scale_flags, "scale_flags"),
                   comments = paste(as.character(comments), collapse = "\n"))),
            class = "sframe_review")
}

#' Record the pilot of a questionnaire
#'
#' Records what a pilot of 1 version of a questionnaire found: how many took
#' part, how many finished, the items that caused trouble and the
#' reliability of each scale. Give the pilot's responses to record the hash
#' of the data beside the counts. Like [sframe_review()], the record carries
#' the questionnaire's content hash.
#'
#' @param instrument The questionnaire, an `sframe` object.
#' @param n_pilot How many people took part.
#' @param completion_rate The share of them who finished, from 0 to 1.
#' @param date The date the pilot closed, as a `Date` or `"YYYY-MM-DD"`.
#' @param flagged_items A named list: for each item id that caused trouble,
#'   what happened.
#' @param reliability A named numeric vector: for each scale id, its
#'   reliability in the pilot.
#' @param responses The pilot's responses, if any. Only the hash of the
#'   data is kept.
#' @param notes Notes on the pilot.
#' @return An `sframe_pilot` record.
#' @export
#' @family Provenance functions
#' @examples
#' d <- sframe_demo("two_group")
#' sframe_pilot(d$instrument, n_pilot = 12, completion_rate = 11 / 12, date = "2027-01-20",
#'              notes = "2 people asked what the second question meant.")
sframe_pilot <- function(instrument, n_pilot, completion_rate, date, flagged_items = list(),
                         reliability = numeric(0), responses = NULL, notes = "") {
  sframe_check_instrument(instrument)
  if (!is.numeric(n_pilot) || length(n_pilot) != 1 || is.na(n_pilot) || n_pilot < 1 || n_pilot %% 1) {
    sframe_abort_validation("`n_pilot` must be 1 whole number of 1 or more.")
  }
  if (!is.numeric(completion_rate) || length(completion_rate) != 1 || is.na(completion_rate) ||
      completion_rate < 0 || completion_rate > 1) {
    sframe_abort_validation("`completion_rate` must be 1 share from 0 to 1.")
  }
  sframe_record_check_ids(names(flagged_items), vapply(instrument$items, `[[`, "", "id"), "item ids")
  if (length(reliability) && (!is.numeric(reliability) || is.null(names(reliability)) ||
                              anyNA(reliability))) {
    sframe_abort_validation("`reliability` must be a numeric vector named by scale id, with no missing value.")
  }
  sframe_record_check_ids(names(reliability), vapply(instrument$scales %||% list(), `[[`, "", "id"), "scale ids")
  data_hash <- if (is.data.frame(responses)) sframe_responses_sha256(responses) else NA_character_
  structure(c(list(record = "surveyframe pilot record", record_version = 1L),
              sframe_record_binding(instrument),
              list(n_pilot = as.integer(n_pilot), completion_rate = completion_rate,
                   date = sframe_record_check_date(date),
                   flagged_items = sframe_record_check_flags(flagged_items, "flagged_items"),
                   reliability = as.list(reliability), data_sha256 = data_hash,
                   notes = paste(as.character(notes), collapse = "\n"))),
            class = "sframe_pilot")
}

#' Write and read a review or pilot record
#'
#' Writes a record from [sframe_review()] or [sframe_pilot()] as canonical
#' JSON, so the same record gives the same bytes and the same sha256 on any
#' machine, and reads it back.
#'
#' @param record An `sframe_review` or `sframe_pilot` record.
#' @param path The file to write or read.
#' @return `sframe_write_record()` returns `path`, invisibly.
#'   `sframe_read_record()` returns the record.
#' @export
#' @family Provenance functions
#' @examples
#' d <- sframe_demo("two_group")
#' rv <- sframe_review(d$instrument, "Reviewer A", "accept", "2027-01-12")
#' path <- sframe_write_record(rv, file.path(tempdir(), "review.json"))
#' sframe_read_record(path)
sframe_write_record <- function(record, path) {
  if (!inherits(record, c("sframe_review", "sframe_pilot"))) {
    sframe_abort_validation("`record` must come from sframe_review() or sframe_pilot().")
  }
  payload <- sframe_canonical_payload(unclass(record))
  json <- jsonlite::toJSON(payload, auto_unbox = TRUE, pretty = FALSE, null = "null", na = "null", digits = NA)
  json <- gsub("\"(item_flags|scale_flags|flagged_items|reliability)\":\\[\\]", "\"\\1\":{}", as.character(json))
  writeLines(json, path, useBytes = TRUE)
  invisible(path)
}

#' @rdname sframe_write_record
#' @export
sframe_read_record <- function(path) {
  x <- jsonlite::fromJSON(path, simplifyVector = FALSE)
  cls <- switch(x$record %||% "",
                "surveyframe review record" = "sframe_review",
                "surveyframe pilot record" = "sframe_pilot",
                sframe_abort_validation(paste0("'", path, "' is not a surveyframe review or pilot record.")))
  # A null in the file reads back as missing, so the record writes again the same.
  if (identical(cls, "sframe_pilot") && is.null(x$data_sha256)) x["data_sha256"] <- list(NA_character_)
  structure(x, class = cls)
}

#' Check that a review or pilot record is about this questionnaire
#'
#' Compares the content hash a record carries with the content hash of the
#' questionnaire. A record about another version, even 1 with a word changed,
#' does not match.
#'
#' @param record An `sframe_review` or `sframe_pilot` record, or the path to
#'   one.
#' @param instrument The questionnaire, an `sframe` object or the path to a
#'   `.sframe` file.
#' @return `TRUE` or `FALSE`, with the reason as the attribute `"reason"`.
#' @export
#' @family Provenance functions
#' @examples
#' d <- sframe_demo("two_group")
#' rv <- sframe_review(d$instrument, "Reviewer A", "accept", "2027-01-12")
#' sframe_check_record(rv, d$instrument)
sframe_check_record <- function(record, instrument) {
  if (is.character(record)) record <- sframe_read_record(record)
  if (is.character(instrument)) instrument <- read_sframe(instrument)
  sframe_check_instrument(instrument)
  now <- sframe_hex(sframe_hash_value(instrument))
  ok <- identical(record$instrument_hash, now)
  what <- if (inherits(record, "sframe_review")) "review" else "pilot"
  reason <- if (ok) {
    sprintf("The %s is about this version of the questionnaire.", what)
  } else {
    sprintf("The %s is about another version of the questionnaire (%s), not this one (%s).", what,
            record$instrument_version %||% "unknown", instrument$meta$version %||% "unknown")
  }
  structure(ok, reason = reason)
}

#' @export
print.sframe_review <- function(x, ...) {
  cat("Review of \"", x$instrument_title, "\" version ", x$instrument_version, "\n", sep = "")
  cat("  ", x$reviewer, ", ", x$date, ": ", x$recommendation, "\n", sep = "")
  for (id in names(x$item_flags)) cat("  Item ", id, ": ", x$item_flags[[id]], "\n", sep = "")
  for (id in names(x$scale_flags)) cat("  Scale ", id, ": ", x$scale_flags[[id]], "\n", sep = "")
  if (nzchar(x$comments %||% "")) cat("  ", x$comments, "\n", sep = "")
  cat("  Questionnaire hash ", substr(x$instrument_hash, 1, 12), "\n", sep = "")
  invisible(x)
}

#' @export
print.sframe_pilot <- function(x, ...) {
  cat("Pilot of \"", x$instrument_title, "\" version ", x$instrument_version, ", closed ", x$date, "\n", sep = "")
  cat(sprintf("  %d took part, %.0f%% finished\n", x$n_pilot, 100 * x$completion_rate))
  for (id in names(x$flagged_items)) cat("  Item ", id, ": ", x$flagged_items[[id]], "\n", sep = "")
  for (id in names(x$reliability)) cat(sprintf("  Scale %s: reliability %.2f\n", id, x$reliability[[id]]))
  if (nzchar(x$notes %||% "")) cat("  ", x$notes, "\n", sep = "")
  cat("  Questionnaire hash ", substr(x$instrument_hash, 1, 12), "\n", sep = "")
  invisible(x)
}
