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
#' bounds of a confidence interval in square brackets, and a percentage. It
#' also reads a statistic named in words (`the mean was 6.80`, `Cohen's d of
#' 0.87`, `alpha: .84`), an interval written as `CI ran from 0.42 to 1.36`,
#' `CI: 0.42, 1.36` or `CI = 0.42-1.36`, a decimal comma after `=`, and each
#' cell that holds only a number in a table in Markdown, HTML or Word. A
#' number matches when a value the results hold rounds to it at the
#' precision the draft prints, or when 100 times a value does, for a
#' percentage. Bounds written with `<` or `>` (`p < .001`), the
#' confidence level (`95% CI`), years, the numbers of tables, figures and
#' items, numbers inside quotation marks, code chunks and a YAML header are
#' wording and are not checked.
#'
#' Where a result's sentence reports a statistic for more than 1 thing,
#' such as alpha for 5 scales or a mean for 2 groups, a draft sentence that
#' names 1 of them is checked against the value reported for that one, so
#' one scale's alpha written against another scale is flagged.
#'
#' Every number in the draft the check did not read is counted and listed,
#' with its line, in `$unread` and in the printed summary. Those numbers
#' were not checked, so a draft with no flags can still hold wrong numbers
#' among them.
#'
#' A flagged number matches no value in the record. Either it was typed
#' wrongly, or it came from an analysis the record does not hold, such as a
#' calculation by hand. The check cannot tell which. It also cannot tell a
#' number that matches a value from the wrong place when the draft does not
#' name what the number is for, so a clean check is not proof that every
#' number is in its right place.
#'
#' @param draft The draft: its text, or the path to a `.txt`, `.md`,
#'   `.qmd`, `.Rmd`, `.html` or `.docx` file.
#' @param results The results: the list [run_analysis_plan()] returns, the
#'   path to a results record (`_results.json`) that [render_report()]
#'   writes, or a folder made by [sframe_bundle()].
#' @return An `sframe_number_check` object: `$numbers`, a data frame with 1
#'   row for each number checked (the line, the statistic as written, the
#'   number and whether it was found), `$flagged`, the number of numbers
#'   not found, `$unread`, a data frame with 1 row for each number the check
#'   did not read (the line, the number and its clause), and `$not_read`,
#'   the count of those.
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
  unread <- attr(rows, "unread")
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
    # A result whose sentence prints the clause's statistics, for the names
    # the clause gives, is the clause's result even where a value differs.
    # Without one, the result that holds the most of its numbers.
    prints <- colSums(level == 2L | level == -1L)
    use <- if (max(prints) >= 1) {
      prints == max(prints)
    } else if (max(per_block) >= 2) per_block == max(per_block) else per_block >= 1
    # Among results tied, the ones whose sentence prints the most of them
    # as the same statistics.
    if (sum(use) > 1 && max(printed[use]) >= 1) use <- use & printed == max(printed[use])
    rows$found[at] <- if (any(use)) rowSums(hits[, use, drop = FALSE]) > 0 else FALSE
  }
  rows$sentence <- NULL
  rows$symbol <- NULL
  rows$scope <- NULL
  attr(rows, "unread") <- NULL
  structure(list(numbers = rows, flagged = sum(!rows$found), checked = nrow(rows),
                 unread = unread, not_read = nrow(unread)),
            class = "sframe_number_check")
}

