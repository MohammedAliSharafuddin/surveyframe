# tests/testthat/test-read-responses-utf8.R
#
# read_responses() read a CSV in the session's own encoding. In a session
# that is not UTF-8 (LC_ALL=C on Linux, or a Windows-1252 locale) an Arabic
# answer came back as bytes of unknown encoding, did not match its label in
# the instrument, and was listed as a code the choice set does not declare.
# The encoding now comes from the file's bytes. A Windows-1252 file still
# reads as before.

utf8_yes <- "\u0646\u0639\u0645"
utf8_no <- "\u0644\u0627"
utf8_mixed <- "\u0646\u0639\u0645 (B12)"

utf8_instrument <- function() {
  sframe_instrument(
    "Arabic",
    components = list(
      sframe_choice_set("yn", c(utf8_yes, utf8_no), c(utf8_yes, utf8_no)),
      sframe_item("comment", "\u062a\u0639\u0644\u064a\u0642", type = "text"),
      sframe_item("agree", "\u0645\u0648\u0627\u0641\u0642",
                  type = "single_choice", choice_set = "yn")
    )
  )
}

# The file is written as raw bytes, so the session's locale plays no part.
utf8_csv <- function(bom = FALSE) {
  text <- paste0(
    "respondent_id,comment,agree\n",
    "r1,", utf8_mixed, ",", utf8_yes, "\n",
    "r2,", utf8_no, ",", utf8_no, "\n")
  path <- tempfile(fileext = ".csv")
  writeBin(c(if (bom) as.raw(c(0xef, 0xbb, 0xbf)), charToRaw(enc2utf8(text))), path)
  path
}

# TRUE when this platform can set LC_CTYPE to C, a locale that is not UTF-8.
c_locale_available <- function() {
  old <- Sys.getlocale("LC_CTYPE")
  on.exit(suppressWarnings(Sys.setlocale("LC_CTYPE", old)), add = TRUE)
  ok <- suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  nzchar(ok) && !isTRUE(l10n_info()[["UTF-8"]])
}

# Reads with LC_CTYPE set to C, the locale put back afterwards.
read_in_c_locale <- function(path, instrument) {
  old <- Sys.getlocale("LC_CTYPE")
  on.exit(suppressWarnings(Sys.setlocale("LC_CTYPE", old)), add = TRUE)
  suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  read_responses(path, instrument, respondent_id = "respondent_id")
}

expect_utf8_responses <- function(d) {
  expect_identical(names(d), c("respondent_id", "comment", "agree"))
  expect_identical(d$comment, c(utf8_mixed, utf8_no))
  expect_identical(d$agree, c(utf8_yes, utf8_no))
  expect_true(all(Encoding(d$comment) == "UTF-8"))
  expect_true(all(Encoding(d$agree) == "UTF-8"))
  expect_equal(nrow(attr(d, "sframe_problems")), 0L)
}

test_that("Arabic answers read as UTF-8 in the session's own locale", {
  i <- utf8_instrument()
  for (bom in c(FALSE, TRUE)) {
    expect_no_warning(d <- read_responses(utf8_csv(bom), i, respondent_id = "respondent_id"))
    expect_utf8_responses(d)
  }
})

test_that("Arabic answers read as UTF-8 and match their labels in a C locale", {
  skip_if_not(c_locale_available(), "This platform cannot switch LC_CTYPE to C.")
  i <- utf8_instrument()
  for (bom in c(FALSE, TRUE)) {
    expect_no_warning(d <- read_in_c_locale(utf8_csv(bom), i))
    expect_utf8_responses(d)
  }
})

test_that("an Arabic column name keeps its bytes and loses only the byte order mark", {
  name <- "\u0633\u0624\u0627\u0644"
  i <- sframe_instrument("Arabic name", components = list(
    sframe_item(name, "\u0633\u0624\u0627\u0644", type = "text")))
  path <- tempfile(fileext = ".csv")
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)),
             charToRaw(enc2utf8(paste0(name, "\n", utf8_mixed, "\n")))), path)
  expect_no_warning(d <- read_responses(path, i))
  expect_identical(names(d), name)
  expect_identical(Encoding(names(d)), "UTF-8")
  expect_identical(d[[1]], utf8_mixed)
  skip_if_not(c_locale_available(), "This platform cannot switch LC_CTYPE to C.")
  expect_no_warning(d <- read_in_c_locale(path, i))
  expect_identical(names(d), name)
  expect_identical(d[[1]], utf8_mixed)
})

test_that("a Windows-1252 file still reads, its bytes kept as written", {
  i <- utf8_instrument()
  path <- tempfile(fileext = ".csv")
  # "caf\xe9" is not valid UTF-8, so the file is read as before.
  writeBin(c(charToRaw("respondent_id,comment\nr1,caf"), as.raw(0xe9), charToRaw("\n")), path)
  expect_false(sframe_file_is_utf8(path))
  d <- suppressWarnings(read_responses(path, i, respondent_id = "respondent_id"))
  expect_identical(charToRaw(d$comment), as.raw(c(0x63, 0x61, 0x66, 0xe9)))
  expect_identical(Encoding(d$comment), "unknown")
  skip_if_not(c_locale_available(), "This platform cannot switch LC_CTYPE to C.")
  d <- suppressWarnings(read_in_c_locale(path, i))
  expect_identical(charToRaw(d$comment), as.raw(c(0x63, 0x61, 0x66, 0xe9)))
})

test_that("a Windows-1252 header line is searched for its separator without an error", {
  path <- tempfile(fileext = ".csv")
  writeBin(c(charToRaw("caf"), as.raw(0xe9), charToRaw(";b\nx;y\n")), path)
  expect_identical(sframe_resolve_delim(path), ";")
  expect_identical(sframe_prepare_csv_file(path)$path, path)
})

test_that("the survey page's own CSV, with a BOM, CRLF and no final line break, reads with no warning", {
  i <- utf8_instrument()
  path <- tempfile(fileext = ".csv")
  # toCsv() in the survey page joins lines with CRLF and ends without one.
  body <- enc2utf8(paste0("respondent_id,comment,agree\r\nr1,", utf8_mixed, ",", utf8_yes))
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw(body)), path)
  expect_no_warning(d <- read_responses(path, i, respondent_id = "respondent_id"))
  expect_identical(d$comment, utf8_mixed)
  skip_if_not(c_locale_available(), "This platform cannot switch LC_CTYPE to C.")
  expect_no_warning(d <- read_in_c_locale(path, i))
  expect_identical(d$comment, utf8_mixed)
})
