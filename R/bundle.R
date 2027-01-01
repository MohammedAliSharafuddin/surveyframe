# R/bundle.R

# A study bundle: 1 folder with the questionnaire, the responses, the results
# record, the report, any extra files and the AI log, and a manifest,
# bundle.json, that chains their hashes in that fixed order. Each step hashes
# the previous step's hash with the next file's sha256, starting from the
# sha256 of "sframe-manifest-genesis", so the last hash, the root, changes
# when any file changes and says in which order they were joined.
# verify_bundle() recomputes each file's sha256 and the chain, and names the
# file that differs.

.sframe_bundle_genesis <- "sframe-manifest-genesis"
.sframe_bundle_order <- c("instrument", "responses", "results", "report", "extras", "ai_log")

sframe_bundle_step <- function(prev, hash) {
  sframe_sha256_text(paste0(prev, hash))
}

sframe_bundle_chain <- function(hashes) {
  chain <- character(length(hashes))
  prev <- sframe_sha256_text(.sframe_bundle_genesis)
  for (i in seq_along(hashes)) {
    prev <- sframe_bundle_step(prev, hashes[[i]])
    chain[i] <- prev
  }
  chain
}

# The text a signature covers: the root, the surveyframe version and the time,
# on 3 lines.
sframe_bundle_signed_text <- function(root, version, time) {
  paste0("root: ", root, "\nsurveyframe: ", version, "\nsigned_at: ", time)
}

sframe_bundle_key <- function(key, private = TRUE) {
  if (is.null(key)) return(NULL)
  if (is.character(key) && length(key) == 1) {
    pem <- if (file.exists(key)) key else if (grepl("-----BEGIN", key, fixed = TRUE)) textConnection(key) else NULL
    key <- if (is.null(pem)) NULL else tryCatch(
      if (private) openssl::read_key(pem) else openssl::read_pubkey(pem), error = function(e) NULL)
  }
  ok <- if (private) inherits(key, "key") && inherits(key, "ed25519") else inherits(key, "pubkey") && inherits(key, "ed25519")
  if (!ok) {
    sframe_abort_validation(paste0(
      if (private) "`key` must be an Ed25519 private key" else "`public_key` must be an Ed25519 public key",
      ", as openssl::ed25519_keygen() makes, or the path to one in PEM form."))
  }
  key
}

# The questionnaire's receipts and registrations as the manifest lists them:
# what each says, the fingerprint it names, whether that is the version in
# the bundle and how many amendments came after it. The receipt itself stays
# in the questionnaire.
sframe_bundle_plan_records <- function(instrument) {
  r <- sframe_plan_records(instrument)
  lapply(seq_len(nrow(r)), function(i) {
    out <- list(type = r$type[i], date = r$date[i], source = r$source[i])
    if (!is.na(r$link[i]) && nzchar(r$link[i])) out$link <- r$link[i]
    c(out, list(status = if (r$type[i] == "registration") "stated by the researcher" else r$status[i],
                fingerprint = r$fingerprint[i], current = r$current[i],
                amendments_after = r$amendments_after[i]))
  })
}

sframe_bundle_copy <- function(from, to) {
  if (!file.exists(from)) sframe_abort_validation(paste0("The file '", from, "' does not exist."))
  ok <- file.copy(from, to, overwrite = TRUE)
  if (!isTRUE(ok)) sframe_abort_validation(paste0("The file '", from, "' could not be copied into the bundle."))
  to
}

