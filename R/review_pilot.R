# R/review_pilot.R

# Records of the expert review and the pilot of a questionnaire. Each binds
# to the content hash of the version it is about, so a record cannot be
# passed off as being about a later version. A record is a file of its own
# beside the .sframe file, which can travel in a bundle among its extras, or
# an entry inside the .sframe file, in meta$reviews or meta$pilots. Inside
# the file the records stay out of the content hash, as plan_records do (see
# R/plan_records.R), so a review added to a sealed questionnaire asks for no
# amendment. The same record can be in both places. Where the 2 copies
# differ, each function that meets them says so and picks neither.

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

# What a record is about. content_hash is the questionnaire's content
# fingerprint, which a seal, a receipt or another record leaves as it is.
# instrument_hash is the hash of the file without its records, kept for the
# records written before content_hash existed. Validation is stamped first,
# since a file is written with it.
sframe_record_binding <- function(instrument) {
  written <- instrument
  written$meta$validated <- TRUE
  list(instrument_hash = sframe_record_instrument_hash(instrument),
       content_hash = sframe_content_hash(written),
       instrument_version = as.character(instrument$meta$version %||% ""),
       instrument_title = as.character(instrument$meta$title %||% ""))
}

sframe_record_instrument_hash <- function(instrument) {
  sframe_hex(sframe_hash_payload(sframe_without_records(sframe_serialization_payload(instrument))))
}

#' Record an expert review of a questionnaire
#'
#' Records 1 reviewer's verdict on 1 version of a questionnaire, with the
#' items and scales they flagged. The record carries the questionnaire's
#' content hash, so [sframe_check_record()] can tell whether it is about the
#' version in hand. Keep it inside the questionnaire with
#' [sframe_add_record()], or write it with [sframe_write_record()] and pass
#' the file to [sframe_bundle()] among its `extras`.
#'
#' The record holds the reviewer's name only when you type it. Whoever gets
#' the file the record is in can read it, so ask the reviewer first.
#'
#' @param instrument The questionnaire, an `sframe` object.
#' @param reviewer Who reviewed it, as they want to be named, or `NULL` to
#'   keep the review with no name.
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
  if (!is.null(reviewer) && (!is.character(reviewer) || length(reviewer) != 1 || is.na(reviewer) ||
                             !nzchar(trimws(reviewer)))) {
    sframe_abort_validation("`reviewer` must be 1 name, or NULL to keep the review with no name.")
  }
  recommendation <- rlang::arg_match(recommendation, .sframe_review_recommendations)
  sframe_record_check_ids(names(item_flags), vapply(instrument$items, `[[`, "", "id"), "item ids")
  sframe_record_check_ids(names(scale_flags), vapply(instrument$scales %||% list(), `[[`, "", "id"), "scale ids")
  sframe_record_new(c(list(record = "surveyframe review record", record_version = 1L),
                      sframe_record_binding(instrument),
                      if (!is.null(reviewer)) list(reviewer = trimws(reviewer)),
                      list(recommendation = recommendation,
                           date = sframe_record_check_date(date),
                           item_flags = sframe_record_check_flags(item_flags, "item_flags"),
                           scale_flags = sframe_record_check_flags(scale_flags, "scale_flags"),
                           comments = paste(as.character(comments), collapse = "\n"))),
                    "sframe_review")
}

#' Record the pilot of a questionnaire
#'
#' Records what a pilot of 1 version of a questionnaire found: how many took
#' part, how many finished, the items that caused trouble and the
#' reliability of each scale. Give the pilot's responses to record the hash
#' of the data beside the counts. Like [sframe_review()], the record carries
#' the questionnaire's content hash, and [sframe_add_record()] keeps it
#' inside the questionnaire.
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
  sframe_record_new(c(list(record = "surveyframe pilot record", record_version = 1L),
                      sframe_record_binding(instrument),
                      list(n_pilot = as.integer(n_pilot), completion_rate = completion_rate,
                           date = sframe_record_check_date(date),
                           flagged_items = sframe_record_check_flags(flagged_items, "flagged_items"),
                           reliability = as.list(reliability), data_sha256 = data_hash,
                           notes = paste(as.character(notes), collapse = "\n"))),
                    "sframe_pilot")
}

