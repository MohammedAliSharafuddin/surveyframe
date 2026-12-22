# R/text_normalise.R
# Puts open text in one form before it is counted, so the same word typed
# 2 ways counts once. 3 things differ between keyboards and phones:
#   apostrophes: U+2019 and U+2018 (curly) and U+02BC (modifier letter)
#     become the straight apostrophe the tokeniser keeps inside words;
#   composed and decomposed letters: "e" with an acute accent is 1 code
#     point on most keyboards and 2 (e followed by a combining accent) on
#     others, so text is put in Unicode normalisation form C;
#   zero-width joiners: U+200C and U+200D are part of Persian and Indic
#     words, and the tokeniser keeps them (see .sframe_tokenise()).
# Form C is computed here from the tables in R/text_nfc_tables.R, so results do
# not depend on whether stringi or utf8 is installed.

.sframe_text_apostrophes <- "[\u2018\u2019\u02BC]"
# Joiners kept inside words. One that does not follow a letter or mark is
# dropped, since it then joins nothing (an emoji sequence, for one, once
# the emoji are removed).
.sframe_text_joiners <- "\u200C\u200D"
.sframe_text_stray_joiner <- "(?<![\\p{L}\\p{M}\u200C\u200D])[\u200C\u200D]+"
# A combining mark with no letter before it carries nothing once the
# emoji or symbol it sat on is removed, as an emoji variation selector
# (U+FE0F) does. Variation selectors are dropped wherever they stand.
.sframe_text_stray_marks <- "(?<![\\p{L}\\p{N}\\p{M}\u200C\u200D])\\p{M}+|[\uFE00-\uFE0F]"

.sframe_nfc_trigger <- local({
  hex <- function(x) sprintf("\\x{%X}", x)
  lo <- .sframe_nfc_trigger_lo
  hi <- .sframe_nfc_trigger_hi
  parts <- ifelse(lo == hi, hex(lo), paste0(hex(lo), "-", hex(hi)))
  paste0("[", paste(parts, collapse = ""), "]")
})
.sframe_nfc_dec_start <- cumsum(c(1L, utils::head(.sframe_nfc_dec_len, -1L)))
.sframe_nfc_pair_key <- .sframe_nfc_pair_first * 2097152 + .sframe_nfc_pair_second

.sframe_nfc_class <- function(cp) {
  i <- match(cp, .sframe_nfc_ccc_cp)
  out <- .sframe_nfc_ccc_class[i]
  out[is.na(out)] <- 0L
  out
}

# The primary composite of 2 code points, or NA. Hangul syllables are
# composed by the formula in the Unicode Standard, section 3.12.
.sframe_nfc_compose_pair <- function(a, b) {
  if (a >= 0x1100L && a <= 0x1112L && b >= 0x1161L && b <= 0x1175L) {
    return(0xAC00L + ((a - 0x1100L) * 21L + (b - 0x1161L)) * 28L)
  }
  if (a >= 0xAC00L && a <= 0xD7A3L && (a - 0xAC00L) %% 28L == 0L &&
      b >= 0x11A8L && b <= 0x11C2L) {
    return(a + (b - 0x11A7L))
  }
  i <- match(a * 2097152 + b, .sframe_nfc_pair_key)
  if (is.na(i)) NA_integer_ else .sframe_nfc_pair_comp[i]
}

.sframe_nfc_one <- function(s) {
  cps <- utf8ToInt(s)
  if (length(cps) == 0L || anyNA(cps)) return(s)
  # Full canonical decomposition.
  pieces <- as.list(cps)
  i <- match(cps, .sframe_nfc_dec_from)
  for (k in which(!is.na(i))) {
    st <- .sframe_nfc_dec_start[i[k]]
    pieces[[k]] <- .sframe_nfc_dec_flat[st:(st + .sframe_nfc_dec_len[i[k]] - 1L)]
  }
  for (k in which(cps >= 0xAC00L & cps <= 0xD7A3L)) {
    s_index <- cps[k] - 0xAC00L
    t <- s_index %% 28L
    jamo <- c(0x1100L + s_index %/% 588L, 0x1161L + (s_index %% 588L) %/% 28L)
    pieces[[k]] <- if (t > 0L) c(jamo, 0x11A7L + t) else jamo
  }
  d <- unlist(pieces, use.names = FALSE)
  cls <- .sframe_nfc_class(d)
  # Canonical order: each run of marks sorted by combining class, keeping
  # the typed order within a class.
  runs <- rle(cls > 0L)
  ends <- cumsum(runs$lengths)
  starts <- ends - runs$lengths + 1L
  for (r in which(runs$values & runs$lengths > 1L)) {
    idx <- starts[r]:ends[r]
    o <- order(cls[idx], method = "radix")
    d[idx] <- d[idx][o]
    cls[idx] <- cls[idx][o]
  }
  # Canonical composition.
  n <- length(d)
  out <- integer(n)
  out[1L] <- d[1L]
  out_n <- 1L
  starter_pos <- if (cls[1L] == 0L) 1L else NA_integer_
  last_class <- if (cls[1L] == 0L) 0L else 256L
  if (n > 1L) for (k in 2:n) {
    ch <- d[k]
    ch_class <- cls[k]
    comp <- if (is.na(starter_pos)) NA_integer_ else .sframe_nfc_compose_pair(out[starter_pos], ch)
    if (!is.na(comp) && (last_class < ch_class || last_class == 0L) &&
        !(last_class == 0L && out_n > starter_pos)) {
      out[starter_pos] <- comp
    } else {
      if (ch_class == 0L) starter_pos <- out_n + 1L
      last_class <- ch_class
      out_n <- out_n + 1L
      out[out_n] <- ch
    }
  }
  intToUtf8(out[seq_len(out_n)])
}

# Unicode normalisation form C, for a character vector.
sframe_text_nfc <- function(x) {
  x <- enc2utf8(as.character(x))
  # ASCII text is already in form C, and the pattern needs UTF-8 input.
  need <- !is.na(x) & grepl("[\x80-\xff]", x, useBytes = TRUE)
  if (any(need)) need[need] <- grepl(.sframe_nfc_trigger, x[need], perl = TRUE)
  if (any(need)) x[need] <- vapply(x[need], .sframe_nfc_one, "", USE.NAMES = FALSE)
  x
}

# The form every text method counts: apostrophes straightened and letters
# composed.
sframe_text_normalise <- function(x) {
  x <- sframe_text_nfc(x)
  gsub(.sframe_text_apostrophes, "'", x, perl = TRUE)
}
