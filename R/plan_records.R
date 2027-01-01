# R/plan_records.R
#
# Dated receipts and registrations kept inside the .sframe file, in the
# optional top-level list `plan_records`. Each entry names the content
# fingerprint it is about, so a later amendment leaves it readable as a
# record of the earlier version. The list stays out of the content
# fingerprint, as amendments and references do: a receipt dates the
# fingerprint, so it cannot be part of it, and a DOI arrives after the plan
# it names. The file's own hash covers it.
#
# 0.4.4 and older read a file with a block they do not know and drop the
# block at the next save without a word. So a file that holds a record is
# written as format 2.0, which those versions refuse with the advice to
# update. A file with no record is written as before, with the hash it had.
# The review and pilot records in meta$reviews and meta$pilots follow the same
# rules: see R/review_pilot.R.

# The top-level formats: 1.0 for every file without records, 2.0 with them.
# sframe_serialization_payload() sets it, and the fingerprint is always taken
# with 1.0, so adding a record never moves it.
SFRAME_FORMAT_RECORDS <- "2.0"

sframe_plan_registries <- c(osf = "OSF", zenodo = "Zenodo", other = "Another registry")

sframe_payload_has_records <- function(payload) {
  length(payload$plan_records) > 0L || length(payload$meta$reviews) > 0L || length(payload$meta$pilots) > 0L
}

# A payload as it stands without the records that describe it from outside:
# the same questionnaire and plan, in the form written before they existed.
sframe_without_records <- function(payload) {
  if (sframe_payload_has_records(payload) ||
      identical(payload$sframe_format, SFRAME_FORMAT_RECORDS)) {
    payload$sframe_format <- SFRAME_FORMAT_VERSION
  }
  payload$plan_records <- NULL
  payload$meta$reviews <- NULL
  payload$meta$pilots <- NULL
  payload
}

sframe_plan_records_plain <- function(x) {
  if (!is.list(x) || !length(x)) return(NULL)
  unname(lapply(x, function(e) if (is.list(e)) Filter(Negate(is.null), unclass(e)) else e))
}

# 1 message for each field that does not hold what it should.
sframe_plan_record_problems <- function(instrument) {
  x <- instrument$plan_records
  if (is.null(x)) return(character(0))
  if (!is.list(x) || !is.null(names(x))) return("`plan_records` must be a list of receipts and registrations.")
  if (!length(x)) return("`plan_records` is present and empty. Drop it: a file with no record has no such field.")
  one <- function(v) is.character(v) && length(v) == 1L && !is.na(v) && nzchar(trimws(v))
  out <- character(0)
  for (i in seq_along(x)) {
    e <- x[[i]]
    say <- function(...) out <<- c(out, paste0("Plan record ", i, ": ", ...))
    if (!is.list(e) || !one(e$type) || !e$type %in% c("receipt", "registration")) {
      say("`type` must be \"receipt\" or \"registration\".")
      next
    }
    if (!one(e$fingerprint) || !grepl("^[0-9a-f]{64}$", e$fingerprint)) {
      say("`fingerprint` must be 64 lower-case hexadecimal characters.")
    }
    fields <- c("type", "fingerprint", "date",
                if (e$type == "receipt") c("service", "receipt") else c("registry", "id", "url"))
    extra <- setdiff(names(e), fields)
    if (length(extra)) say("a ", e$type, " has no field ", paste0("`", extra, "`", collapse = ", "), ".")
    if (e$type == "receipt") {
      if (!one(e$date) || is.na(sframe_plan_record_time(e$date))) {
        say("`date` must be the receipt's time in UTC, written as 2027-01-05T09:30:00Z.")
      }
      if (!is.null(e$service) && !one(e$service)) say("`service` must be the name of the time stamp service.")
      if (is.null(sframe_plan_record_bytes(e))) say("`receipt` must be the .tsr file in base64, on 1 line.")
    } else {
      if (!one(e$date) || !grepl("^\\d{4}-\\d{2}-\\d{2}$", e$date) ||
          is.na(as.Date(e$date, format = "%Y-%m-%d"))) {
        say("`date` must be the date of the registration, written as YYYY-MM-DD.")
      }
      if (!one(e$registry) || !e$registry %in% names(sframe_plan_registries)) {
        say("`registry` must be 1 of ", paste0("\"", names(sframe_plan_registries), "\"", collapse = ", "), ".")
      }
      if (!is.null(e$id) && !(one(e$id) && grepl("^10\\.\\d{4,9}/\\S+$", e$id))) {
        say("`id` must be a DOI without https://doi.org/, such as 10.17605/OSF.IO/ABCDE.")
      }
      if (!is.null(e$url) && !(one(e$url) && grepl("^https://[^\\s/]\\S*$", e$url, perl = TRUE))) {
        say("`url` must be 1 web address that starts with https://.")
      }
      if (is.null(e$id) && is.null(e$url)) say("a registration needs `id`, its DOI, or `url`, its address.")
    }
  }
  out
}