# A record with its own id, taken from what it holds when it is made and kept
# as it is afterwards. 2 copies of a record are known by it even after 1 of
# them was edited.
sframe_record_new <- function(fields, cls) {
  x <- structure(fields, class = cls)
  plain <- sframe_record_bare(x)
  id <- substr(sframe_sha256_json(sframe_hash_json(plain)), 1L, 16L)
  structure(c(fields[1:2], list(record_id = id), fields[-(1:2)]), class = cls)
}

# The form a record is compared and stored inside the questionnaire in: no
# class, and no field that is empty, since a file written by hand may leave
# one out.
sframe_record_bare <- function(x) {
  x <- unclass(x)
  empty <- function(v) is.null(v) || length(v) == 0L || (is.atomic(v) && length(v) == 1L && (is.na(v) || identical(v, "")))
  x <- x[!vapply(x, empty, logical(1))]
  for (f in intersect(c("item_flags", "scale_flags", "flagged_items", "reliability"), names(x))) {
    x[[f]] <- lapply(as.list(x[[f]]), function(v) if (is.list(v)) unlist(v) else unname(v))
  }
  if (!is.null(x$n_pilot)) x$n_pilot <- as.integer(x$n_pilot)
  if (!is.null(x$record_version)) x$record_version <- as.integer(x$record_version)
  x
}

# A record read from the questionnaire file, with the fields it left out.
sframe_restore_record <- function(x, cls) {
  if (!is.list(x)) return(x)
  fill <- if (identical(cls, "sframe_review")) {
    list(item_flags = list(), scale_flags = list(), comments = "")
  } else list(flagged_items = list(), reliability = list(), data_sha256 = NA_character_, notes = "")
  for (f in names(fill)) if (is.null(x[[f]])) x[f] <- fill[f]
  structure(x, class = cls)
}

# The records as meta holds them in the payload, each only when there is 1.
sframe_meta_records_payload <- function(meta) {
  for (f in c("reviews", "pilots")) {
    x <- meta[[f]]
    meta[[f]] <- NULL
    if (is.list(x) && length(x)) meta[[f]] <- unname(lapply(x, function(e) if (is.list(e)) sframe_record_bare(e) else e))
  }
  meta
}

# Every record inside the questionnaire, reviews first, each with its class.
sframe_records_held <- function(instrument) {
  get <- function(f, cls) lapply(unname(instrument$meta[[f]] %||% list()), sframe_restore_record, cls = cls)
  c(get("reviews", "sframe_review"), get("pilots", "sframe_pilot"))
}

# Whether 2 records are copies of 1: the same id, or the same kind of record
# of the same version on the same day, by the same named reviewer.
sframe_record_same <- function(a, b) {
  a <- sframe_record_bare(a); b <- sframe_record_bare(b)
  if (!identical(a$record, b$record)) return(FALSE)
  if (!is.null(a$record_id) && identical(a$record_id, b$record_id)) return(TRUE)
  version <- (!is.null(a$content_hash) && identical(a$content_hash, b$content_hash)) ||
    (!is.null(a$instrument_hash) && identical(a$instrument_hash, b$instrument_hash))
  version && identical(a$date, b$date) &&
    (identical(a$record, "surveyframe pilot record") || (!is.null(a$reviewer) && identical(a$reviewer, b$reviewer)))
}

