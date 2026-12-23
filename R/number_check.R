# R/number_check.R

# The number check. A draft (a manuscript, a thesis chapter, a slide's text)
# reports statistics. Each one should be a value a recorded run produced.
# sframe_number_check() reads the statistics in the draft and flags every
# number that matches no value in the results record at the precision the
# draft prints. It reads the record the analysis wrote, so it checks the
# draft against what was run, not against what the draft says was run. A
# flag says a number was not found. It does not say the number is wrong: a
# value computed by hand, or from another analysis, is flagged too.

# A statistic in running text: a symbol or name, an optional bracket of
# degrees of freedom, a relation, and a number. The numbers checked are the
# degrees of freedom, the value after "=", the bounds of an interval in
# square brackets and a percentage.
.sframe_nc_number <- "-?[0-9]*\\.?[0-9]+"

#' Check the numbers in a draft against the recorded results
#'
#' Reads the statistics a draft reports and looks each one up in the
#' results of the run: the value after `=` (such as `t(58) = 2.10`,
#' `p = .040` or `CFI = .97`), the degrees of freedom in brackets, the
#' bounds of a confidence interval in square brackets, and a percentage. A
#' number matches when a value the results hold rounds to it at the
#' precision the draft prints, or when 100 times a value does, for a
#' percentage. Bounds written with `<` or `>` (`p < .001`), the
#' confidence level (`95% CI`), years and numbers inside quotation marks
#' are wording and are not checked.
#'
#' A flagged number matches no value in the record. Either it was typed
#' wrongly, or it came from an analysis the record does not hold, such as a
#' calculation by hand. The check cannot tell which. It also cannot tell a
#' number that matches a value from the wrong place, such as a mean reported
#' as another group's, so a clean check is not proof that every number is
#' in its right place.
#'
#' @param draft The draft: its text, or the path to a `.txt`, `.md`,
#'   `.qmd`, `.Rmd`, `.html` or `.docx` file.
#' @param results The results: the list [run_analysis_plan()] returns, the
#'   path to a results record (`_results.json`) that [render_report()]
#'   writes, or a folder made by [sframe_bundle()].
#' @return An `sframe_number_check` object: `$numbers`, a data frame with 1
#'   row for each number checked (the line, the statistic as written, the
#'   number and whether it was found), and `$flagged`, the number of numbers
#'   not found.
#' @export
#' @family Provenance functions
#' @examples
#' d <- sframe_demo("two_group")
#' res <- run_analysis_plan(d$responses, d$instrument)
#' draft <- c(res[[2]]$apa, "The groups differed, t(58) = 9.99, p = .040.")
#' sframe_number_check(draft, res)
sframe_number_check <- function(draft, results) {
  text <- sframe_nc_read_draft(draft)
  pools <- sframe_nc_pool(results)
  rows <- sframe_nc_extract(text)
  rows$found <- logical(nrow(rows))
  # A clause reports 1 analysis. Its numbers are looked up in the result
  # that holds the most of them, so a wrong number is
  # not passed because some other analysis happens to hold the same value.
  # A clause that no result holds 2 numbers of is looked up in every result
  # that holds 1.
  for (key in unique(paste(rows$line, rows$sentence))) {
    at <- which(paste(rows$line, rows$sentence) == key)
    level <- vapply(pools, function(p) vapply(at, function(i) sframe_nc_block_found(rows[i, ], p), integer(1)),
                    integer(length(at)))
    level <- matrix(level, nrow = length(at))
    hits <- level > 0
    per_block <- colSums(hits)
    printed <- colSums(level == 2L)
    use <- if (max(per_block) >= 2) per_block == max(per_block) else per_block >= 1
    # Among results tied on the numbers they hold, the ones whose sentence
    # prints the most of them as the same statistics.
    if (sum(use) > 1 && max(printed[use]) >= 2) use <- use & printed == max(printed[use])
    rows$found[at] <- if (any(use)) rowSums(hits[, use, drop = FALSE]) > 0 else FALSE
  }
  rows$sentence <- NULL
  rows$symbol <- NULL
  structure(list(numbers = rows, flagged = sum(!rows$found), checked = nrow(rows)),
            class = "sframe_number_check")
}