#' Make a study bundle that a reader can verify
#'
#' Writes 1 folder holding the questionnaire, the responses, the results
#' record, the report, any extra files and the AI log, with a manifest,
#' `bundle.json`, that records each file's sha256 and chains them in that
#' fixed order. Each step of the chain hashes the previous step with the
#' next file, from the sha256 of `"sframe-manifest-genesis"`, so the last
#' hash, the root, changes when any file changes. [verify_bundle()] checks a
#' bundle and names any file that differs.
#'
#' The responses are recorded twice: the sha256 of the file as exported, and
#' the hash of the data as R holds them, which [render_report()]'s manifest
#' also gives. Only these overall hashes are recorded. A hash of each row is
#' never written, since answers to a survey are easy to guess from a hash.
#' A bundle holds the response file itself, so share it as you would share
#' the data.
#'
#' A dated receipt or a registration kept in the questionnaire with
#' [sframe_add_receipt()] or [sframe_add_registration()] is listed in the
#' manifest beside it, with the fingerprint it names and the amendments made
#' after it. A registration is labelled as stated by the researcher.
#'
#' With `key`, the bundle is signed with Ed25519 through openssl: the
#' signature covers the root, the surveyframe version and the time, and the
#' public key is stored beside it. A signature shows which key signed the
#' bundle. It does not show that the data are genuine, or when they were
#' collected.
#'
#' @param path The folder to create. It must not exist, or be empty.
#' @param instrument An `sframe` instrument, written as `instrument.sframe`,
#'   or the path to a `.sframe` file, copied unchanged.
#' @param responses The path to the response file as exported, copied
#'   unchanged, or a data frame, written as `responses.csv`. A data frame
#'   returned by [read_responses()] from a file names that file, and the
#'   file is copied.
#' @param results Optional. The results of [run_analysis_plan()], written as
#'   the results record `results.json`, or the path to a results record that
#'   [render_report()] wrote.
#' @param report Optional. The path to a report file.
#' @param extras Optional. A character vector of paths to other files, such
#'   as a codebook or a data dictionary, copied into `extras/`.
#' @param ai_log Optional. An [sframe_ai_log()] record, written as
#'   `ai_log.json`.
#' @param key Optional. An Ed25519 private key from
#'   [openssl::ed25519_keygen()], or the path to one in PEM form, to sign the
#'   bundle with.
#' @param seed The seed the results were computed with, recorded in the
#'   results record. Defaults to the seed [run_analysis_plan()] uses.
#' @param new_instrument Passed to [write_sframe()]. `TRUE` declares an
#'   instrument changed since it was read as a new instrument, so it is
#'   bundled with no amendment recorded.
#' @return The bundle's manifest, invisibly, as an `sframe_bundle` object.
#' @export
#' @family Provenance functions
#' @seealso [verify_bundle()]
#' @examples
#' d <- sframe_demo("two_group")
#' res <- run_analysis_plan(d$responses, d$instrument)
#' dir <- file.path(tempdir(), "two_group_bundle")
#' b <- sframe_bundle(dir, d$instrument, d$responses, results = res)
#' b
#' verify_bundle(dir)
sframe_bundle <- function(path, instrument, responses, results = NULL, report = NULL,
                          extras = character(0), ai_log = NULL, key = NULL, seed = NULL,
                          new_instrument = FALSE) {
  if (!is.character(path) || length(path) != 1 || !nzchar(path)) {
    sframe_abort_validation("`path` must be 1 folder path.")
  }
  if (dir.exists(path) && length(list.files(path, all.files = TRUE, no.. = TRUE))) {
    sframe_abort_validation(paste0("The folder '", path, "' already holds files. Give a new or empty folder."))
  }
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
  key <- sframe_bundle_key(key, private = TRUE)
  comps <- list()
  add <- function(component, file, ...) {
    comps[[length(comps) + 1]] <<- c(list(component = component, file = file,
                                          sha256 = sframe_sha256_file(file.path(path, file))),
                                     list(...))
  }

  # The questionnaire.
  inst_obj <- instrument
  if (is.character(instrument) && length(instrument) == 1) {
    sframe_bundle_copy(instrument, file.path(path, "instrument.sframe"))
    inst_obj <- read_sframe(file.path(path, "instrument.sframe"))
  } else {
    sframe_check_instrument(instrument)
    write_sframe(instrument, file.path(path, "instrument.sframe"), new_instrument = new_instrument)
  }
  instrument_fields <- list("instrument", "instrument.sframe", content_hash = sframe_hex(sframe_hash_value(inst_obj)),
                            version = as.character(inst_obj$meta$version %||% ""))
  # What the questionnaire says of its own dating and registration, so a
  # reader of the manifest sees it. Only when it holds any.
  records <- sframe_bundle_plan_records(inst_obj)
  if (length(records)) instrument_fields$plan_records <- records
  do.call(add, instrument_fields)

  # The responses: the file as exported, and the data as R holds them.
  data_hash <- NA_character_
  export <- NULL
  if (is.character(responses) && length(responses) == 1) {
    ext <- tolower(tools::file_ext(responses))
    file <- paste0("responses", if (nzchar(ext)) paste0(".", ext) else "")
    sframe_bundle_copy(responses, file.path(path, file))
    export <- list(file = basename(responses), sha256 = sframe_sha256_file(responses))
  } else if (is.data.frame(responses)) {
    data_hash <- sframe_responses_sha256(responses)
    # read_responses() keeps the name and sha256 of the file it read.
    src <- attr(responses, "sframe_source_file")
    if (is.list(src) && length(src$sha256) == 1) {
      export <- list(file = as.character(src$file %||% ""), sha256 = src$sha256)
    }
    file <- "responses.csv"
    utils::write.csv(as.data.frame(sframe_unscreened(responses)), file.path(path, file),
                     row.names = FALSE, na = "", fileEncoding = "UTF-8")
  } else {
    sframe_abort_validation("`responses` must be a data frame or the path to the exported response file.")
  }
  add("responses", file, data_sha256 = data_hash,
      export_file = export$file %||% NA_character_, export_sha256 = export$sha256 %||% NA_character_)

  # The results record.
  if (!is.null(results)) {
    if (is.character(results) && length(results) == 1) {
      sframe_bundle_copy(results, file.path(path, "results.json"))
    } else {
      seed <- seed %||% sframe_report_seed(if (is.data.frame(responses)) responses, inst_obj, TRUE)
      json <- sframe_results_record_json(results, inst_obj, seed,
                                         data = if (is.data.frame(responses)) responses)
      sframe_write_text(json, file.path(path, "results.json"))
    }
    add("results", "results.json")
  }
  if (!is.null(report)) {
    file <- paste0("report.", tolower(tools::file_ext(report)))
    sframe_bundle_copy(report, file.path(path, file))
    add("report", file)
  }
  extras <- as.character(extras %||% character(0))
  if (length(extras)) {
    dir.create(file.path(path, "extras"), showWarnings = FALSE)
    for (f in sort(basename(extras))) {
      src <- extras[basename(extras) == f][1]
      sframe_bundle_copy(src, file.path(path, "extras", f))
      add("extras", file.path("extras", f))
    }
  }
  if (!is.null(ai_log)) {
    if (!inherits(ai_log, "sframe_ai_log")) sframe_abort_validation("`ai_log` must come from sframe_ai_log().")
    sframe_write_text(sframe_ai_log_json(ai_log), file.path(path, "ai_log.json"))
    add("ai_log", "ai_log.json", entries = nrow(ai_log$entries))
  }

  # A review or pilot record among the extras whose copy inside the
  # questionnaire says something else. Both stay as they are.
  conflicts <- sframe_record_conflicts(extras, inst_obj)
  if (length(conflicts)) {
    rlang::warn(vapply(conflicts, sframe_record_conflict_sentence, "", folder = "extras/"),
                class = c("sframe_record_conflict", "sframe_warning"))
  }

  hashes <- vapply(comps, function(x) x$sha256, character(1))
  chain <- sframe_bundle_chain(hashes)
  for (i in seq_along(comps)) comps[[i]]$chain <- chain[i]
  version <- as.character(utils::packageVersion("surveyframe"))
  time <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  manifest <- list(
    bundle = "surveyframe study bundle",
    bundle_version = 1L,
    algorithm = "chain-v1",
    genesis = .sframe_bundle_genesis,
    created_at = time,
    surveyframe = version,
    order = .sframe_bundle_order,
    components = comps,
    root = utils::tail(chain, 1)
  )
  if (length(conflicts)) manifest$record_conflicts <- lapply(conflicts, function(x) { x$differs_in <- I(x$differs_in); x })
  if (!is.null(key)) {
    text <- sframe_bundle_signed_text(manifest$root, version, time)
    sig <- openssl::ed25519_sign(charToRaw(text), key)
    manifest$signature <- list(
      algorithm = "Ed25519",
      signed = text,
      value = openssl::base64_encode(sig),
      public_key = openssl::write_pem(key$pubkey))
  }
  writeLines(jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE, null = "null",
                              na = "null", digits = NA),
             file.path(path, "bundle.json"), useBytes = TRUE)
  invisible(structure(manifest, class = "sframe_bundle", path = normalizePath(path)))
}