# The fields 2 copies of a record differ in, in words. None when they agree.
# The id and the older hash are how a record is found, and are left out.
sframe_record_differences <- function(a, b) {
  a <- sframe_record_bare(a); b <- sframe_record_bare(b)
  words <- c(reviewer = "the reviewer", recommendation = "the recommendation", date = "the date",
             item_flags = "the questions flagged", scale_flags = "the scales flagged", comments = "the comments",
             n_pilot = "how many took part", completion_rate = "the share who finished",
             flagged_items = "the questions that caused trouble", reliability = "the reliability",
             data_sha256 = "the hash of the data", notes = "the notes", content_hash = "the version it is about",
             instrument_version = "the version number", instrument_title = "the title")
  f <- setdiff(union(names(a), names(b)), c("record", "record_version", "record_id", "instrument_hash",
                                            if (is.null(a$content_hash) || is.null(b$content_hash)) "content_hash"))
  same <- vapply(f, function(k) isTRUE(all.equal(sframe_record_sorted(a[[k]]), sframe_record_sorted(b[[k]]), tolerance = 1e-12)), logical(1))
  f <- f[!same]
  unname(ifelse(f %in% names(words), words[f], paste0("`", f, "`")))
}
sframe_record_sorted <- function(v) if (is.list(v) && length(names(v))) v[order(names(v), method = "radix")] else v

# The copy of a record the questionnaire holds, or NULL.
sframe_record_match <- function(record, instrument) {
  held <- sframe_records_held(instrument)
  hit <- Filter(function(h) sframe_record_same(h, record), held)
  if (length(hit)) hit[[1]]
}

sframe_record_noun <- function(x) if (inherits(x, "sframe_review")) "review" else "pilot"

# 1 message for each record inside the questionnaire that is not what it
# should be. The ids a review flags are checked when it is made: a question it
# names may have been removed since.
sframe_meta_record_problems <- function(instrument) {
  out <- character(0)
  one <- function(v) is.character(v) && length(v) == 1L && !is.na(v) && nzchar(trimws(v))
  for (f in c("reviews", "pilots")) {
    x <- instrument$meta[[f]]
    if (is.null(x)) next
    noun <- sub("s$", "", f)
    if (!is.list(x) || !is.null(names(x)) || !length(x)) {
      out <- c(out, paste0("`meta$", f, "` must be a list of ", noun, " records. Drop it when there is none."))
      next
    }
    for (i in seq_along(x)) {
      e <- x[[i]]
      say <- function(...) out <<- c(out, paste0("The ", noun, " record ", i, ": ", ...))
      if (!is.list(e) || !identical(e$record, paste("surveyframe", noun, "record"))) {
        say("it is no ", noun, " record. Make it with sframe_", noun, "() and add it with sframe_add_record().")
        next
      }
      if (!one(e$content_hash) || !grepl("^[0-9a-f]{64}$", e$content_hash)) {
        say("`content_hash` must be the fingerprint of the version it is about.")
      }
      if (!one(e$date) || !grepl("^\\d{4}-\\d{2}-\\d{2}$", e$date) || is.na(as.Date(e$date, format = "%Y-%m-%d"))) {
        say("`date` must be 1 date, written as YYYY-MM-DD.")
      }
      if (f == "reviews") {
        if (!one(e$recommendation) || !e$recommendation %in% .sframe_review_recommendations) {
          say("`recommendation` must be 1 of ", paste0("\"", .sframe_review_recommendations, "\"", collapse = ", "), ".")
        }
        if (!is.null(e$reviewer) && !one(e$reviewer)) say("`reviewer` must be 1 name, or left out.")
      } else {
        n <- e$n_pilot; r <- e$completion_rate
        if (!is.numeric(n) || length(n) != 1L || is.na(n) || n < 1 || n %% 1) say("`n_pilot` must be 1 whole number of 1 or more.")
        if (!is.numeric(r) || length(r) != 1L || is.na(r) || r < 0 || r > 1) say("`completion_rate` must be 1 share from 0 to 1.")
      }
    }
  }
  out
}

