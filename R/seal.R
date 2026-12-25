# R/seal.R
#
# Sealing a survey: the 1 deliberate act that fixes its plan. A seal holds
# the version, the date from the researcher's own computer and the content
# hash. It sits outside the content hash, as amendments do, so sealing
# changes no content, and it travels in the .sframe file, so the file opens
# as sealed on any computer. Where the answers are stored is part of what is
# sealed: `study$storage`, inside the content hash. The web app address and
# the Google Sheet link are not: see R/collection.R.

# Where answers are stored, as a file holds it and as people read it.
sframe_storage_places <- c(
  google_sheet = "A Google Sheet",
  postgresql = "A PostgreSQL database",
  own_file = "A file on your computer",
  other = "Another service")
sframe_storage_fields <- c("place", "access", "retention")

sframe_storage_label <- function(place) {
  place <- as.character(place %||% "")[1]
  if (is.na(place) || !place %in% names(sframe_storage_places)) return("")
  unname(sframe_storage_places[[place]])
}

sframe_storage_problems <- function(storage) {
  if (is.null(storage)) return(character(0))
  if (!is.list(storage) || is.null(names(storage)) || !length(storage)) {
    return("`study$storage` must be a named list with place, access and retention.")
  }
  out <- character(0)
  extra <- setdiff(names(storage), sframe_storage_fields)
  if (length(extra)) {
    out <- c(out, sprintf("`study$storage` has unknown %s: %s. It holds place, access and retention.",
                          sframe_plural(length(extra), "field"), paste(extra, collapse = ", ")))
  }
  one <- function(x) is.character(x) && length(x) == 1 && !is.na(x) && nzchar(trimws(x))
  if (!is.null(storage$place) && !(one(storage$place) && storage$place %in% names(sframe_storage_places))) {
    out <- c(out, paste0("`study$storage$place` must be 1 of ",
                         paste0("\"", names(sframe_storage_places), "\"", collapse = ", "), "."))
  }
  for (f in c("access", "retention")) {
    if (!is.null(storage[[f]]) && !one(storage[[f]])) {
      out <- c(out, sprintf("`study$storage$%s` must be 1 text that is not blank.", f))
    }
  }
  out
}

sframe_seal_plain <- function(seal) {
  if (!is.list(seal) || !length(seal)) return(NULL)
  one <- function(v) { v <- as.character(unlist(v) %||% "")[1]; if (is.na(v)) "" else v }
  unname(lapply(seal, function(e) list(version = one(e$version), sealed_at = one(e$sealed_at),
                                       content_hash = one(e$content_hash))))
}

sframe_seal_problems <- function(instrument) {
  s <- instrument$seal
  if (is.null(s)) return(character(0))
  if (!is.list(s) || !length(s)) return("`seal` is present and empty. Drop it: a draft has no seal.")
  ok <- vapply(s, function(e) {
    is.list(e) && setequal(names(e), c("version", "sealed_at", "content_hash")) &&
      grepl("^[0-9a-f]{64}$", as.character(e$content_hash %||% "")[1]) &&
      grepl("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z$", as.character(e$sealed_at %||% "")[1])
  }, logical(1))
  if (all(ok)) character(0) else sprintf(
    "Seal %s does not hold a version, a time and a content hash.", paste(which(!ok), collapse = ", "))
}

# What the seals say of the instrument as it is now. `state` is "draft"
# (no seal), "sealed" (the content is the version sealed last), "amended"
# (each change since the seal is recorded) or "broken" (it changed with no
# amendment recorded).
sframe_seal_state <- function(instrument) {
  s <- instrument$seal %||% list()
  if (!length(s)) return(list(state = "draft"))
  last <- s[[length(s)]]
  out <- list(version = last$version, sealed_at = last$sealed_at, times = length(s))
  hash <- as.character(last$content_hash)
  current <- tryCatch(sframe_content_hash_candidates(instrument, hash), error = function(e) character(0))
  if (hash %in% current) return(c(list(state = "sealed"), out))
  am <- instrument$amendments %||% list()
  starts <- vapply(am, function(a) as.character(a$previous_hash %||% "")[1], character(1))
  at <- match(hash, starts)
  if (!is.na(at)) return(c(list(state = "amended", since = length(am) - at + 1L), out))
  c(list(state = "broken"), out)
}