# The draft as lines of text. Code chunks and a YAML header are left out,
# and a row of a table becomes 1 line with its cells between "|" marks.
sframe_nc_read_draft <- function(draft) {
  if (!is.character(draft) || !length(draft)) {
    sframe_abort_validation("`draft` must be text or the path to a draft file.")
  }
  # A sentence that cannot be a file name in this locale warns in file.exists(),
  # and it is then text, so the warning is not passed on.
  if (length(draft) == 1 && !grepl("\n", draft) && suppressWarnings(file.exists(draft))) {
    ext <- tolower(tools::file_ext(draft))
    if (ext == "docx") {
      dir <- tempfile("docx")
      on.exit(unlink(dir, recursive = TRUE), add = TRUE)
      utils::unzip(draft, files = "word/document.xml", exdir = dir)
      xml <- paste(readLines(file.path(dir, "word", "document.xml"), warn = FALSE, encoding = "UTF-8"),
                   collapse = "")
      xml <- sframe_nc_table_rows(xml, "<w:tbl[ >]", "</w:tbl>", "</w:tr>", "</w:tc>", "</w:p>")
      xml <- gsub("</w:p>", "\n", xml, fixed = TRUE)
      draft <- strsplit(sframe_nc_untag(xml), "\n", fixed = TRUE)[[1]]
    } else {
      draft <- readLines(draft, warn = FALSE, encoding = "UTF-8")
      if (ext %in% c("html", "htm")) {
        html <- paste(draft, collapse = "\n")
        html <- gsub("(?s)<(script|style)[^>]*>.*?</\\1>", "\n", html, perl = TRUE)
        html <- sframe_nc_table_rows(html, "<table[ >]", "</table>", "</tr>", "</t[dh]>", "\n")
        draft <- strsplit(sframe_nc_untag(gsub("<(/p|br ?/?|/li|/h[1-6])>", "\n", html)),
                          "\n", fixed = TRUE)[[1]]
      }
    }
  }
  draft <- unlist(strsplit(sframe_nc_as_utf8(draft), "\n", fixed = TRUE))
  if (length(draft) > 1 && grepl("^---\\s*$", draft[1])) {
    close <- which(grepl("^(---|\\.\\.\\.)\\s*$", draft))
    close <- close[close > 1]
    if (length(close)) draft[seq_len(close[1])] <- ""
  }
  fence <- grepl("^\\s*(```|~~~)", draft)
  inside <- (cumsum(fence) %% 2 == 1) | fence
  draft[inside] <- ""
  draft
}

# Text typed in an R session whose locale is not UTF-8 arrives as bytes with
# no encoding mark, and a Greek letter in it stopped gsub() with "input string
# 1 is invalid". Unmarked text that is valid UTF-8 is read as UTF-8 when the
# session is not UTF-8. Other text is converted from the session's own
# encoding, and a byte that fits neither is shown as <xx>.
sframe_nc_as_utf8 <- function(x) {
  x <- as.character(x)
  unmarked <- Encoding(x) == "unknown" & !is.na(x)
  if (!isTRUE(l10n_info()[["UTF-8"]])) {
    utf8 <- unmarked & validUTF8(x)
    Encoding(x)[utf8] <- "UTF-8"
    unmarked <- unmarked & !utf8
  }
  if (any(unmarked)) {
    x[unmarked] <- iconv(x[unmarked], "", "UTF-8", sub = "byte")
  }
  x
}

