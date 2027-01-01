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

# The hashes under which `instrument` counts as written: its content's own,
# the forms read_sframe() accepts for the same content, and the hash of what
# lies outside the content.
sframe_studio_written_hashes <- function(instrument) {
  if (!inherits(instrument, "sframe")) return(character(0))
  c(tryCatch(sframe_content_hash_candidates(instrument),
             error = function(e) sframe_content_hash(instrument)),
    sframe_studio_rest_hash(instrument))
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

# What a copy adds to the content: the parts left out of the content hash.
# With it, Studio knows that a reference, an amendment or the web app
# address is in no file yet, though the questions are the same.
sframe_studio_rest_hash <- function(instrument) {
  p <- tryCatch(sframe_serialization_payload(instrument), error = function(e) NULL)
  if (is.null(p)) return("")
  rest <- p[intersect(c("references", "amendments", "collection", "seal", "plan_records"), names(p))]
  rest <- c(rest, p$meta[intersect(c("reviews", "pilots"), names(p$meta))])
  paste0("rest:", if (length(rest)) sframe_sha256_json(sframe_hash_json(rest, canonical = TRUE)) else "none")
}

# The name of a downloaded copy: the title, the version, Draft, Fixed,
# Sealed or Amended, and the day and time to the second, so 2 copies never
# look alike.
sframe_studio_copy_filename <- function(instrument, state = "draft", at = "") {
  part <- c(sframe_safe_filename(instrument$meta$title %||% "survey"),
            paste0("v", sframe_safe_filename(instrument$meta$version %||% "0.1.0")), state, at)
  paste0(paste(part[nzchar(part)], collapse = "_"), ".sframe")
}

# A stored time in the user's own time zone. `offset` is the browser's
# getTimezoneOffset(), in minutes behind UTC. Today reads as the time alone.
sframe_studio_when <- function(at, offset = 0, now = Sys.time()) {
  at <- suppressWarnings(as.POSIXct(as.character(at %||% "")[1], format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
  if (is.na(at)) return("")
  offset <- suppressWarnings(as.numeric(offset %||% 0)[1])
  if (is.na(offset)) offset <- 0
  local <- at - offset * 60
  today <- format(now - offset * 60, "%Y-%m-%d", tz = "UTC")
  time <- format(local, "%H:%M", tz = "UTC")
  if (identical(format(local, "%Y-%m-%d", tz = "UTC"), today)) return(paste("today at", time))
  paste(as.integer(format(local, "%d", tz = "UTC")), format(local, "%B %Y", tz = "UTC"), "at", time)
}

# The message when the browser version opens saved work again: which
# questionnaire it is, when it last changed and when a copy was downloaded.
sframe_studio_return_message <- function(title, work = list(), offset = 0, now = Sys.time()) {
  title <- as.character(title %||% "")[1]
  changed <- sframe_studio_when(work$changed_at, offset, now)
  copied <- sframe_studio_when(work$file_at, offset, now)
  paste0(
    "Your saved work from your last visit is open again",
    if (nzchar(title)) paste0(": ", title), ".",
    if (nzchar(changed)) paste0(" Last changed ", changed, "."),
    if (nzchar(copied)) paste0(" Last copy downloaded ", copied, ".")
    else if (nzchar(changed)) " No copy has been downloaded yet.")
}

# Whether the plan is a draft or fixed, for the badge beside the title and
# the line on Open Questionnaire that says why.
sframe_studio_plan_state <- function(locked, responses = FALSE, amended = FALSE, seal = NULL) {
  if (!is.null(seal) && seal$state %in% c("amended", "broken")) {
    recorded <- identical(seal$state, "amended")
    return(list(id = if (recorded) "amended" else "changed",
                label = if (recorded) "Amended" else "Changed since the seal",
                text = sprintf("Sealed as version %s on %s, and %s since. Seal this version when it is ready.",
                               seal$version, sframe_seal_date(seal$sealed_at),
                               if (recorded) "amended" else "changed with no amendment recorded")))
  }
  if (!is.null(seal) && !identical(seal$state, "draft")) {
    return(list(id = "sealed", label = "Sealed",
                text = sprintf("Sealed as version %s on %s: changes are recorded as amendments.",
                               seal$version, sframe_seal_date(seal$sealed_at))))
  }
  if (!isTRUE(locked)) {
    return(list(id = "draft", label = "Draft",
                text = "Draft: edit freely. A change needs no amendment."))
  }
  list(id = "fixed", label = "Plan fixed",
       text = paste0("Plan fixed: changes are recorded as amendments, because ",
                     if (isTRUE(responses)) "responses are loaded"
                     else if (isTRUE(amended)) "this file already holds an amendment"
                     else "the plan was exported", "."))
}

# What differs between the open questionnaire and a file about to take its
# place, 1 plain sentence each, the questions first.
sframe_studio_changes <- function(before, after) {
  b <- sframe_serialization_payload(before)
  a <- sframe_serialization_payload(after)
  one <- function(x) { x <- as.character(unlist(x) %||% "")[1]; if (is.na(x)) "" else x }
  cut <- function(x) if (nchar(x) > 90) paste0(substr(x, 1, 87), " (shortened)") else x
  by_id <- function(l) stats::setNames(l %||% list(), vapply(l %||% list(), function(x) one(x$id), character(1)))
  out <- character(0)
  if (!identical(one(b$meta$title), one(a$meta$title))) {
    out <- c(out, sprintf("The title is now \"%s\".", cut(one(a$meta$title))))
  }
  was <- by_id(b$items); now <- by_id(a$items)
  for (id in names(sframe_component_changes(b$items, a$items))) {
    out <- c(out, if (is.null(now[[id]])) sprintf("Question %s is removed: \"%s\".", id, cut(one(was[[id]]$label)))
      else if (is.null(was[[id]])) sprintf("Question %s is new: \"%s\".", id, cut(one(now[[id]]$label)))
      else if (!identical(one(was[[id]]$label), one(now[[id]]$label)))
        sprintf("Question %s now reads \"%s\". It read \"%s\".", id, cut(one(now[[id]]$label)), cut(one(was[[id]]$label)))
      else sprintf("Question %s has other settings.", id))
  }
  if (setequal(names(was), names(now)) && !identical(names(was), names(now))) {
    out <- c(out, "The questions are in another order.")
  }
  parts <- c(choices = "Answer option set", scales = "Scale", checks = "Attention check",
             analysis_plan = "Research question", models = "Model", references = "Reference")
  word <- c(added = "is new", removed = "is removed", changed = "has changed")
  for (p in names(parts)) {
    d <- sframe_component_changes(b[[p]], a[[p]])
    for (id in names(d)) out <- c(out, sprintf("%s %s %s.", parts[[p]], id, word[[d[[id]]]]))
  }
  rest <- setdiff(union(names(b), names(a)), c("hash", "sframe_format", "items", names(parts)))
  if (identical(b$meta[setdiff(names(b$meta), "title")], a$meta[setdiff(names(a$meta), "title")])) rest <- setdiff(rest, "meta")
  rest <- Filter(function(k) !identical(b[[k]], a[[k]]), rest)
  words <- c(sframe_amendment_field_words, amendments = "amendment record",
             collection = "web app address", seal = "seal",
             plan_records = "receipts and registrations")
  if (length(rest)) {
    out <- c(out, paste0("Also changed: ", sframe_and_list(unique(unname(ifelse(
      rest %in% names(words), words[rest], gsub("_", " ", rest))))), "."))
  }
  out
}
