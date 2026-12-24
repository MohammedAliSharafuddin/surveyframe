# data-raw/measure_number_check.R
#
# Measures sframe_number_check() on drafts built from the bundled demos,
# which hold invented data. For each demo the clean draft is every result
# sentence the plan wrote, checked against the results record written to a
# file. A correct number that is flagged is a false flag. Then each checked
# number is changed in turn (its last digit moved up by 3, so 2.10 becomes
# 2.13) and the draft checked again. A changed number that is not flagged is
# a miss. Writes the counts to records/number_check_measure.csv beside this
# script's output folder and prints the totals.
# Run from the package root: Rscript data-raw/measure_number_check.R [outdir]
suppressMessages(pkgload::load_all(".", quiet = TRUE))
args <- commandArgs(trailingOnly = TRUE)
outdir <- if (length(args)) args[1] else tempdir()

plant_number <- function(token) {
  d <- as.integer(substring(token, nchar(token)))
  paste0(substring(token, 1, nchar(token) - 1), (d + 3L) %% 10L)
}

# The statistic with its number changed: the last occurrence for a value and
# the upper bound of an interval, the first otherwise.
plant_statistic <- function(stat, number, kind, upper) {
  hits <- gregexpr(paste0("(?<![0-9.])", gsub(".", "\\.", number, fixed = TRUE), "(?![0-9])"),
                   stat, perl = TRUE)[[1]]
  if (hits[1] < 0) return(NA_character_)
  at <- if (kind == "value" || upper) hits[length(hits)] else hits[1]
  paste0(substring(stat, 1, at - 1), plant_number(number), substring(stat, at + nchar(number)))
}

ids <- as.data.frame(sframe_list_demos())[[1]]
rows <- list()
for (id in ids) {
  dm <- sframe_demo(id, preview = FALSE)
  res <- suppressWarnings(suppressMessages(run_analysis_plan(dm$responses, dm$instrument)))
  rec <- tempfile(fileext = ".json")
  writeLines(surveyframe:::sframe_results_record_json(res, dm$instrument, "measure"), rec)
  draft <- unlist(lapply(res, function(r) if (is.character(r$apa) && length(r$apa)) paste(r$apa, collapse = " ")))
  draft <- gsub("\\(demonstration data\\)", "", draft)
  clean <- sframe_number_check(draft, rec)
  # A draft whose sentences each join the first sentences of 2 results, as
  # a writer summing up 2 analyses in 1 sentence would. Its numbers are all
  # correct, so every flag in it is a false flag.
  firsts <- vapply(draft, function(l) strsplit(l, "(?<=[.!?])\\s+(?=[A-Z])", perl = TRUE)[[1]][1], "",
                   USE.NAMES = FALSE)
  mixed <- if (length(firsts) > 1) {
    paste0(sub("\\.\\s*$", "", firsts[-length(firsts)]), ", and ",
           tolower(substring(firsts[-1], 1, 1)), substring(firsts[-1], 2))
  } else character(0)
  mixed_check <- if (length(mixed)) sframe_number_check(mixed, rec) else list(checked = 0L, flagged = 0L)
  nums <- clean$numbers
  planted <- 0L; caught <- 0L; skipped <- 0L; missed_list <- character(0)
  for (j in seq_len(nrow(nums))) {
    if (!nums$found[j]) next
    upper <- nums$kind[j] == "interval" && j > 1 && nums$statistic[j - 1] == nums$statistic[j] &&
      nums$line[j - 1] == nums$line[j] && nums$kind[j - 1] == "interval"
    new_stat <- plant_statistic(nums$statistic[j], nums$number[j], nums$kind[j], upper)
    line <- draft[nums$line[j]]
    if (is.na(new_stat) || !grepl(nums$statistic[j], line, fixed = TRUE)) { skipped <- skipped + 1L; next }
    d2 <- draft
    d2[nums$line[j]] <- sub(nums$statistic[j], new_stat, line, fixed = TRUE)
    x <- sframe_number_check(d2, rec)
    p <- plant_number(nums$number[j])
    hit <- any(x$numbers$line == nums$line[j] & x$numbers$number == p & !x$numbers$found)
    planted <- planted + 1L
    if (hit) caught <- caught + 1L else missed_list <- c(missed_list, paste0(nums$statistic[j], " -> ", new_stat))
  }
  rows[[id]] <- data.frame(demo = id, sentences = length(draft), checked = clean$checked,
                           not_read = clean$not_read %||% NA_integer_,
                           false_flags = clean$flagged, mixed_checked = mixed_check$checked,
                           mixed_false_flags = mixed_check$flagged, planted = planted, caught = caught,
                           missed = planted - caught, not_planted = skipped,
                           false_flag_numbers = paste(clean$numbers$statistic[!clean$numbers$found], collapse = " | "),
                           missed_numbers = paste(missed_list, collapse = " | "), stringsAsFactors = FALSE)
  cat(sprintf("%-28s checked %4d false flags %3d mixed %4d flagged %3d planted %4d missed %3d\n", id,
              clean$checked, clean$flagged, mixed_check$checked, mixed_check$flagged, planted, planted - caught))
}
out <- do.call(rbind, rows)
dir.create(outdir, showWarnings = FALSE, recursive = TRUE)
utils::write.csv(out, file.path(outdir, "number_check_measure.csv"), row.names = FALSE)
cat(sprintf("\nTotal: %d numbers checked in %d demos, %d false flags (%.1f%%). Joined sentences: %d numbers, %d false flags (%.1f%%). %d errors planted, %d missed (%.1f%%), %d could not be planted.\n",
            sum(out$checked), nrow(out), sum(out$false_flags), 100 * sum(out$false_flags) / sum(out$checked),
            sum(out$mixed_checked), sum(out$mixed_false_flags),
            100 * sum(out$mixed_false_flags) / max(1, sum(out$mixed_checked)),
            sum(out$planted), sum(out$missed), 100 * sum(out$missed) / max(1, sum(out$planted)),
            sum(out$not_planted)))
if (!anyNA(out$not_read)) cat(sprintf("Numbers in the clean drafts the check did not read: %d.\n", sum(out$not_read)))