#' Keep a review or a pilot record inside the questionnaire
#'
#' `sframe_add_record()` puts a record from [sframe_review()] or
#' [sframe_pilot()] inside the questionnaire, so the `.sframe` file carries
#' it. `sframe_get_records()` lists the records a questionnaire holds and
#' `sframe_drop_record()` removes 1.
#'
#' **The file travels with what the record says, names included.** Anyone who
#' receives the `.sframe` file can read the reviewer's name and comments.
#' surveyframe stores a name only when you typed it. Leave `reviewer` as
#' `NULL` in [sframe_review()] to keep a review with no name. The survey page
#' respondents open never carries these records, and a report counts them
#' without names.
#'
#' Records stay out of the questionnaire's content fingerprint, so adding or
#' removing one asks for no amendment, and the file's own hash covers them. A
#' record can only be added to the version it is about, or to a later one
#' whose amendment log names that version.
#'
#' A record file beside the questionnaire keeps working, and the same record
#' can be in both places. When the 2 copies differ, `sframe_add_record()`
#' stops and names the fields that differ, [sframe_check_record()] says so,
#' and [sframe_bundle()] and [verify_bundle()] report it. None of them picks
#' 1 for you.
#'
#' A file that holds a record is written as format 2.0, which surveyframe
#' 0.4.4 and older refuse with the advice to update.
#'
#' @param instrument An `sframe` object.
#' @param record For `sframe_add_record()`, a record from [sframe_review()] or
#'   [sframe_pilot()], or the path to one. For `sframe_drop_record()`, the
#'   number of the record as `sframe_get_records()` lists it.
#' @return `sframe_get_records()` returns a data frame with 1 row for each
#'   record: `record` (its number), `type`, `date`, `reviewer` (`NA` when not
#'   named), `summary`, `current` (whether it is about the questionnaire as it
#'   is) and `amendments_after`. The other 2 return the instrument. Save it
#'   with [write_sframe()].
#' @examples
#' ins <- sframe_demo("two_group")$instrument
#' rv <- sframe_review(ins, NULL, "accept with changes", "2027-01-12",
#'                     comments = "Shorten the consent text.")
#' ins <- sframe_add_record(ins, rv)
#' sframe_get_records(ins)
#' ins <- sframe_drop_record(ins, 1)
#' @export
#' @family Provenance functions
sframe_add_record <- function(instrument, record) {
  sframe_check_instrument(instrument)
  if (is.character(record) && length(record) == 1L) record <- sframe_read_record(record)
  if (!inherits(record, c("sframe_review", "sframe_pilot"))) {
    sframe_abort_validation("`record` must come from sframe_review() or sframe_pilot(), or be the path to such a record.")
  }
  instrument <- sframe_as_written(instrument)
  noun <- sframe_record_noun(record)
  about <- sframe_record_about(record, instrument)
  if (is.na(about$after)) {
    sframe_abort_validation(paste0("The ", noun, " is about another questionnaire, or a version this one's amendment ",
                                   "log does not name. It was not added."))
  }
  held <- sframe_record_match(record, instrument)
  if (!is.null(held)) {
    diff <- sframe_record_differences(held, record)
    if (!length(diff)) return(instrument)
    rlang::abort(paste0(
      "The questionnaire already holds this ", noun, ", and the 2 copies differ in ", sframe_and_list(diff),
      ". Nothing was changed. Remove the copy you do not want with sframe_drop_record(), then add the other."),
      class = c("sframe_record_conflict", "sframe_validation_error", "sframe_error"))
  }
  # A record from before content_hash gets it, since the match above tied it
  # to this version.
  if (is.null(record$content_hash)) record$content_hash <- about$fingerprint
  f <- paste0(noun, "s")
  instrument$meta[[f]] <- c(unname(instrument$meta[[f]] %||% list()), list(record))
  bad <- sframe_meta_record_problems(list(meta = stats::setNames(list(list(record)), f)))
  if (length(bad)) sframe_abort_validation(paste(bad, collapse = " "))
  instrument
}

#' @rdname sframe_add_record
#' @export
sframe_get_records <- function(instrument) {
  sframe_check_instrument(instrument)
  held <- sframe_records_held(instrument)
  rows <- lapply(seq_along(held), function(i) {
    x <- held[[i]]
    after <- sframe_record_about(x, instrument)$after
    review <- inherits(x, "sframe_review")
    flagged <- length(x$item_flags) + length(x$scale_flags) + length(x$flagged_items)
    summary <- if (review) sframe_capitalise(as.character(x$recommendation %||% "")) else {
      sprintf("%d took part, %.0f%% finished", as.integer(x$n_pilot), 100 * as.numeric(x$completion_rate))
    }
    if (flagged) summary <- paste0(summary, ", ", flagged, if (flagged == 1L) " flag" else " flags")
    data.frame(record = i, type = sframe_record_noun(x), date = as.character(x$date %||% NA_character_),
               reviewer = if (review) as.character(x$reviewer %||% NA_character_) else NA_character_,
               summary = summary, current = isTRUE(after == 0L), amendments_after = as.integer(after),
               stringsAsFactors = FALSE)
  })
  if (length(rows)) return(do.call(rbind, rows))
  data.frame(record = integer(0), type = character(0), date = character(0), reviewer = character(0),
             summary = character(0), current = logical(0), amendments_after = integer(0))
}

