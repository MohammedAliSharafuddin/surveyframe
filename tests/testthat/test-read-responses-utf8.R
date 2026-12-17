# tests/testthat/test-read-responses-utf8.R
#
# read_responses() read a CSV in the session's own encoding. In a session
# that is not UTF-8 (LC_ALL=C on Linux, or a Windows-1252 locale) an Arabic
# answer came back as bytes of unknown encoding, did not match its label in
# the instrument, and was listed as a code the choice set does not declare.
# The encoding now comes from the file's bytes. A file whose bytes are not
# UTF-8 is read as Windows-1252 (Latin-1 where Windows-1252 cannot decode
# it) and converted to UTF-8, with a message.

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

# A file as Windows-1252 bytes, written with writeBin() so the session's
# locale plays no part. `parts` mixes ASCII text and raw bytes.
cp1252_csv <- function(...) {
  path <- tempfile(fileext = ".csv")
  writeBin(unlist(lapply(list(...), function(p) if (is.raw(p)) p else charToRaw(p))), path)
  path
}

test_that("a Windows-1252 file is read as Windows-1252 and converted to UTF-8", {
  i <- utf8_instrument()
  # "caf\xe9" is not valid UTF-8.
  path <- cp1252_csv("respondent_id,comment\nr1,caf", as.raw(0xe9), "\n")
  expect_false(sframe_file_is_utf8(path))
  expect_message(
    d <- suppressWarnings(read_responses(path, i, respondent_id = "respondent_id")),
    "read as Windows-1252")
  expect_identical(d$comment, "caf\u00e9")
  expect_identical(Encoding(d$comment), "UTF-8")
  skip_if_not(c_locale_available(), "This platform cannot switch LC_CTYPE to C.")
  d <- suppressMessages(suppressWarnings(read_in_c_locale(path, i)))
  expect_identical(d$comment, "caf\u00e9")
})

test_that("an accented column name in a Windows-1252 file passes the name check", {
  name <- "caf\u00e9"
  i <- sframe_instrument("Accented name", components = list(
    sframe_item(name, "Caf\u00e9", type = "text")))
  # The euro sign is 0x80 in Windows-1252 and a control code in Latin-1.
  path <- cp1252_csv("caf", as.raw(0xe9), "\nna", as.raw(0xef), "ve 5", as.raw(0x80), "\n")
  expect_message(d <- read_responses(path, i), "read as Windows-1252")
  expect_identical(names(d), name)
  expect_identical(Encoding(names(d)), "UTF-8")
  expect_identical(d[[1]], "na\u00efve 5\u20ac")
  skip_if_not(c_locale_available(), "This platform cannot switch LC_CTYPE to C.")
  d <- suppressMessages(read_in_c_locale(path, i))
  expect_identical(names(d), name)
  expect_identical(d[[1]], "na\u00efve 5\u20ac")
})

test_that("a file Windows-1252 cannot decode is read as Latin-1", {
  i <- utf8_instrument()
  # 0x81 has no character in Windows-1252, so only Latin-1 reads it.
  path <- cp1252_csv("respondent_id,comment\nr1,caf", as.raw(0xe9), " ", as.raw(0x81), "\n")
  expect_message(
    d <- suppressWarnings(read_responses(path, i, respondent_id = "respondent_id")),
    "read as Latin-1")
  expect_identical(d$comment, "caf\u00e9 \u0081")
  expect_identical(Encoding(d$comment), "UTF-8")
})

test_that("a UTF-8 file gives no message about its encoding", {
  i <- utf8_instrument()
  for (bom in c(FALSE, TRUE)) {
    msgs <- character(0)
    withCallingHandlers(
      read_responses(utf8_csv(bom), i, respondent_id = "respondent_id"),
      message = function(m) {
        msgs <<- c(msgs, conditionMessage(m))
        invokeRestart("muffleMessage")
      })
    expect_false(any(grepl("Windows-1252|Latin-1", msgs)))
  }
})

test_that("a Windows-1252 file with Excel's sep line reads with its separator", {
  i <- utf8_instrument()
  path <- cp1252_csv("sep=;\nrespondent_id;comment\nr1;caf", as.raw(0xe9), "\n")
  d <- suppressMessages(suppressWarnings(
    read_responses(path, i, respondent_id = "respondent_id")))
  expect_identical(names(d), c("respondent_id", "comment"))
  expect_identical(d$comment, "caf\u00e9")
})

test_that("a Windows-1252 header line is searched for its separator without an error", {
  path <- cp1252_csv("caf", as.raw(0xe9), ";b\nx;y\n")
  expect_identical(sframe_resolve_delim(path), ";")
  prepared <- suppressMessages(sframe_prepare_csv_file(path))
  expect_true(sframe_file_is_utf8(prepared$path))
  expect_identical(sframe_resolve_delim(prepared$path), ";")
})

test_that("the survey page's own CSV, with a BOM, CRLF and no final line break, reads with no warning", {
  i <- utf8_instrument()
  path <- tempfile(fileext = ".csv")
  # Pages exported before 0.4.4 joined lines with CRLF and ended without one.
  body <- enc2utf8(paste0("respondent_id,comment,agree\r\nr1,", utf8_mixed, ",", utf8_yes))
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw(body)), path)
  expect_no_warning(d <- read_responses(path, i, respondent_id = "respondent_id"))
  expect_identical(d$comment, utf8_mixed)
  skip_if_not(c_locale_available(), "This platform cannot switch LC_CTYPE to C.")
  expect_no_warning(d <- read_in_c_locale(path, i))
  expect_identical(d$comment, utf8_mixed)
})