sframe_plan_record_time <- function(x) {
  x <- as.character(x %||% "")[1]
  if (is.na(x) || !grepl("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$", x)) return(as.POSIXct(NA, tz = "UTC"))
  as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
}

# A stored receipt's bytes, or NULL. base64_decode() skips what it cannot
# read, so the bytes must write back to the text the file holds.
sframe_plan_record_bytes <- function(e) {
  b <- e$receipt
  if (!is.character(b) || length(b) != 1L || is.na(b) || !nzchar(b) ||
      !grepl("^[A-Za-z0-9+/]+=*$", b)) return(NULL)
  raw <- tryCatch(openssl::base64_decode(b), error = function(err) NULL)
  if (is.null(raw) || !length(raw) || !identical(openssl::base64_encode(raw), b)) return(NULL)
  raw
}

# The instrument as write_sframe() will hold it. Validation stamps
# meta$validated, which is part of the fingerprint, so a record made before
# it would name a fingerprint no file holds.
sframe_as_written <- function(instrument) {
  out <- as_sframe(validate_sframe(instrument, strict = TRUE))
  for (a in c("sframe_origin", "sframe_verified", "sframe_read_hash")) {
    attr(out, a) <- attr(instrument, a)
  }
  out
}

#' Keep a dated receipt or a registration in the questionnaire
#'
#' `sframe_add_receipt()` puts a dated receipt, the `.tsr` file from
#' [sframe_date_plan()], inside the questionnaire, so the plan and its date
#' travel in 1 file. `sframe_add_registration()` records where the plan is
#' registered: its DOI or its address, and the date you give.
#' `sframe_plan_records()` lists what the questionnaire holds, and
#' `sframe_drop_plan_record()` removes 1 entry.
#'
#' Records stay out of the questionnaire's content fingerprint, so adding or
#' removing one asks for no amendment and changes no fingerprint. The
#' `.sframe` file's own hash covers them, so a record edited by hand fails
#' [read_sframe()]. Each record names the fingerprint it is about. After an
#' amendment it still describes the earlier version, and the amendments made
#' since are counted.
#'
#' A receipt is checked before it is kept, with [sframe_check_plan_date()]. A
#' receipt that is invalid or dates another plan is refused. A receipt from a
#' service surveyframe does not recognise is kept and listed as such.
#'
#' A registration is kept as you state it. Nothing contacts the registry, and
#' every report labels it "stated by the researcher". Record it while the
#' questionnaire is still the version you registered, before any amendment,
#' since it is tied to the current fingerprint.
#'
#' None of these functions writes a file. Save the result with
#' [write_sframe()]. A file that holds a record is written as format 2.0,
#' which surveyframe 0.4.4 and older refuse with the advice to update, since
#' they would drop the records when they save.
#'
#' @param instrument An `sframe` object.
#' @param receipt Character path to a `.tsr` file, or its bytes as a raw
#'   vector.
#' @param registry `"osf"`, `"zenodo"` or `"other"`.
#' @param id The registration's DOI, with or without `https://doi.org/`.
#'   Leave it `NULL` when there is none.
#' @param url The registration's address, starting with `https://`. Needed
#'   when `id` is `NULL`.
#' @param date The date the plan was registered, as a `Date` or
#'   `"YYYY-MM-DD"`.
#' @param record Whole number. The entry to remove, numbered as
#'   `sframe_plan_records()` lists it.
#' @return `sframe_plan_records()` returns a data frame with 1 row for each
#'   record: `record`, `type`, `date`, `source` (the time stamp service or
#'   the registry), `link`, `status`, `fingerprint`, `current` (whether the
#'   fingerprint is the questionnaire's present one), `amendments_after` and
#'   `sentence`, the line a report prints. The other functions return the
#'   instrument.
#' @examples
#' ins <- sframe_demo("two_group")$instrument
#' ins <- sframe_add_registration(ins, "osf", id = "10.17605/OSF.IO/ABCDE",
#'                                date = "2026-12-24")
#' sframe_plan_records(ins)$sentence
#' ins <- sframe_drop_plan_record(ins, 1)
#' nrow(sframe_plan_records(ins))
#' @family Plan functions
#' @name sframe_plan_records
NULL