#' @export
print.sframe_bundle <- function(x, ...) {
  cat("surveyframe study bundle in ", attr(x, "path") %||% "", "\n", sep = "")
  for (cp in x$components) {
    cat(sprintf("  %-10s %s  %s\n", cp$component, substr(cp$sha256, 1, 12), cp$file))
    for (r in cp$plan_records) {
      cat(sprintf("    %s %s, %s, %s%s\n", if (r$type == "receipt") "Receipt" else "Registration",
                  r$source %||% "", r$date %||% "no date", r$status,
                  if (isTRUE(r$current)) "" else if (is.null(r$amendments_after) || is.na(r$amendments_after)) ", for another version" else
                    sprintf(", %d %s after it", r$amendments_after, if (r$amendments_after == 1L) "amendment" else "amendments")))
    }
  }
  for (r in x$record_conflicts) cat("  ", sframe_record_conflict_sentence(r, "extras/"), "\n", sep = "")
  cat("  Root: ", x$root, "\n", sep = "")
  cat("  ", if (is.null(x$signature)) "Not signed" else "Signed with an Ed25519 key", "\n", sep = "")
  invisible(x)
}

#' Check a study bundle
#'
#' Recomputes the sha256 of every file a bundle's manifest lists and the
#' chain that joins them, and checks the signature where there is one.
#' A file that differs, or is missing, is named. With `public_key`, the
#' signature must also have been made with that key, so a bundle that was
#' rebuilt and signed with another key fails.
#'
#' A signature shows which key signed the bundle. It does not show that
#' the data are genuine, or when they were collected.
#'
#' @param path The bundle's folder, as [sframe_bundle()] wrote it.
#' @param public_key Optional. The Ed25519 public key the bundle should have
#'   been signed with, as an openssl key or the path to a PEM file.
#' @param strict When `TRUE`, stops with the names of the files that differ.
#'   Defaults to `FALSE`, which returns the check.
#' @return An `sframe_bundle_check` object: `$valid`, `$files` (1 row per
#'   file with its expected and actual sha256 and whether it matches),
#'   `$chain` (whether the chain and root match), `$signature` (`"valid"`,
#'   `"not signed"`, `"invalid"` or `"another key"`) and `$record_conflicts`
#'   (each review or pilot record file whose copy inside the questionnaire
#'   says something else). A record conflict leaves `$valid` as it is, since
#'   every file can still match the manifest.
#' @export
#' @family Provenance functions
#' @seealso [sframe_bundle()]
#' @examples
#' d <- sframe_demo("two_group")
#' dir <- file.path(tempdir(), "two_group_check")
#' sframe_bundle(dir, d$instrument, d$responses)
#' verify_bundle(dir)
verify_bundle <- function(path, public_key = NULL, strict = FALSE) {
  mf <- file.path(path, "bundle.json")
  if (!file.exists(mf)) sframe_abort_validation(paste0("No bundle.json in '", path, "', so this is no surveyframe bundle."))
  m <- jsonlite::fromJSON(mf, simplifyVector = FALSE)
  if (!identical(m$algorithm, "chain-v1")) {
    sframe_abort_validation(paste0("This bundle uses the chain '", m$algorithm, "', which this version of surveyframe cannot check."))
  }
  comps <- m$components %||% list()
  rows <- lapply(comps, function(cp) {
    f <- file.path(path, cp$file)
    actual <- if (file.exists(f)) sframe_sha256_file(f) else NA_character_
    data.frame(component = cp$component, file = cp$file, expected = cp$sha256, actual = actual,
               status = if (is.na(actual)) "missing" else if (identical(actual, cp$sha256)) "pass" else "fail",
               stringsAsFactors = FALSE)
  })
  files <- if (length(rows)) do.call(rbind, rows) else
    data.frame(component = character(0), file = character(0), expected = character(0),
               actual = character(0), status = character(0))
  # A file in the folder that the manifest does not list.
  present <- list.files(path, recursive = TRUE, all.files = FALSE)
  unlisted <- setdiff(present, c("bundle.json", files$file))
  chain_expected <- sframe_bundle_chain(files$expected)
  chain_ok <- identical(chain_expected, vapply(comps, function(cp) cp$chain %||% "", character(1))) &&
    identical(utils::tail(chain_expected, 1), m$root)
  sig <- m$signature
  signature <- "not signed"
  if (!is.null(sig)) {
    embedded <- tryCatch(openssl::read_pubkey(sig$public_key), error = function(e) NULL)
    text_ok <- identical(sig$signed, sframe_bundle_signed_text(m$root, m$surveyframe, m$created_at))
    sig_raw <- tryCatch(openssl::base64_decode(sig$value), error = function(e) NULL)
    good <- !is.null(embedded) && !is.null(sig_raw) && text_ok &&
      isTRUE(tryCatch(openssl::ed25519_verify(charToRaw(sig$signed), sig_raw, embedded), error = function(e) FALSE))
    signature <- if (good) "valid" else "invalid"
    if (good && !is.null(public_key)) {
      pk <- sframe_bundle_key(public_key, private = FALSE)
      same <- isTRUE(tryCatch(openssl::ed25519_verify(charToRaw(sig$signed), sig_raw, pk), error = function(e) FALSE))
      if (!same) signature <- "another key"
    }
  } else if (!is.null(public_key)) {
    signature <- "not signed"
  }
  sig_ok <- signature == "valid" || (signature == "not signed" && is.null(public_key))
  valid <- all(files$status == "pass") && chain_ok && sig_ok && !length(unlisted)
  # Each file can match the manifest while 2 copies of 1 record disagree, so
  # this is read from the files and said beside the verdict.
  inst_file <- file.path(path, "instrument.sframe")
  records <- tryCatch(sframe_record_conflicts(file.path(path, files$file[files$component == "extras"]),
                                              suppressWarnings(suppressMessages(read_sframe(inst_file)))),
                      error = function(e) list())
  out <- structure(list(valid = valid, record_conflicts = records, files = files, unlisted = unlisted, chain = chain_ok, key_given = !is.null(public_key),
                        root = m$root, signature = signature, created_at = m$created_at,
                        surveyframe = m$surveyframe, path = normalizePath(path)),
                   class = "sframe_bundle_check")
  if (strict && !valid) {
    sframe_abort_validation(paste(sframe_bundle_problems(out), collapse = " "))
  }
  out
}

