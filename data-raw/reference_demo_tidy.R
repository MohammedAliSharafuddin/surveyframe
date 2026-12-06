# data-raw/reference_demo_tidy.R
# 2 changes to the reference datasets, so a first-time reader meets them as
# real collected data:
#
# 1. input_types responses in the form surveyframe's collectors write. Its
#    CSV, written by hand in 0.3, packed 3 questions into 1 cell each: the
#    multi-select as "youtube;facebook", the matrix as JSON and the ranking as
#    "price>location>...". read_responses() expects 1 column per option, row
#    or ranked choice, so every respondent was flagged and each of those
#    questions read as 100% missing. Each packed cell is expanded through
#    sframe_expansion_values(), the function the collector itself calls, so
#    the columns and values are those a real response would carry.
# 2. Plan block ids RQ1, RQ2, ... in plan order in both files, as the teaching
#    demos have, in place of internal names such as rq_freq.
#
# Every answer is kept. Items, choices, scales and models are untouched, and
# both instruments are written again at 1.0.0, not amended, since the
# reference datasets were never a published instrument. Running it again
# changes nothing. Run it after reference_demo_stories.R, which this script
# keeps in step by renaming its keys.
#
# Run from the repository root:  Rscript data-raw/reference_demo_tidy.R

devtools::load_all(quiet = TRUE)

ext <- file.path("inst", "extdata")

# --- 1. input_types: expand the packed cells -------------------------------
ins_path <- file.path(ext, "surveyframe_input_types_demo.sframe")
csv_path <- file.path(ext, "surveyframe_input_types_responses.csv")
ins <- read_sframe(ins_path)
raw <- utils::read.csv(csv_path, colClasses = "character", check.names = FALSE,
                       na.strings = character(0), encoding = "UTF-8")
packed <- Filter(function(it) it$type %in% c("multiple_choice", "matrix", "ranking") &&
                   it$id %in% names(raw), ins$items)
if (length(packed) == 0) {
  cat("input_types responses are already expanded.\n")
} else {
  lookup <- sframe_branch_lookup(ins)
  norm <- function(x) gsub("[^a-z0-9]+", "_", tolower(x))
  for (it in packed) {
    cols <- sframe_item_expansion_columns(ins, list(it))
    out <- matrix(NA_character_, nrow(raw), length(cols), dimnames = list(NULL, cols))
    for (r in seq_len(nrow(raw))) {
      row <- as.list(raw[r, , drop = FALSE])
      cell <- trimws(raw[[it$id]][r])
      if (!sframe_item_visible(it, row, lookup) || !nzchar(cell)) next
      input <- list()
      if (identical(it$type, "multiple_choice")) {
        input[[it$id]] <- strsplit(cell, ";", fixed = TRUE)[[1]]
      } else if (identical(it$type, "ranking")) {
        input[[it$id]] <- gsub(">", "|", cell, fixed = TRUE)
      } else {
        m <- jsonlite::fromJSON(cell, simplifyVector = FALSE)
        k <- match(norm(names(m)), norm(it$matrix_items))
        if (anyNA(k)) stop(it$id, ": matrix keys ", paste(names(m)[is.na(k)], collapse = ", "),
                           " match no row of the item", call. = FALSE)
        for (j in seq_along(m)) input[[paste0(it$id, "__", k[j])]] <- m[[j]]
      }
      vals <- sframe_expansion_values(it, ins, input)
      out[r, names(vals)] <- vapply(vals, function(v) if (is.null(v) || length(v) == 0) NA_character_
                                    else as.character(v)[1], character(1))
    }
    at <- match(it$id, names(raw))
    raw <- cbind(raw[seq_len(at - 1)], as.data.frame(out, stringsAsFactors = FALSE, check.names = FALSE),
                 raw[-seq_len(at)])
    cat(sprintf("input_types: %s expanded into %d columns\n", it$id, length(cols)))
  }
  # Numbers are written as numbers, text as quoted text, an absent answer as
  # an empty field, as the other bundled response files are.
  raw[] <- lapply(raw, function(v) {
    given <- v[!is.na(v) & nzchar(v)]
    if (length(given) > 0 && all(grepl("^-?[0-9]+(\\.[0-9]+)?$", given))) {
      x <- suppressWarnings(as.numeric(v))
      x[!nzchar(v) | is.na(v)] <- NA
      x
    } else v
  })
  utils::write.csv(raw, csv_path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
}

# --- 2. Plan ids RQ1, RQ2, ... ---------------------------------------------
stories_path <- file.path("data-raw", "reference_demo_stories.R")
for (spec in list(c("input_types", "surveyframe_input_types_demo.sframe"),
                  c("tourism_services", "tourism_services_demo.sframe"))) {
  path <- file.path(ext, spec[2])
  ins <- read_sframe(path)
  ids <- vapply(ins$analysis_plan, function(b) as.character(b$id)[1], character(1))
  if (!any(grepl("^rq_", ids))) {
    cat(spec[1], "plan ids are already numbered.\n")
    next
  }
  map <- stats::setNames(paste0("RQ", seq_along(ids)), ids)
  for (k in seq_along(ins$analysis_plan)) ins$analysis_plan[[k]]$id <- map[[ids[k]]]
  attr(ins, "sframe_origin") <- NULL
  write_sframe(ins, path, overwrite = TRUE)
  # The story script names blocks by id, within this demo's section only.
  src <- readLines(stories_path, warn = FALSE)
  start <- grep(paste0("^  ", spec[1], " = list\\("), src)
  ends <- c(grep("^  [a-z_]+ = list\\(", src), grep("^\\)$", src))
  end <- min(ends[ends > start])
  for (old in names(map)) {
    src[start:end] <- gsub(paste0("\\b", old, "\\b(?= =)"), map[[old]], src[start:end], perl = TRUE)
  }
  writeLines(src, stories_path)
  cat(sprintf("%-18s plan ids RQ1 to RQ%d, hash %s\n", spec[1], length(ids),
              jsonlite::fromJSON(path)$hash$value))
}