#' @rdname sframe_add_record
#' @export
sframe_drop_record <- function(instrument, record) {
  sframe_check_instrument(instrument)
  held <- sframe_records_held(instrument)
  if (!is.numeric(record) || length(record) != 1L || is.na(record) || !record %in% seq_along(held)) {
    sframe_abort_validation(if (length(held)) {
      sprintf("`record` must be 1 whole number from 1 to %d, as sframe_get_records() lists them.", length(held))
    } else "This questionnaire holds no review or pilot record.")
  }
  gone <- sframe_record_bare(held[[record]])
  kept <- held[-record]
  is_review <- vapply(kept, inherits, logical(1), "sframe_review")
  instrument$meta$reviews <- if (any(is_review)) kept[is_review]
  instrument$meta$pilots <- if (any(!is_review)) kept[!is_review]
  origin <- attr(instrument, "sframe_origin")
  if (length(origin$records)) {
    origin$records <- Filter(function(e) !identical(e, gone), origin$records)
    attr(instrument, "sframe_origin") <- origin
  }
  instrument
}

# Which version a record is about: the fingerprint, and how many amendments
# came after it (0 for the questionnaire as it is, NA when it is not named).
sframe_record_about <- function(record, instrument) {
  fp <- record$content_hash
  if (is.null(fp)) {
    # Written before content_hash: it names the hash of the file as it was.
    now <- identical(record$instrument_hash, sframe_record_instrument_hash(instrument))
    return(list(after = if (now) 0L else NA_integer_, fingerprint = sframe_content_hash(instrument)))
  }
  list(after = sframe_fingerprint_age(instrument, fp), fingerprint = fp)
}

# The records of 2 versions together, for amend_sframe(): the earlier
# version's, then any only the later one holds.
sframe_join_records <- function(previous, instrument, field) {
  out <- unname(previous$meta[[field]] %||% list())
  for (e in unname(instrument$meta[[field]] %||% list())) {
    if (!any(vapply(out, function(o) identical(sframe_record_bare(o), sframe_record_bare(e)), logical(1)))) {
      out <- c(out, list(e))
    }
  }
  if (length(out)) out
}

# The record files among a set of paths whose copy inside the questionnaire
# differs: the file, what it is and the fields.
sframe_record_conflicts <- function(paths, instrument) {
  out <- list()
  if (!length(sframe_records_held(instrument))) return(out)
  for (p in paths) {
    if (!grepl("[.]json$", p, ignore.case = TRUE)) next
    x <- tryCatch(sframe_read_record(p), error = function(e) NULL)
    held <- if (!is.null(x)) sframe_record_match(x, instrument)
    if (is.null(held)) next
    diff <- sframe_record_differences(held, x)
    if (length(diff)) {
      out[[length(out) + 1L]] <- list(file = basename(p), type = sframe_record_noun(x), date = as.character(held$date), differs_in = diff)
    }
  }
  out
}
sframe_record_conflict_sentence <- function(x, folder = "") {
  sprintf("The %s of %s in %s%s and the copy inside the questionnaire differ in %s. Neither was chosen.",
          x$type, x$date, folder, x$file, sframe_and_list(unlist(x$differs_in)))
}