# The draft as lines of text.
sframe_nc_read_draft <- function(draft) {
  if (!is.character(draft) || !length(draft)) {
    sframe_abort_validation("`draft` must be text or the path to a draft file.")
  }
  if (length(draft) == 1 && !grepl("\n", draft) && file.exists(draft)) {
    ext <- tolower(tools::file_ext(draft))
    if (ext == "docx") {
      dir <- tempfile("docx")
      on.exit(unlink(dir, recursive = TRUE), add = TRUE)
      utils::unzip(draft, files = "word/document.xml", exdir = dir)
      xml <- paste(readLines(file.path(dir, "word", "document.xml"), warn = FALSE, encoding = "UTF-8"),
                   collapse = "")
      xml <- gsub("</w:p>", "\n", xml, fixed = TRUE)
      draft <- strsplit(sframe_nc_untag(xml), "\n", fixed = TRUE)[[1]]
    } else {
      draft <- readLines(draft, warn = FALSE, encoding = "UTF-8")
      if (ext %in% c("html", "htm")) {
        draft <- strsplit(sframe_nc_untag(gsub("<(/p|br ?/?|/li|/h[1-6]|/tr|/td)>", "\n",
                                               paste(draft, collapse = "\n"))), "\n", fixed = TRUE)[[1]]
      }
    }
  }
  unlist(strsplit(draft, "\n", fixed = TRUE))
}

sframe_nc_untag <- function(x) {
  x <- gsub("<[^>]+>", "", x)
  x <- gsub("&lt;", "<", x, fixed = TRUE)
  x <- gsub("&gt;", ">", x, fixed = TRUE)
  x <- gsub("&nbsp;", " ", x, fixed = TRUE)
  gsub("&amp;", "&", x, fixed = TRUE)
}

# The numbers each result holds, 1 vector for each result, with the
# report's other numbers as 1 more.
sframe_nc_pool <- function(results) {
  if (is.character(results) && length(results) == 1) {
    path <- results
    if (dir.exists(path)) path <- file.path(path, "results.json")
    if (!file.exists(path)) {
      sframe_abort_validation(paste0("No results record found at '", results, "'."))
    }
    rec <- jsonlite::fromJSON(path, simplifyVector = FALSE)
    blocks <- c(rec$results %||% list(rec), if (!is.null(rec$report_numbers)) list(rec$report_numbers))
    return(lapply(blocks, sframe_nc_block))
  }
  if (!is.list(results)) {
    sframe_abort_validation("`results` must be the results of run_analysis_plan(), a results record or a bundle folder.")
  }
  lapply(unclass(results), function(r) sframe_nc_block(sframe_record_plain(r)))
}

# A result as the check reads it: every number it holds, and the statistics
# its own sentence prints, each with its symbol.
sframe_nc_block <- function(b) {
  apa <- if (is.list(b)) unlist(b$apa %||% character(0)) else character(0)
  apa <- apa[is.character(apa) & nzchar(apa)]
  list(numbers = sframe_nc_numbers(b),
       printed = if (length(apa)) sframe_nc_extract(paste(apa, collapse = " ")) else NULL)
}

# Whether a result holds a number: 2 when the result's sentence prints it
# as the same statistic, 1 when it is among the numbers held, 0 when not.
# Where the result's sentence prints the
# same statistic (the same symbol, or an interval or a percentage), the
# number must be 1 of the values printed for it there, so a wrong number
# cannot pass by matching some other value the result holds. A statistic
# the sentence does not print is looked up among every number held.
sframe_nc_block_found <- function(row, block) {
  pr <- block$printed
  if (!is.null(pr) && nrow(pr)) {
    same <- pr[pr$kind == row$kind & pr$symbol == row$symbol, , drop = FALSE]
    if (nrow(same)) {
      v <- as.numeric(row$number)
      dec <- function(t) if (grepl(".", t, fixed = TRUE)) nchar(sub(".*\\.", "", t)) else 0
      for (t in same$number) {
        tol <- 0.5 * 10^-min(dec(t), dec(row$number)) + 1e-9
        if (abs(abs(as.numeric(t)) - abs(v)) <= tol) return(2L)
      }
      return(0L)
    }
  }
  if (sframe_nc_found(row$number, block$numbers)) 1L else 0L
}

sframe_nc_numbers <- function(x) {
  if (is.null(x)) return(numeric(0))
  if (is.numeric(x)) return(as.numeric(x[is.finite(x)]))
  if (is.data.frame(x)) {
    return(c(nrow(x), ncol(x), unlist(lapply(x, sframe_nc_numbers), use.names = FALSE)))
  }
  if (is.list(x)) {
    # A list of rows read from JSON counts as a table too.
    return(c(length(x), unlist(lapply(x, sframe_nc_numbers), use.names = FALSE)))
  }
  numeric(0)
}