sframe_seal_date <- function(at) {
  t <- suppressWarnings(as.POSIXct(as.character(at %||% "")[1], format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
  if (is.na(t)) return("a date it does not state")
  paste(as.integer(format(t, "%d")), format(t, "%B %Y"))
}

# 1 line for the plan document: Draft, or sealed as which version and when.
sframe_seal_sentence <- function(instrument) {
  s <- sframe_seal_state(instrument)
  if (identical(s$state, "draft")) {
    if (length(instrument$amendments %||% list())) return(NULL)
    return("Draft. This version is not sealed, so it may still change.")
  }
  first <- sprintf("Sealed as version %s on %s.", s$version, sframe_seal_date(s$sealed_at))
  switch(s$state,
    sealed = paste(first, "Nothing in the questions, scales or analysis plan has changed since."),
    amended = paste(first, sprintf("%d %s recorded since, listed under Amendments.", s$since,
                                   if (s$since == 1) "amendment is" else "amendments are")),
    broken = paste(first, "The content has changed since with no amendment recorded."))
}

# The seal checks write_sframe() applies, beside those of the amendment log.
sframe_check_seal_boundary <- function(instrument, origin = attr(instrument, "sframe_origin")) {
  abort <- function(msg) rlang::abort(msg, class = c("sframe_validation_error", "sframe_error"))
  loaded <- origin$seal %||% list()
  now <- sframe_seal_plain(instrument$seal) %||% list()
  if (length(now) < length(loaded) || !identical(now[seq_along(loaded)], loaded)) {
    abort(sprintf(paste0(
      "The seal read from '%s' has been removed or altered. A seal stays as it ",
      "was written. Write the questionnaire as a new instrument with ",
      "new_instrument = TRUE to start a new draft."), origin$path))
  }
  s <- sframe_seal_state(instrument)
  if (identical(s$state, "broken")) {
    abort(sprintf(paste0(
      "This survey was sealed as version %s on %s, and it has changed with no ",
      "amendment recorded. Record the change with amend_sframe(), or write it as ",
      "a new instrument with new_instrument = TRUE."), s$version, sframe_seal_date(s$sealed_at)))
  }
  invisible(TRUE)
}

#' Seal a survey
#'
#' Fixes this version of the questions, scales and analysis plan. Before the
#' seal a draft is edited, saved, exported and shared freely. After it, each
#' change to the content is recorded with [amend_sframe()].
#'
#' The seal is written into the `.sframe` file: the version, the date from
#' your own computer and the content hash. It needs no server, account or
#' internet connection. It shows which version was fixed and whether the
#' content changed since. It does not stop a person from sealing a different
#' copy: a copy sent to a supervisor, or a receipt from [sframe_date_plan()],
#' shows that.
#'
#' Where the answers are stored is part of what is sealed. The address of a
#' web app that receives them is not, so it can be added or changed later.
#'
#' @param instrument An instrument from [sframe_instrument()] or
#'   [read_sframe()].
#' @param storage Where the answers are stored: `"google_sheet"`,
#'   `"postgresql"`, `"own_file"` or `"other"`. Leave it `NULL` to keep what
#'   `instrument$study$storage` says.
#' @param access,retention Optional texts: who can see the answers, and how
#'   long they are kept.
#' @return The instrument with the seal added. Write it with [write_sframe()].
#'   An instrument already sealed with this content is returned as it is.
#' @family Design functions
#' @examples
#' study <- sframe_instrument(
#'   title = "Library visits",
#'   components = list(sframe_item("visits", "How often do you visit?", type = "text"))
#' )
#' sealed <- seal_sframe(study, storage = "own_file",
#'                       retention = "Deleted 1 year after the report.")
#' sealed$seal[[1]]$version
#' @export
seal_sframe <- function(instrument, storage = NULL, access = NULL, retention = NULL) {
  sframe_check_instrument(instrument)
  before <- sframe_seal_state(instrument)$state
  origin <- attr(instrument, "sframe_origin")
  as_read <- !is.null(origin$content_hash) &&
    origin$content_hash %in% sframe_content_hash_candidates(instrument, origin$content_hash)
  given <- list(place = storage, access = access, retention = retention)
  given <- Filter(function(v) length(v) == 1 && !is.na(v) && nzchar(trimws(v)), given)
  old <- instrument$study$storage %||% list()
  new <- old
  for (f in names(given)) new[[f]] <- trimws(as.character(given[[f]]))
  new <- new[intersect(sframe_storage_fields, names(new))]
  changes <- length(given) > 0 && !identical(new, old[intersect(sframe_storage_fields, names(old))])
  if (changes) {
    if (before != "draft" || length(instrument$amendments %||% list())) {
      rlang::abort(paste0(
        "This survey is already sealed or amended, so a change to where the answers ",
        "are stored is an amendment. Record it with amend_sframe() first."),
        class = c("sframe_validation_error", "sframe_error"))
    }
    if (is.null(instrument$study)) instrument$study <- list()
    instrument$study$storage <- new
  }
  verified <- as_sframe(validate_sframe(instrument, strict = TRUE))
  # Sealing a draft as read declares its storage with it, so the added
  # storage is no unrecorded change. Any other change since reading still is.
  attr(verified, "sframe_origin") <- if (!(changes && as_read)) origin
  sframe_check_amendment_boundary(verified)
  if (identical(sframe_seal_state(verified)$state, "sealed")) return(verified)
  verified$seal <- c(sframe_seal_plain(verified$seal) %||% list(), list(list(
    version = as.character(verified$meta$version %||% ""),
    sealed_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    content_hash = sframe_content_hash(verified))))
  sframe_next_stage(
    paste0("Sealed ", sframe_stage_title(verified), " as version ", verified$meta$version, "."),
    "write_sframe() to keep it, then collect responses.")
  verified
}
