# R/studio_save.R
#
# Writing the open questionnaire to disk from SurveyStudio. Save to Studio
# writes `<title>.sframe` into the folder SurveyStudio was launched from and
# reads it back, so the file is what the session holds.

# A file name made from a questionnaire title. Only characters that are
# unsafe in file names on Windows, macOS or Linux are replaced, so the name
# stays readable: / \ : * ? " < > | and control characters become "_".
# Spaces and dots at either end are trimmed, and an empty result falls back
# to "survey".
sframe_safe_filename <- function(title) {
  x <- as.character(title %||% "")[1]
  if (is.na(x)) x <- ""
  x <- gsub("[/\\\\:*?\"<>|\\x00-\\x1f\\x7f]", "_", x, perl = TRUE)
  x <- gsub("^[ .]+|[ .]+$", "", x, perl = TRUE)
  if (!nzchar(x)) x <- "survey"
  x
}

# The file name SurveyStudio gives a questionnaire's .sframe: its title.
sframe_studio_sframe_filename <- function(instrument) {
  paste0(sframe_safe_filename(instrument$meta$title %||% "survey"), ".sframe")
}

# Whether SurveyStudio can write files into `dir`: a folder that exists and
# takes writes, outside webR.
sframe_studio_can_write <- function(dir) {
  if (sframe_in_webr() || is.null(dir) || !nzchar(dir %||% "")) return(FALSE)
  isTRUE(dir.exists(dir)) && isTRUE(file.access(dir, 2) == 0)
}

# Where a save of `instrument` goes in `dir`. The file this session last
# wrote for the open questionnaire is replaced. Any other file of the same
# name keeps its content, and the save takes the first free numbered name,
# `<title> (2).sframe`, `<title> (3).sframe` and so on.
sframe_studio_save_target <- function(dir, instrument, previous = NULL) {
  name <- sframe_studio_sframe_filename(instrument)
  stem <- sub("\\.sframe$", "", name)
  same <- function(p) {
    !is.null(previous) &&
      identical(normalizePath(p, mustWork = FALSE),
                normalizePath(previous, mustWork = FALSE))
  }
  path <- file.path(dir, name)
  k <- 1L
  while (file.exists(path) && !same(path)) {
    k <- k + 1L
    path <- file.path(dir, paste0(stem, " (", k, ").sframe"))
  }
  path
}

# The instrument prepared for writing. A questionnaire that is still a
# draft (no plan exported and no responses loaded) saves freely: it is
# written with no load record, so a change since the last write needs no
# amendment. A locked questionnaire is written as it is, and
# write_sframe() checks its amendment log.
sframe_studio_writable <- function(instrument, locked) {
  if (!isTRUE(locked) && length(instrument$amendments %||% list()) == 0) {
    attr(instrument, "sframe_origin") <- NULL
  }
  instrument
}

# Writes `instrument` into `dir` and reads it back. Returns a list with
# `path` and `instrument` (as read back) after a write, or `path = NULL`
# and `reason` when nothing was written: under webR, when `dir` takes no
# writes, or when write_sframe() refuses the questionnaire.
sframe_studio_write <- function(instrument, dir, previous = NULL, locked = FALSE) {
  if (!sframe_studio_can_write(dir)) {
    return(list(path = NULL, instrument = instrument,
                reason = if (sframe_in_webr()) "webr" else "folder"))
  }
  path <- sframe_studio_save_target(dir, instrument, previous)
  out <- tryCatch({
    suppressMessages(write_sframe(sframe_studio_writable(instrument, locked),
                                  path, overwrite = TRUE))
    back <- suppressWarnings(read_sframe(path), classes = "sframe_amendment_warning")
    list(path = normalizePath(path, mustWork = FALSE), instrument = back, reason = NULL)
  }, error = function(e) {
    list(path = NULL, instrument = instrument, reason = conditionMessage(e))
  })
  out
}

# The content hashes under which `instrument` counts as written: its own
# and the forms read_sframe() accepts for the same content.
sframe_studio_written_hashes <- function(instrument) {
  if (!inherits(instrument, "sframe")) return(character(0))
  tryCatch(sframe_content_hash_candidates(instrument),
           error = function(e) sframe_content_hash(instrument))
}

# The badge on the Open Questionnaire screen: where the open questionnaire
# came from. `verification` is "r", "restored", "file", "design", NULL or
# the message of a failed check, and `demo` names an open demo. A demo
# opened from the start screen or from launch_studio(demo = ) is named,
# since it did not come from the researcher's R session. "restored" is the
# browser version's saved work from an earlier visit. Returns NULL where
# Studio shows the no-file or failed-check wording instead.
sframe_studio_open_label <- function(verification, demo = NULL) {
  if (is.null(verification)) return(NULL)
  if (identical(verification, "r") && length(demo) == 1L && nzchar(demo)) {
    return(list(state = "wait", text = paste0("Demo: ", demo)))
  }
  switch(verification,
    r = list(state = "wait", text = "Loaded from R"),
    restored = list(state = "wait", text = "Saved work from your last visit"),
    file = list(state = "ok", text = "File checked: hash verified"),
    design = list(state = "ok", text = "Saved from Design: hash verified"),
    NULL)
}