# The numbers a draft reports as statistics, 1 row each.
sframe_nc_extract <- function(lines) {
  out <- list()
  num <- .sframe_nc_number
  # Each line is read sentence by sentence. A sentence ends at a full stop,
  # question or exclamation mark followed by a space and a capital letter.
  # Each sentence is read clause by clause, split at a semicolon or at
  # "and", "but", "while" or "whereas" after a comma.
  parts <- lapply(lines, function(l) {
    sents <- strsplit(l, "(?<=[.!?])\\s+(?=[A-Z])", perl = TRUE)[[1]]
    unlist(lapply(sents, function(x) strsplit(x, ";\\s+|,\\s+(?=(and|but|while|whereas)\\s)", perl = TRUE)[[1]]))
  })
  line_of <- rep(seq_along(lines), lengths(parts))
  sent_of <- unlist(lapply(lengths(parts), seq_len))
  parts <- unlist(parts)
  for (k in seq_along(parts)) {
    i <- line_of[k]
    s <- parts[k]
    s <- gsub("\u2212|\u2013", "-", s)
    s <- gsub("\u201c[^\u201d]*\u201d|\"[^\"]*\"", " ", s)
    s <- gsub("\\b(9[059]|99\\.9)% (bootstrap |credible |confidence )?(CI|interval)", " ", s, perl = TRUE)
    s <- gsub("(\\(|, )(19|20)[0-9]{2}[a-z]?(\\)|;)", " ", s)
    take <- function(pattern, group, label) {
      m <- gregexpr(pattern, s, perl = TRUE)[[1]]
      if (m[1] < 0) return(NULL)
      st <- attr(m, "capture.start")[, group]
      ln <- attr(m, "capture.length")[, group]
      full <- regmatches(s, list(m))[[1]]
      data.frame(line = unname(i), sentence = unname(sent_of[k]), statistic = trimws(full),
                 symbol = sframe_nc_symbol(trimws(full), label),
                 number = substring(s, st, st + ln - 1), kind = label, stringsAsFactors = FALSE,
                 row.names = NULL)
    }
    out[[length(out) + 1]] <- take(paste0("[^,;=\\[]{0,25}=\\s*(", num, ")(?![0-9])"), 1, "value")
    out[[length(out) + 1]] <- take(paste0("[A-Za-z\u03b1-\u03c9\u00b2]\\s*\\((", num, ")(?:,\\s*", num, ")?\\)\\s*="), 1, "df")
    out[[length(out) + 1]] <- take(paste0("[A-Za-z\u03b1-\u03c9\u00b2]\\s*\\(", num, ",\\s*(", num, ")\\)\\s*="), 1, "df")
    out[[length(out) + 1]] <- take(paste0("\\[(", num, "),\\s*", num, "\\]"), 1, "interval")
    out[[length(out) + 1]] <- take(paste0("\\[", num, ",\\s*(", num, ")\\]"), 1, "interval")
    out[[length(out) + 1]] <- take(paste0("(?<![=<>\\[,0-9.])\\s(", num, ")%"), 1, "percent")
  }
  out <- out[!vapply(out, is.null, logical(1))]
  if (!length(out)) {
    return(data.frame(line = integer(0), sentence = integer(0), statistic = character(0),
                      symbol = character(0),
                      number = character(0), kind = character(0), stringsAsFactors = FALSE))
  }
  rows <- do.call(rbind, out)
  rows <- rows[order(rows$line, rows$sentence), , drop = FALSE]
  rownames(rows) <- NULL
  rows
}

# The symbol a statistic is printed with, in lower case and without its
# degrees of freedom: "t(58) = 2.10" gives "t", "Scaled \u03c7\u00b2(24) = 19.68" gives
# "\u03c7\u00b2". An interval or a percentage is its own symbol.
sframe_nc_symbol <- function(stat, kind) {
  if (kind %in% c("interval", "percent")) return(rep(kind, length(stat)))
  vapply(stat, function(st) {
    lhs <- sub("\\s*=.*$", "", st)
    lhs <- sub("\\s*\\([^()]*\\)\\s*$", "", lhs)
    m <- regmatches(lhs, regexpr("[A-Za-z\u0391-\u03c9\u00b2\u00b3_]+$", lhs, perl = TRUE))
    if (length(m)) tolower(m) else ""
  }, character(1), USE.NAMES = FALSE)
}

# Whether a value in the pool rounds to the number at its printed precision.
sframe_nc_found <- function(token, pool) {
  val <- suppressWarnings(as.numeric(token))
  if (is.na(val)) return(FALSE)
  dec <- if (grepl(".", token, fixed = TRUE)) nchar(sub(".*\\.", "", token)) else 0
  tol <- 0.5 * 10^-dec + 1e-9
  any(abs(abs(pool) - abs(val)) <= tol) || any(abs(100 * abs(pool) - abs(val)) <= tol)
}

#' @export
print.sframe_number_check <- function(x, ...) {
  cat("Number check: ", sframe_count_noun(x$checked, "number"), " checked, ",
      x$flagged, " not found in the results\n", sep = "")
  bad <- x$numbers[!x$numbers$found, , drop = FALSE]
  for (i in seq_len(nrow(bad))) {
    cat(sprintf("  line %d: %s is not in the results (%s)\n", bad$line[i], bad$number[i], bad$statistic[i]))
  }
  invisible(x)
}

#' @export
as.data.frame.sframe_number_check <- function(x, ...) x$numbers