# Each problem a check found, in words that name the file.
sframe_bundle_problems <- function(x) {
  words <- c(instrument = "the questionnaire", responses = "the responses", results = "the results record",
             report = "the report", extras = "an extra file", ai_log = "the AI log")
  f <- x$files
  out <- character(0)
  for (i in which(f$status != "pass")) {
    out <- c(out, sprintf("%s (%s) %s.", sframe_capitalise(words[[f$component[i]]] %||% f$component[i]), f$file[i],
                          if (f$status[i] == "missing") "is missing" else "has changed since the bundle was made"))
  }
  if (length(x$unlisted)) out <- c(out, paste0("The folder holds ", paste(x$unlisted, collapse = ", "),
                                               ", which the manifest does not list."))
  if (!x$chain) out <- c(out, "The chain in bundle.json does not match its files' hashes.")
  if (x$signature == "invalid") out <- c(out, "The signature does not match the bundle.")
  if (x$signature == "another key") out <- c(out, "The bundle was signed with another key than the one given.")
  if (x$signature == "not signed" && isTRUE(x$key_given)) out <- c(out, "The bundle is not signed.")
  out
}

#' @export
print.sframe_bundle_check <- function(x, ...) {
  cat(if (x$valid) "Bundle verified: every file matches its manifest.\n" else "Bundle NOT verified.\n")
  for (p in sframe_bundle_problems(x)) cat("  ", p, "\n", sep = "")
  for (i in seq_len(nrow(x$files))) {
    cat(sprintf("  %-4s %-10s %s\n", toupper(x$files$status[i]), x$files$component[i], x$files$file[i]))
  }
  for (r in x$record_conflicts) cat("  Note: ", sframe_record_conflict_sentence(r, "extras/"), "\n", sep = "")
  cat("  Signature: ", x$signature, "\n", sep = "")
  invisible(x)
}

#' @export
as.data.frame.sframe_bundle_check <- function(x, ...) x$files