# Each row of each table in an HTML or Word file as 1 line that starts with
# "|" and has a "|" after each cell.
sframe_nc_table_rows <- function(x, open, close, row_end, cell_end, para_end) {
  starts <- gregexpr(open, x, perl = TRUE)[[1]]
  if (starts[1] < 0) return(x)
  out <- character(0)
  pos <- 1L
  for (st in starts) {
    if (st < pos) next
    en <- regexpr(close, substring(x, st), perl = TRUE)
    if (en < 0) break
    en <- st + en + attr(en, "match.length") - 2L
    tbl <- substring(x, st, en)
    if (!identical(para_end, "\n")) tbl <- gsub(para_end, " ", tbl, fixed = TRUE)
    tbl <- gsub("\n", " ", tbl, fixed = TRUE)
    tbl <- gsub(cell_end, " |", tbl, perl = TRUE)
    tbl <- gsub(row_end, "\n", tbl, perl = TRUE)
    tbl <- paste(vapply(strsplit(tbl, "\n", fixed = TRUE)[[1]], function(r) {
      if (grepl("|", sframe_nc_untag(r), fixed = TRUE)) paste0("| ", r) else r
    }, character(1)), collapse = "\n")
    out <- c(out, substring(x, pos, st - 1L), "\n", tbl, "\n")
    pos <- en + 1L
  }
  paste(c(out, substring(x, pos)), collapse = "")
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

# A result as the check reads it: every number it holds, the statistics its
# own sentence prints, each with its symbol and the words that name it,
# and the naming words: those that name some of its statistics and not
# all, such as a scale's label in a sentence that lists 5 scales.
sframe_nc_block <- function(b) {
  apa <- if (is.list(b)) unlist(b$apa %||% character(0)) else character(0)
  apa <- apa[is.character(apa) & nzchar(apa)]
  printed <- if (length(apa)) sframe_nc_extract(paste(apa, collapse = " ")) else NULL
  naming <- character(0)
  if (!is.null(printed) && nrow(printed)) {
    sets <- lapply(unique(printed$scope), sframe_nc_words)
    sets <- unique(sets[lengths(sets) > 0])
    if (length(sets) > 1) {
      n_in <- table(unlist(lapply(sets, unique)))
      naming <- names(n_in)[n_in < length(sets)]
    }
  }
  list(numbers = sframe_nc_numbers(b), printed = printed, naming = naming)
}

# The words of a text that can name something: not the short words every
# sentence has.
sframe_nc_words <- function(x) {
  w <- strsplit(tolower(x), "[^[:alpha:]]+", perl = TRUE)[[1]]
  w <- unique(w[nchar(w) > 1])
  setdiff(w, .sframe_nc_common)
}

.sframe_nc_common <- c("the", "in", "of", "for", "and", "or", "than", "an", "to", "on", "at", "by", "with",
                       "was", "were", "is", "are", "be", "as", "from", "against", "this", "that", "its",
                       "data", "demonstration", "group", "groups", "scale", "scales", "items", "item",
                       "higher", "lower", "ci", "sd", "mdn", "se", "df", "not", "no")

# Whether a result holds a number: 2 when the result's sentence prints it
# as the same statistic, -1 when the sentence prints that statistic with
# another value, 1 when it is among the numbers held, 0 when not.
# Where the result's sentence prints the same statistic (the same symbol,
# or the same bound of an interval, or a percentage), the number must be 1
# of the values printed for it there, so a wrong number cannot pass by
# matching some other value the result holds. Where the draft names 1 of
# the things the sentence reports, such as a scale or a group, only the
# values printed for that thing count. A statistic the sentence does not
# print is looked up among every number held.
sframe_nc_block_found <- function(row, block) {
  pr <- block$printed
  if (!is.null(pr) && nrow(pr)) {
    same <- pr[pr$kind == row$kind & pr$symbol == row$symbol, , drop = FALSE]
    if (nrow(same)) {
      named <- intersect(sframe_nc_words(row$scope), block$naming)
      if (length(named)) {
        h <- vapply(same$scope, function(sc) length(intersect(sframe_nc_words(sc), named)), integer(1))
        if (max(h) == 0L) return(0L)
        same <- same[h == max(h), , drop = FALSE]
      }
      v <- as.numeric(row$number)
      dec <- function(t) if (grepl(".", t, fixed = TRUE)) nchar(sub(".*\\.", "", t)) else 0
      for (t in same$number) {
        tol <- 0.5 * 10^-min(dec(t), dec(row$number)) + 1e-9
        if (abs(abs(as.numeric(t)) - abs(v)) <= tol) return(2L)
      }
      # An interval reported with its signs turned, as a difference taken
      # the other way round: its lower bound is the printed upper bound.
      if (row$kind == "interval") {
        other <- pr[pr$kind == "interval" & pr$symbol != row$symbol, , drop = FALSE]
        other <- other[as.numeric(other$number) < 0, , drop = FALSE]
        for (t in other$number) {
          tol <- 0.5 * 10^-min(dec(t), dec(row$number)) + 1e-9
          if (abs(abs(as.numeric(t)) - abs(v)) <= tol) return(2L)
        }
      }
      return(-1L)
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

# Statistics written in words, and the symbol each is printed with.
.sframe_nc_names <- stats::setNames(
  c("\u03b1", "\u03b1", "\u03b1", "\u03c9", "\u03c9", "\u03b1", "\u03c9", "d", "g", "p", "p", "sd", "m", "mdn",
    "r", "or"),
  c("cronbach's alpha", "cronbach's \u03b1", "coefficient alpha", "mcdonald's omega", "mcdonald's \u03c9",
    "alpha", "omega", "cohen's d", "hedges' g", "p-value", "p value", "standard deviation", "mean", "median",
    "correlation", "odds ratio"))

# Replaces each match of a pattern with as many spaces, so the positions of
# the rest of the text stay where they were.
sframe_nc_blank <- function(s, pattern) {
  m <- gregexpr(pattern, s, perl = TRUE)
  regmatches(s, m) <- lapply(regmatches(s, m), function(x) strrep(" ", nchar(x)))
  s
}

# The words that name a statistic at a place in a clause: the words before
# the bracket it sits in, or the whole clause when it is not in brackets.
sframe_nc_scope <- function(s, at) {
  before <- substring(s, 1, at - 1)
  open <- gregexpr("\\(", before)[[1]]
  shut <- gregexpr("\\)", before)[[1]]
  o <- if (open[1] > 0) max(open) else 0
  sh <- if (shut[1] > 0) max(shut) else 0
  if (o > sh) {
    w <- strsplit(substring(before, 1, o - 1), "[^[:alpha:]]+", perl = TRUE)[[1]]
    w <- w[nchar(w) > 1]
    return(paste(utils::tail(w, 6), collapse = " "))
  }
  s
}

# The numbers a draft reports as statistics, 1 row each. The numbers in the
# draft that were not read, apart from wording such as a year, a table's
# number or a bound after "<", come back as the attribute "unread".
sframe_nc_extract <- function(lines) {
  out <- list()
  unread <- list()
  num <- .sframe_nc_number
  # Each line is read sentence by sentence. A sentence ends at a full stop,
  # question or exclamation mark followed by a space and a capital letter.
  # Each sentence is read clause by clause, split at a semicolon or at
  # "and", "but", "while" or "whereas" after a comma. A row of a table is
  # 1 clause.
  table_row <- grepl("^\\s*\\|", lines)
  parts <- lapply(seq_along(lines), function(i) {
    l <- lines[i]
    if (table_row[i]) return(l)
    sents <- strsplit(l, "(?<=[.!?])\\s+(?=[A-Z])", perl = TRUE)[[1]]
    unlist(lapply(sents, function(x) strsplit(x, ";\\s+|,\\s+(?=(and|but|while|whereas)\\s)", perl = TRUE)[[1]]))
  })
  line_of <- rep(seq_along(lines), lengths(parts))
  sent_of <- unlist(lapply(lengths(parts), seq_len))
  parts <- unlist(parts)
  for (k in seq_along(parts)) {
    i <- line_of[k]
    s <- parts[k]
    if (is.na(s)) next
    s <- gsub("\u2212|\u2013", "-", s)
    s <- gsub("\u2019", "'", s)
    s <- gsub("\u201c[^\u201d]*\u201d|\"[^\"]*\"", " ", s)
    s <- gsub("(\\(|, )(19|20)[0-9]{2}[a-z]?(\\)|;)", " ", s)
    # A thousands separator, and a decimal comma after "=".
    s <- gsub("(?<![0-9.,])([0-9]{1,3}),([0-9]{3})(?![0-9])", "\\1\\2", s, perl = TRUE)
    s <- gsub("(=\\s*-?[0-9]+),([0-9]{1,2})(?![0-9])", "\\1.\\2", s, perl = TRUE)
    # The confidence level is wording, the "CI" after it is not.
    s <- sframe_nc_blank(s, "\\b(9[059]|99\\.9)%(?= (bootstrap |credible |confidence )?(CI|interval))")
    used <- logical(nchar(s))
    take <- function(pattern, groups, label, symbol = NULL, ignore_case = FALSE) {
      if (ignore_case) pattern <- paste0("(?i)", pattern)
      m <- gregexpr(pattern, s, perl = TRUE)[[1]]
      if (m[1] < 0) return(NULL)
      full <- regmatches(s, list(m))[[1]]
      res <- list()
      for (j in seq_along(m)) {
        for (g in seq_along(groups)) {
          st <- attr(m, "capture.start")[j, groups[g]]
          ln <- attr(m, "capture.length")[j, groups[g]]
          if (st < 1 || ln < 1 || any(used[st:(st + ln - 1)])) next
          used[st:(st + ln - 1)] <<- TRUE
          stat <- trimws(full[j])
          sym <- if (!is.null(symbol)) symbol(stat, g) else sframe_nc_symbol(stat, label)
          res[[length(res) + 1]] <- data.frame(
            line = unname(i), sentence = unname(sent_of[k]), statistic = stat, symbol = sym,
            number = substring(s, st, st + ln - 1), kind = label,
            scope = if (label == "df") s else sframe_nc_scope(s, st),
            stringsAsFactors = FALSE, row.names = NULL)
        }
      }
      if (length(res)) do.call(rbind, res) else NULL
    }
    bound <- function(stat, g) c("interval lower", "interval upper")[g]
    if (table_row[i]) {
      cells <- strsplit(s, "|", fixed = TRUE)[[1]]
      if (any(grepl("^\\s*:?-{2,}:?\\s*$", cells[nzchar(trimws(cells))]))) next
      label_words <- sframe_nc_words(paste(cells[!grepl("[0-9]", cells)], collapse = " "))
      got <- take(paste0("(?<=\\|)\\s*(", num, ")%?\\s*(?=\\|)"), 1, "cell",
                  symbol = function(stat, g) "cell")
      if (!is.null(got)) {
        got$scope <- paste(label_words, collapse = " ")
        out[[length(out) + 1]] <- got
      }
    } else {
      # An interval written in words: "CI ran from 0.42 to 1.36", "CI: 0.42,
      # 1.36" or "CI = 0.42-1.36".
      ci <- "(?:CI|interval)"
      out[[length(out) + 1]] <- take(paste0(ci, ",?\\s+(?:ran |ranged |runs |ranges |went |was |is )?from\\s+(",
                                            num, ")\\s+to\\s+(", num, ")(?![0-9])"), 1:2, "interval", bound)
      out[[length(out) + 1]] <- take(paste0(ci, "\\s*[:=]\\s*(", num, ")\\s*(?:,\\s*|\\s+to\\s+|\\s*-\\s*)(",
                                            num, ")(?![0-9])"), 1:2, "interval", bound)
      out[[length(out) + 1]] <- take(paste0("[^,;=\\[]{0,25}=\\s*(", num, ")(?![0-9])"), 1, "value")
      out[[length(out) + 1]] <- take(paste0("[A-Za-z\u03b1-\u03c9\u00b2]\\s*\\((", num, ")(?:,\\s*", num, ")?\\)\\s*="), 1, "df")
      out[[length(out) + 1]] <- take(paste0("[A-Za-z\u03b1-\u03c9\u00b2]\\s*\\(", num, ",\\s*(", num, ")\\)\\s*="), 1, "df")
      out[[length(out) + 1]] <- take(paste0("\\[(", num, "),\\s*(", num, ")\\]"), 1:2, "interval", bound)
      out[[length(out) + 1]] <- take(paste0("(?<![=<>\\[,0-9.])\\s(", num, ")%"), 1, "percent")
      # A statistic named in words: "the mean was 6.80", "Cohen's d of
      # 0.87", "alpha: .84".
      nm <- names(.sframe_nc_names)
      nm <- nm[order(-nchar(nm))]
      alt <- paste(gsub("([.'-])", "\\\\\\1", nm), collapse = "|")
      out[[length(out) + 1]] <- take(
        paste0("(?<![[:alpha:]])(", alt, ")(?![[:alpha:]])[^0-9=<>;:]{0,40}?(?:\\b(?:was|were|is|of|equals|equalled|equaled)\\s+|:\\s*)(",
               num, ")(?![0-9%])"),
        2, "value", ignore_case = TRUE, symbol = function(stat, g) {
          lead <- tolower(regmatches(stat, regexpr(paste0("(?i)(", alt, ")"), stat, perl = TRUE)))
          unname(.sframe_nc_names[lead])
        })
    }
    # The numbers left unread, apart from wording.
    w <- s
    w <- sframe_nc_blank(w, "(?i)\\b(table|figure|fig\\.|section|chapter|study|hypothesis|appendix|page|step|model|item|question|q|h)\\s*[0-9]+[a-z]?\\b")
    w <- sframe_nc_blank(w, "(<|>|\u2264|\u2265|<=|>=)\\s*-?[0-9]*\\.?[0-9]+")
    w <- sframe_nc_blank(w, "(?<![0-9.])(19|20)[0-9]{2}(?![0-9.])")
    w <- sframe_nc_blank(w, "(?i)\\b[0-9]{1,2}\\s+(january|february|march|april|may|june|july|august|september|october|november|december)\\b")
    w <- sframe_nc_blank(w, "^\\s*[0-9]+[.)]\\s")
    w <- sframe_nc_blank(w, "^#+\\s*[0-9.]+")
    m <- gregexpr("(?<![[:alnum:]_.])-?[0-9]*\\.?[0-9]+(?![[:alnum:]_])", w, perl = TRUE)[[1]]
    if (m[1] > 0) {
      for (j in seq_along(m)) {
        st <- m[j]
        ln <- attr(m, "match.length")[j]
        tok <- substring(w, st, st + ln - 1)
        dig <- regexpr("[0-9.]", tok)
        if (any(used[(st + dig - 1):(st + ln - 1)])) next
        unread[[length(unread) + 1]] <- data.frame(line = unname(i), number = sub("^-", "", tok),
                                                   text = trimws(parts[k]), stringsAsFactors = FALSE)
      }
    }
  }
  out <- out[!vapply(out, is.null, logical(1))]
  unread <- if (length(unread)) do.call(rbind, unread) else
    data.frame(line = integer(0), number = character(0), text = character(0), stringsAsFactors = FALSE)
  if (!length(out)) {
    rows <- data.frame(line = integer(0), sentence = integer(0), statistic = character(0),
                       symbol = character(0), number = character(0), kind = character(0),
                       scope = character(0), stringsAsFactors = FALSE)
    attr(rows, "unread") <- unread
    return(rows)
  }
  rows <- do.call(rbind, out)
  rows <- rows[order(rows$line, rows$sentence), , drop = FALSE]
  rownames(rows) <- NULL
  attr(rows, "unread") <- unread
  rows
}

# The symbol a statistic is printed with, in lower case and without its
# degrees of freedom: "t(58) = 2.10" gives "t", "Scaled \u03c7\u00b2(24) = 19.68" gives
# "\u03c7\u00b2". A percentage is its own symbol.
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
  nr <- x$not_read %||% 0L
  cat("Number check: ", sframe_count_noun(x$checked, "number"), " checked, ",
      x$flagged, " not found in the results, ", sframe_count_noun(nr, "number"), " not read\n", sep = "")
  bad <- x$numbers[!x$numbers$found, , drop = FALSE]
  for (i in seq_len(nrow(bad))) {
    cat(sprintf("  line %d: %s is not in the results (%s)\n", bad$line[i], bad$number[i], bad$statistic[i]))
  }
  if (nr > 0) {
    cat("Numbers the check did not read were not checked. Check them by hand:\n")
    u <- x$unread
    show <- utils::head(seq_len(nrow(u)), 20)
    for (i in show) {
      txt <- u$text[i]
      if (nchar(txt) > 70) txt <- substring(txt, 1, 70)
      cat(sprintf("  line %d: %s (%s)\n", u$line[i], u$number[i], txt))
    }
    if (nrow(u) > 20) cat("  and ", nrow(u) - 20, " more\n", sep = "")
  }
  invisible(x)
}

#' @export
as.data.frame.sframe_number_check <- function(x, ...) x$numbers
