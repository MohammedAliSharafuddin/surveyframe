# R/collection.R
#
# Where a survey's answers are sent: the web app address, with the date it was
# added or changed. It says how the survey is run and nothing about what is
# asked or planned, so it stays out of the content hash, as amendments and
# references do, and a new address needs no amendment. The link to the Google
# Sheet itself is never written here: SurveyStudio keeps it on the
# researcher's own computer.
#
# A file holds `collection` only once an address was given, so every older file
# keeps its hash. The older `render$google_sheets_endpoint`, set in the
# standalone builder, is still read and still part of the content.

sframe_collection_plain <- function(x) {
  if (!is.list(x) || !length(x)) return(NULL)
  one <- function(v) { v <- as.character(v %||% "")[1]; if (is.na(v)) "" else trimws(v) }
  url <- one(x$endpoint)
  log <- unname(lapply(x$changes %||% list(), function(e) list(at = one(e$at), endpoint = one(e$endpoint))))
  if (!nzchar(url) && !length(log)) return(NULL)
  out <- list()
  if (nzchar(url)) out$endpoint <- url
  if (length(log)) out$changes <- log
  out
}

# The address answers go to: the dated one, or the older render field.
sframe_collection_endpoint <- function(instrument) {
  url <- instrument$collection$endpoint %||% instrument$render$google_sheets_endpoint %||% ""
  as.character(url)[1]
}

# Sets the address and records when. An address already set adds nothing.
sframe_set_collection_endpoint <- function(instrument, url,
                                           at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")) {
  url <- trimws(as.character(url %||% "")[1])
  now <- instrument$collection %||% list()
  if (identical(url, as.character(now$endpoint %||% "")[1])) return(instrument)
  now$endpoint <- if (nzchar(url)) url
  now$changes <- c(now$changes %||% list(), list(list(at = at, endpoint = url)))
  instrument$collection <- sframe_collection_plain(now)
  instrument
}

sframe_collection_problems <- function(instrument) {
  x <- instrument$collection
  if (is.null(x)) return(character(0))
  if (!is.list(x)) return("`collection` must hold the web app address and its changes.")
  url <- x$endpoint
  if (!is.null(url) && !(is.character(url) && length(url) == 1 && grepl("^https?://\\S+$", url))) {
    return("`collection$endpoint` must be 1 web address that starts with https://.")
  }
  character(0)
}


# What SurveyStudio remembers about 1 study's Host and Collect screens, kept
# on the researcher's own computer and never in the .sframe file: the Google
# Sheet link, the Host test that passed (address, date and the columns it
# sent), the link shared with respondents and the time of the last download.
# In the browser version it stays in the browser's own storage. In R it goes
# beside the interpretations, under the same rules: see
# R/studio_interp_store.R.

# A study is known by when it was created, which an edit of its title leaves
# alone, or by its title when it has no creation time.
sframe_collect_key <- function(instrument) {
  if (is.null(instrument)) return("")
  one <- function(v) { v <- as.character(v %||% "")[1]; if (is.na(v)) "" else v }
  id <- one(instrument$meta$created_at)
  if (!nzchar(id)) id <- one(instrument$meta$title)
  if (!nzchar(id)) return("")
  substr(sframe_sha256_text(paste0("collect\n", id)), 1L, 16L)
}

sframe_collect_store_path <- function(key) {
  dir <- if (sframe_in_webr()) NULL else sframe_interp_store_dir()
  if (is.null(dir) || !nzchar(key)) return(NULL)
  file.path(dir, paste0(key, ".json"))
}

sframe_collect_store_read <- function(key) {
  path <- sframe_collect_store_path(key)
  if (is.null(path) || !file.exists(path)) return(list())
  x <- tryCatch(jsonlite::fromJSON(path, simplifyVector = FALSE), error = function(e) list())
  if (!is.list(x)) return(list())
  if (!is.null(x$test$columns)) x$test$columns <- as.character(unlist(x$test$columns))
  x
}

sframe_collect_store_write <- function(key, x) {
  path <- sframe_collect_store_path(key)
  if (is.null(path)) return(FALSE)
  if (!length(x)) { if (file.exists(path)) unlink(path); return(TRUE) }
  if (!is.null(x$test$columns)) x$test$columns <- I(as.character(x$test$columns))
  tryCatch({
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    writeLines(enc2utf8(as.character(jsonlite::toJSON(x, auto_unbox = TRUE, pretty = TRUE))),
               path, useBytes = TRUE)
    TRUE
  }, error = function(e) FALSE)
}

# The address of a sheet as a link to open, or NULL when the text is no
# Google Sheet address. A bare sheet ID counts, as read_sheet_responses()
# takes one.
sframe_sheet_link <- function(x) {
  x <- trimws(as.character(x %||% "")[1])
  if (is.na(x)) return(NULL)
  if (grepl("^https://docs\\.google\\.com/spreadsheets/\\S+$", x)) return(x)
  if (grepl("^[A-Za-z0-9_-]{25,}$", x)) return(paste0("https://docs.google.com/spreadsheets/d/", x, "/edit"))
  NULL
}