#' @rdname sframe_plan_records
#' @export
sframe_add_receipt <- function(instrument, receipt) {
  sframe_check_instrument(instrument)
  instrument <- sframe_as_written(instrument)
  bytes <- sframe_receipt_bytes(receipt)
  pd <- sframe_check_plan_date(instrument, bytes)
  if (!pd$status %in% c("dated", "unrecognised")) {
    rlang::abort(paste0(
      if (identical(pd$status, "other_plan")) {
        "The receipt dates another plan, and no amendment links that plan to this questionnaire."
      } else paste0("The receipt did not pass the check \"", pd$failed, "\"."),
      " It was not added."), class = c("sframe_validation_error", "sframe_error"))
  }
  text <- openssl::base64_encode(bytes)
  now <- sframe_plan_records_plain(instrument$plan_records) %||% list()
  if (any(vapply(now, function(e) identical(e$receipt, text), logical(1)))) return(instrument)
  entry <- list(type = "receipt", fingerprint = pd$fingerprint,
                date = format(pd$dated_at, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
  if (!is.na(pd$service) && nzchar(trimws(pd$service))) entry$service <- pd$service
  entry$receipt <- text
  instrument$plan_records <- c(now, list(entry))
  instrument
}

#' @rdname sframe_plan_records
#' @export
sframe_add_registration <- function(instrument, registry, id = NULL, url = NULL, date) {
  sframe_check_instrument(instrument)
  instrument <- sframe_as_written(instrument)
  registry <- rlang::arg_match0(tolower(as.character(registry)[1]), names(sframe_plan_registries),
                                arg_nm = "registry")
  text <- function(v) {
    v <- trimws(as.character(v %||% "")[1])
    if (is.na(v) || !nzchar(v)) NULL else v
  }
  id <- text(id)
  if (!is.null(id)) id <- sub("^(https?://(dx\\.)?doi\\.org/|doi:\\s*)", "", id, ignore.case = TRUE)
  day <- sframe_record_check_date(date)
  if (as.Date(day) > Sys.Date() + 1L) {
    sframe_abort_validation("`date` is in the future. Give the date the plan was registered.")
  }
  entry <- list(type = "registration", fingerprint = sframe_content_hash(instrument), date = day,
                registry = registry)
  entry$id <- id
  entry$url <- text(url)
  bad <- sframe_plan_record_problems(list(plan_records = list(entry)))
  if (length(bad)) sframe_abort_validation(paste(sub("^Plan record 1: ", "", bad), collapse = " "))
  now <- sframe_plan_records_plain(instrument$plan_records) %||% list()
  if (any(vapply(now, identical, logical(1), entry))) return(instrument)
  instrument$plan_records <- c(now, list(entry))
  instrument
}

#' @rdname sframe_plan_records
#' @export
sframe_drop_plan_record <- function(instrument, record) {
  sframe_check_instrument(instrument)
  now <- sframe_plan_records_plain(instrument$plan_records) %||% list()
  if (!is.numeric(record) || length(record) != 1L || is.na(record) || !record %in% seq_along(now)) {
    sframe_abort_validation(if (length(now)) {
      sprintf("`record` must be 1 whole number from 1 to %d, as sframe_plan_records() lists them.", length(now))
    } else "This questionnaire holds no plan record.")
  }
  gone <- now[[record]]
  now <- now[-record]
  instrument$plan_records <- if (length(now)) now
  # write_sframe() refuses a file whose records went missing, so a removal
  # asked for here is taken off what it expects to find.
  origin <- attr(instrument, "sframe_origin")
  if (length(origin$plan_records)) {
    origin$plan_records <- Filter(function(e) !identical(e, gone), origin$plan_records)
    attr(instrument, "sframe_origin") <- origin
  }
  instrument
}

# The records a file held that the instrument no longer does, as
# write_sframe() checks them: code that rebuilds an instrument from its parts
# can lose a receipt, and nobody would know.
sframe_check_record_boundary <- function(instrument, origin = attr(instrument, "sframe_origin")) {
  was <- origin$plan_records %||% list()
  now <- sframe_plan_records_plain(instrument$plan_records) %||% list()
  lost <- Filter(function(e) !any(vapply(now, identical, logical(1), e)), was)
  if (length(lost)) {
    rlang::abort(sprintf(paste0(
      "%d plan %s read from '%s' %s missing or altered. Add %s back, or remove %s with ",
      "sframe_drop_plan_record()."), length(lost), if (length(lost) == 1L) "record" else "records", origin$path,
      if (length(lost) == 1L) "is" else "are", if (length(lost) == 1L) "it" else "them",
      if (length(lost) == 1L) "it" else "them"), class = c("sframe_validation_error", "sframe_error"))
  }
  was <- origin$records %||% list()
  now <- lapply(sframe_records_held(instrument), sframe_record_bare)
  lost <- Filter(function(e) !any(vapply(now, identical, logical(1), e)), was)
  if (length(lost)) {
    rlang::abort(sprintf(paste0(
      "%d review or pilot %s read from '%s' %s missing or altered. Add %s back, or remove %s with ",
      "sframe_drop_record()."), length(lost), if (length(lost) == 1L) "record" else "records", origin$path,
      if (length(lost) == 1L) "is" else "are", if (length(lost) == 1L) "it" else "them",
      if (length(lost) == 1L) "it" else "them"), class = c("sframe_validation_error", "sframe_error"))
  }
  invisible(TRUE)
}

# The records of 2 versions together, oldest first, each once.
sframe_join_plan_records <- function(previous, instrument) {
  out <- sframe_plan_records_plain(previous$plan_records) %||% list()
  for (e in sframe_plan_records_plain(instrument$plan_records) %||% list()) {
    if (!any(vapply(out, identical, logical(1), e))) out <- c(out, list(e))
  }
  if (length(out)) out
}

# How many amendments were made after the version a fingerprint names: 0 for
# the questionnaire as it is, NA when neither it nor its log names it.
sframe_fingerprint_age <- function(instrument, fingerprint) {
  cand <- sframe_plan_date_candidates(instrument)
  i <- match(fingerprint, cand$fingerprint)
  if (is.na(i) && length(fingerprint) == 1L && fingerprint %in%
      tryCatch(sframe_content_hash_candidates(instrument, fingerprint), error = function(e) character(0))) {
    return(0L)
  }
  if (is.na(i)) NA_integer_ else cand$after[i]
}

sframe_plan_record_amended <- function(after) {
  if (is.na(after)) return(" It names a version this file's amendment log does not.")
  if (after == 0L) return("")
  sprintf(" %d %s made after it, listed under Amendments.", after,
          if (after == 1L) "amendment was" else "amendments were")
}

#' @rdname sframe_plan_records
#' @export
sframe_plan_records <- function(instrument) {
  sframe_check_instrument(instrument)
  x <- sframe_plan_records_plain(instrument$plan_records) %||% list()
  if (!length(x)) {
    return(data.frame(record = integer(0), type = character(0), date = character(0), source = character(0),
                      link = character(0), status = character(0), fingerprint = character(0),
                      current = logical(0), amendments_after = integer(0), sentence = character(0)))
  }
  rows <- lapply(seq_along(x), function(i) {
    e <- x[[i]]
    if (identical(e$type, "receipt")) {
      # Read from the receipt itself, never from the fields beside it.
      bytes <- sframe_plan_record_bytes(e)
      pd <- if (is.null(bytes)) NULL else tryCatch(sframe_check_plan_date(instrument, bytes), error = function(err) NULL)
      after <- pd$amendments_after %||% NA_integer_
      status <- pd$status %||% "invalid"
      at <- pd$dated_at %||% as.POSIXct(NA, tz = "UTC")
      date <- if (is.na(at)) NA_character_ else format(at, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
      source <- pd$service %||% NA_character_
      link <- NA_character_
      fp <- pd$fingerprint %||% NA_character_
      if (is.na(fp)) fp <- as.character(e$fingerprint %||% NA_character_)
      sentence <- sframe_plan_receipt_sentence(pd)
    } else {
      fp <- as.character(e$fingerprint %||% NA_character_)
      after <- sframe_fingerprint_age(instrument, fp)
      status <- "stated"
      date <- as.character(e$date %||% NA_character_)
      source <- if (isTRUE(e$registry %in% names(sframe_plan_registries))) sframe_plan_registries[[e$registry]] else as.character(e$registry %||% "")
      link <- if (!is.null(e$id)) paste0("https://doi.org/", e$id) else as.character(e$url %||% "")
      sentence <- paste0(sprintf("Registered %s on %s, %s (stated by the researcher).",
                                 if (identical(e$registry, "other")) "with another registry" else paste("with", source),
                                 sframe_plan_record_day(date), link),
                         sframe_plan_record_amended(after))
    }
    data.frame(record = i, type = as.character(e$type %||% ""), date = date, source = source, link = link,
               status = status, fingerprint = fp, current = isTRUE(after == 0L),
               amendments_after = as.integer(after), sentence = sentence, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# What a receipt says by itself. sframe_plan_date_sentence() adds how it
# stands to the first response, which a list of the file's records cannot see.
sframe_plan_receipt_sentence <- function(pd) {
  if (is.null(pd)) return("The receipt in this file could not be read.")
  if (identical(pd$status, "other_plan")) return("The receipt is for another plan, and no amendment links the two.")
  if (identical(pd$status, "invalid")) return(sprintf("The receipt did not pass the check \"%s\".", pd$failed))
  by <- if (!is.na(pd$service)) paste0(" by ", pd$service) else ""
  paste0("Dated ", sframe_plan_date_when(pd$dated_at), by,
         if (identical(pd$status, "dated")) "." else ", a service surveyframe does not recognise, so the date is not confirmed.",
         sframe_plan_record_amended(pd$amendments_after))
}

sframe_plan_record_day <- function(date) {
  d <- suppressWarnings(as.Date(date, format = "%Y-%m-%d"))
  if (is.na(d)) return("a date it does not state")
  paste(as.integer(format(d, "%d")), format(d, "%B %Y"))
}

# The receipt in the file that says most about the plan: 1 that passes before
# 1 that does not, then the fewest amendments after it, then the earliest.
# NULL when the file holds none.
sframe_plan_receipt_held <- function(instrument) {
  x <- Filter(function(e) identical(e$type, "receipt"), sframe_plan_records_plain(instrument$plan_records) %||% list())
  x <- Filter(Negate(is.null), lapply(x, sframe_plan_record_bytes))
  if (length(x) < 2L) return(if (length(x)) x[[1]])
  pd <- lapply(x, function(b) sframe_check_plan_date(instrument, b))
  rank <- match(vapply(pd, `[[`, "", "status"), c("dated", "unrecognised", "other_plan", "invalid"))
  after <- vapply(pd, function(p) as.numeric(p$amendments_after), numeric(1))
  at <- vapply(pd, function(p) as.numeric(p$dated_at), numeric(1))
  x[[order(rank, after, at)[1]]]
}

# A receipt given as a path or as bytes.
sframe_receipt_bytes <- function(receipt) {
  if (is.raw(receipt)) return(receipt)
  if (!is.character(receipt) || length(receipt) != 1L || is.na(receipt) || !file.exists(receipt)) {
    rlang::abort("`receipt` is the path to a .tsr file or its bytes.", class = "sframe_error")
  }
  readBin(receipt, "raw", file.size(receipt))
}

# The registrations in 1 sentence each, for the head of a report. A receipt's
# sentence stands there already, as the plan's date.
sframe_report_registration_sentences <- function(instrument) {
  r <- sframe_plan_records(instrument)
  r$sentence[r$type == "registration"]
}

# 1 row for each record, for the Provenance table of both engines.
sframe_plan_record_rows <- function(instrument) {
  r <- sframe_plan_records(instrument)
  if (!nrow(r)) return(NULL)
  about <- ifelse(r$current, "This version's fingerprint.",
                  ifelse(is.na(r$amendments_after), "", "An earlier version's fingerprint."))
  data.frame(
    Field = paste0(ifelse(r$type == "receipt", "Dated receipt in the file", "Registration in the file"),
                   if (nrow(r) > 1L) paste0(" (", r$record, " of ", nrow(r), ")")),
    Value = trimws(paste0(r$sentence, " ", about, " ", r$fingerprint)),
    stringsAsFactors = FALSE)
}