# 1 row for the Provenance table: counts alone, since a report goes further
# than the file, and the names in it are for those who hold the file.
sframe_record_count_row <- function(instrument) {
  r <- sframe_get_records(instrument)
  if (!nrow(r)) return(NULL)
  say <- function(type, noun) {
    n <- sum(r$type == type)
    if (!n) return(NULL)
    sprintf("%d %s%s", n, noun, if (n == 1L) "" else "s")
  }
  n <- nrow(r); now <- sum(r$current)
  data.frame(Field = "Reviews and pilots in the file",
             Value = paste0(sframe_and_list(c(say("review", "review"), say("pilot", "pilot"))), ", ",
                            if (now == n) { if (n == 1L) "about this version." else "all about this version." }
                            else sprintf("%d of %d about this version.", now, n)),
             stringsAsFactors = FALSE)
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
#' does not match. A seal, a receipt or a record added since leaves the
#' content as it was, so the record still matches.
#'
#' When the questionnaire holds a copy of the record (see
#' [sframe_add_record()]), the 2 are compared as well, and the reason says
#' where they differ.
#'
#' @param record An `sframe_review` or `sframe_pilot` record, or the path to
#'   one.
#' @param instrument The questionnaire, an `sframe` object or the path to a
#'   `.sframe` file.
#' @return `TRUE` or `FALSE`, with the reason as the attribute `"reason"`.
#'   The attribute `"in_file"` is `"same"` or `"differs"` when the
#'   questionnaire holds a copy of the record, and `"absent"` when it does
#'   not.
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
  after <- sframe_record_about(record, instrument)$after
  ok <- isTRUE(after == 0L)
  what <- sframe_record_noun(record)
  reason <- if (ok) {
    sprintf("The %s is about this version of the questionnaire.", what)
  } else if (!is.na(after)) {
    sprintf("The %s is about another version of the questionnaire, before the last %s.", what,
            if (after == 1L) "amendment" else paste(after, "amendments"))
  } else {
    sprintf("The %s is about another version of the questionnaire (%s), not this one (%s).", what,
            record$instrument_version %||% "unknown", instrument$meta$version %||% "unknown")
  }
  held <- sframe_record_match(record, instrument)
  diff <- if (!is.null(held)) sframe_record_differences(held, record)
  if (length(diff)) {
    reason <- paste0(reason, " The questionnaire holds another copy of it, and the 2 differ in ",
                     sframe_and_list(diff), ". Neither was chosen.")
  }
  structure(ok, reason = reason,
            in_file = if (is.null(held)) "absent" else if (length(diff)) "differs" else "same")
}

#' @export
print.sframe_review <- function(x, ...) {
  cat("Review of \"", x$instrument_title, "\" version ", x$instrument_version, "\n", sep = "")
  cat("  ", x$reviewer %||% "A reviewer not named", ", ", x$date, ": ", x$recommendation, "\n", sep = "")
  for (id in names(x$item_flags)) cat("  Item ", id, ": ", x$item_flags[[id]], "\n", sep = "")
  for (id in names(x$scale_flags)) cat("  Scale ", id, ": ", x$scale_flags[[id]], "\n", sep = "")
  if (nzchar(x$comments %||% "")) cat("  ", x$comments, "\n", sep = "")
  cat("  Questionnaire ", if (is.null(x$content_hash)) "hash " else "fingerprint ",
      substr(x$content_hash %||% x$instrument_hash, 1, 12), "\n", sep = "")
  invisible(x)
}

#' @export
print.sframe_pilot <- function(x, ...) {
  cat("Pilot of \"", x$instrument_title, "\" version ", x$instrument_version, ", closed ", x$date, "\n", sep = "")
  cat(sprintf("  %d took part, %.0f%% finished\n", x$n_pilot, 100 * x$completion_rate))
  for (id in names(x$flagged_items)) cat("  Item ", id, ": ", x$flagged_items[[id]], "\n", sep = "")
  for (id in names(x$reliability)) cat(sprintf("  Scale %s: reliability %.2f\n", id, x$reliability[[id]]))
  if (nzchar(x$notes %||% "")) cat("  ", x$notes, "\n", sep = "")
  cat("  Questionnaire ", if (is.null(x$content_hash)) "hash " else "fingerprint ",
      substr(x$content_hash %||% x$instrument_hash, 1, 12), "\n", sep = "")
  invisible(x)
}
