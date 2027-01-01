# tests/testthat/test-canonical-form.R
# The canonical form R, SurveyBuilder and the verifier page hash: RFC 8785, the
# JSON Canonicalization Scheme. The cases are shared with the
# JavaScript twins through fixtures/canonical/cases.tsv and run in node.

canon_cases <- function() {
  lines <- readLines(test_path("fixtures", "canonical", "cases.tsv"), encoding = "UTF-8")
  lines <- lines[nzchar(lines) & !startsWith(lines, "#")]
  parts <- strsplit(lines, "\t", fixed = TRUE)
  data.frame(
    id = vapply(parts, `[`, "", 1),
    text = vapply(parts, `[`, "", 2),
    expect = vapply(parts, function(p) if (length(p) >= 3) p[3] else "", ""),
    stringsAsFactors = FALSE)
}

# The expected column writes characters from U+0080 up as \u escapes, which the
# canonical form holds as they are.
canon_unescape <- function(s) {
  m <- gregexpr("\\\\u[0-9a-fA-F]{4}", s)
  regmatches(s, m) <- lapply(regmatches(s, m), function(x) {
    cp <- strtoi(substring(x, 3), 16L)
    ifelse(cp >= 0x80, vapply(cp, intToUtf8, ""), x)
  })
  s
}

canon_r <- function(text) {
  bad <- surveyframe:::sframe_escape_problem(text)
  if (!is.null(bad)) return(list(refused = bad[["kind"]]))
  p <- jsonlite::parse_json(text, simplifyVector = FALSE)
  dup <- surveyframe:::sframe_duplicate_key(p)
  if (!is.null(dup)) return(list(dup = dup[["key"]]))
  if (!is.null(names(p)) && is.list(p$hash)) p$hash$value <- ""
  canon <- surveyframe:::sframe_jcs(p)
  list(canon = canon, hash = surveyframe:::sframe_sha256_json(canon))
}

canon_pages <- function() {
  pages <- c(builder = system.file("builder", "survey_builder.html", package = "surveyframe"),
             verifier = test_path("..", "..", "pkgdown", "extra", "verify", "index.html"))
  pages[file.exists(pages)]
}

canon_node <- function(page, texts, mode = "hash") {
  inp <- tempfile(fileext = ".json")
  out <- tempfile(fileext = ".json")
  on.exit(unlink(c(inp, out)), add = TRUE)
  writeLines(jsonlite::toJSON(texts), inp, useBytes = TRUE)
  status <- system2("node", c(shQuote(test_path("fixtures", "canonical", "canon_hash.js")),
                              shQuote(page), mode, shQuote(inp), shQuote(out)))
  expect_equal(status, 0L)
  jsonlite::read_json(out, simplifyVector = FALSE)
}

skip_if_no_node <- function() {
  skip_if(!nzchar(Sys.which("node")), "node is not installed")
}

canon_instrument <- function() {
  cs <- sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA"))
  it <- lapply(1:4, function(i) sframe_item(paste0("s_", i), paste("Item", i),
                                            type = "likert", choice_set = "ag5",
                                            scale_id = "sat"))
  sc <- sframe_scale("sat", "Satisfaction", items = paste0("s_", 1:4))
  sframe_instrument("Canonical probe", components = c(list(cs, sc), it))
}

test_that("the canonical form follows RFC 8785 on every pinned case", {
  cases <- canon_cases()
  pinned <- cases[nzchar(cases$expect), ]
  expect_gt(nrow(pinned), 30)
  for (i in seq_len(nrow(pinned))) {
    expect_identical(canon_r(pinned$text[i])$canon, canon_unescape(pinned$expect[i]),
                     label = pinned$id[i])
  }
})

test_that("null and {} hash differently, as do numbers apart in the 17th digit", {
  h <- function(t) canon_r(t)$hash
  expect_false(identical(h('{"a":null}'), h('{"a":{}}')))
  expect_false(identical(h('{"a":0.1}'), h('{"a":0.10000000000000002}')))
  expect_false(identical(h('{"a":[]}'), h('{"a":{}}')))
})

test_that("R, SurveyBuilder and the verifier page give 1 hash for every shared case", {
  skip_if_no_node()
  cases <- canon_cases()
  r <- lapply(cases$text, canon_r)
  pages <- canon_pages()
  expect_true("builder" %in% names(pages))
  for (page in names(pages)) {
    js <- canon_node(pages[[page]], cases$text)
    for (i in seq_len(nrow(cases))) {
      expect_identical(js[[i]], r[[i]], label = paste(cases$id[i], page))
    }
  }
})

test_that("the builder and the verifier page carry the same canonical block", {
  pages <- canon_pages()
  skip_if(length(pages) < 2, "the verifier page is not in this tree")
  block <- function(p) {
    x <- paste(readLines(p, encoding = "UTF-8"), collapse = "\n")
    regmatches(x, regexpr("// sframe-canon:begin.*// sframe-canon:end", x))
  }
  expect_length(block(pages[["builder"]]), 1)
  expect_identical(block(pages[["builder"]]), block(pages[["verifier"]]))
})

test_that("a file R writes verifies in both JavaScript twins", {
  skip_if_no_node()
  variants <- list(
    weight_1e7 = function(x) { x$scales[[1]]$weights <- c(1e-7, 1, 1, 1); x },
    weight_small = function(x) { x$scales[[1]]$weights <- c(0.00001, 1, 1, 1); x },
    weight_17 = function(x) { x$scales[[1]]$weights <- c(0.1 + 0.2, 1 / 3, 1, 1); x },
    weight_1e15 = function(x) { x$scales[[1]]$weights <- c(1e15, 1, 1, 1); x },
    html_label = function(x) { x$items[[1]]$label <- "Rate the <b>service</b> </script>"; x },
    line_sep = function(x) { x$items[[1]]$label <- paste0("a", intToUtf8(0x2028), "b"); x },
    na_help = function(x) { x$items[[1]]$help <- NA; x }
  )
  texts <- character(0)
  for (v in names(variants)) {
    f <- tempfile(fileext = ".sframe")
    write_sframe(variants[[v]](canon_instrument()), f)
    expect_true(attr(read_sframe(f), "sframe_verified"), label = v)
    texts[v] <- paste(readLines(f, encoding = "UTF-8"), collapse = "\n")
  }
  stored <- vapply(texts, function(t) jsonlite::parse_json(t)$hash$value, "")
  for (page in canon_pages()) {
    js <- canon_node(page, unname(texts))
    expect_identical(vapply(js, function(r) if (is.null(r$hash)) "" else r$hash, ""), unname(stored))
  }
})

test_that("a file SurveyBuilder saves reads back verified in R", {
  skip_if_no_node()
  base <- paste0(
    '{"sframe_format":"1.0","hash":{"algo":"sha256","value":""},"version":"1.0.0",',
    '"meta":{"title":"T","version":"1.0.0","probe":%s},',
    '"items":[{"id":"q1","label":"L","type":"text","required":false,"reverse":false}],',
    '"choices":[],"scales":[],"branching":[],"checks":[],"analysis_plan":[],',
    '"models":[],"render":{}}')
  tokens <- c("0.30000000000000004", "0.3333333333333333", "0.00001", "0.0000001",
              "1.5e-7", "1e21", "1000000000000000", '"a </script> b"', "null", "{}",
              '{"10":1,"9":2,"":3}')
  sealed <- canon_node(canon_pages()[["builder"]], sprintf(base, tokens), mode = "seal")
  for (i in seq_along(tokens)) {
    f <- tempfile(fileext = ".sframe")
    writeLines(sealed[[i]]$text, f, useBytes = TRUE)
    expect_true(attr(read_sframe(f, validate = FALSE), "sframe_verified"), label = tokens[i])
  }
})

test_that("read_sframe() refuses a file that gives a key twice", {
  f <- tempfile(fileext = ".sframe")
  write_sframe(canon_instrument(), f)
  txt <- paste(readLines(f), collapse = "\n")
  txt <- sub('"items":', '"items": [],\n  "items":', txt, fixed = TRUE)
  writeLines(txt, f)
  expect_error(read_sframe(f), "\"items\" in \\$ appears more than once",
               class = "sframe_import_error")
})

test_that("an NA where the schema allows null reads back verified, elsewhere it is refused", {
  x <- canon_instrument()
  x$items[[1]]$help <- NA
  x$meta$description <- NA_character_
  f <- tempfile(fileext = ".sframe")
  write_sframe(x, f)
  expect_true(attr(read_sframe(f), "sframe_verified"))
  # The schema's meta.authors is an array of strings.
  x$meta$authors <- c("A", NA)
  expect_error(write_sframe(x, tempfile(fileext = ".sframe")),
               "meta.authors holds NA at position 2", class = "sframe_validation_error")
})

test_that("a number JSON cannot hold is refused at write with its field named", {
  x <- canon_instrument()
  x$meta$probe <- Inf
  expect_error(write_sframe(x, tempfile(fileext = ".sframe")), "\\$\\.meta\\.probe is Inf",
               class = "sframe_canonical_error")
})

test_that("a file hashed in the 0.4.3 development form reads with the save-again message", {
  x <- canon_instrument()
  # The 2 forms write 0.00001 as 1e-05 and 0.00001.
  x$scales[[1]]$weights <- c(0.00001, 1, 1, 1)
  f <- tempfile(fileext = ".sframe")
  surveyframe:::sframe_in_form("dev", function() write_sframe(x, f))
  expect_message(y <- read_sframe(f), "Save it again", class = "sframe_locale_order_hash")
  expect_true(attr(y, "sframe_verified"))
  g <- tempfile(fileext = ".sframe")
  write_sframe(y, g)
  expect_no_message(read_sframe(g), class = "sframe_locale_order_hash")
})

test_that("read_sframe() refuses an escaped NUL or a lone surrogate", {
  f <- tempfile(fileext = ".sframe")
  x <- canon_instrument()
  x$items[[1]]$label <- "abcXdef"
  write_sframe(x, f)
  txt <- paste(readLines(f, encoding = "UTF-8"), collapse = "\n")
  # jsonlite cut "abc\u0000def" to "abc", so a change after the NUL kept the hash.
  writeLines(sub("abcXdef", "abc\\u0000xyz", txt, fixed = TRUE), f)
  expect_error(read_sframe(f), "U\\+0000", class = "sframe_import_error")
  writeLines(sub("abcXdef", "abc\\ud800def", txt, fixed = TRUE), f)
  expect_error(read_sframe(f), "lone surrogate", class = "sframe_import_error")
  # An escaped backslash before u0000 is plain text, refused only as an edit.
  writeLines(sub("abcXdef", "abc\\\\u0000def", txt, fixed = TRUE), f)
  expect_error(read_sframe(f), "Integrity check failed", class = "sframe_import_error")
})

test_that("a field with an empty name is refused at write with its path", {
  # jsonlite wrote {"":3} beside a named field as {"3":3}, and alone as [3],
  # so a file read with an empty key changed on writing, with no amendment.
  f <- tempfile(fileext = ".sframe")
  write_sframe(canon_instrument(), f)
  p <- jsonlite::read_json(f, simplifyVector = FALSE)
  p$meta$custom <- jsonlite::parse_json('{"a":1,"":3}', simplifyVector = FALSE)
  p$hash$value <- surveyframe:::sframe_hash_payload(p, parsed = TRUE)
  g <- tempfile(fileext = ".sframe")
  writeLines(surveyframe:::sframe_jcs(p), g, useBytes = TRUE)
  x <- read_sframe(g)
  expect_true(attr(x, "sframe_verified"))
  expect_identical(sort(names(x$meta$custom)), c("", "a"))
  expect_error(write_sframe(x, tempfile(fileext = ".sframe")),
               "The field at \\$\\.meta\\.custom\\[1\\] has an empty name",
               class = "sframe_canonical_error")
  y <- canon_instrument()
  y$meta$custom <- stats::setNames(list(3), "")
  expect_error(write_sframe(y, tempfile(fileext = ".sframe")),
               "\\$\\.meta\\.custom\\[1\\] has an empty name", class = "sframe_canonical_error")
})

# The content fingerprint of each text, from the function a page ships:
# sframeContentHash() in SurveyBuilder and contentHash() in the verifier page.
canon_fingerprints <- function(page, texts) {
  inp <- tempfile(fileext = ".json")
  out <- tempfile(fileext = ".json")
  on.exit(unlink(c(inp, out)), add = TRUE)
  writeLines(jsonlite::toJSON(texts), inp, useBytes = TRUE)
  status <- system2("node", c(shQuote(test_path("fixtures", "canonical", "content_hash.js")),
                              shQuote(page), shQuote(inp), shQuote(out)))
  expect_equal(status, 0L)
  unlist(jsonlite::read_json(out))
}

test_that("a record added, changed or removed leaves 1 fingerprint in R, SurveyBuilder and the verifier page", {
  skip_on_cran()
  skip_if_no_node()
  plain <- read_sframe(test_path("fixtures", "plan_date", "plan.sframe"))
  receipt <- sframe_add_receipt(plain, test_path("fixtures", "plan_date", "freetsa.tsr"))
  both <- sframe_add_registration(receipt, "osf", id = "10.17605/OSF.IO/ABCDE", date = "2026-12-24")
  changed <- both
  changed$plan_records[[2]]$id <- "10.5281/zenodo.1234567"
  rv <- sframe_review(plain, NULL, "accept", "2027-01-12", comments = "Clear.")
  pilot <- sframe_pilot(plain, 12, 11 / 12, "2027-01-20")
  versions <- list(plain, receipt, both, changed, sframe_drop_plan_record(both, 1),
                   sframe_add_record(plain, rv), sframe_add_record(sframe_add_record(both, rv), pilot),
                   sframe_add_record(plain, pilot))
  n <- length(versions)
  texts <- vapply(versions, function(x) {
    f <- tempfile(fileext = ".sframe")
    on.exit(unlink(f))
    write_sframe(x, f)
    paste(readLines(f, encoding = "UTF-8"), collapse = "\n")
  }, character(1))
  fp <- surveyframe:::sframe_content_hash(plain)
  expect_identical(vapply(versions, surveyframe:::sframe_content_hash, ""), rep(fp, n))
  for (page in canon_pages()) {
    expect_identical(canon_fingerprints(page, texts), rep(fp, n), label = basename(dirname(page)))
  }
  # The file's own hash covers the records, so each file has another.
  stored <- vapply(texts, function(t) jsonlite::parse_json(t)$hash$value, "", USE.NAMES = FALSE)
  expect_length(unique(stored), n)
  # Each verifies on the page, format 2.0 included.
  page <- test_path("..", "..", "pkgdown", "extra", "verify", "index.html")
  skip_if_not(file.exists(page), "the website source is not here")
  expect_identical(vapply(canon_node(page, texts, mode = "verdict"), function(v) v$verdict %||% "", ""), rep("ok", n))
})

test_that("every demo has R's fingerprint in SurveyBuilder and on the verifier page", {
  skip_on_cran()
  skip_if_no_node()
  files <- list.files(system.file("extdata", package = "surveyframe"), "\\.sframe$", recursive = TRUE, full.names = TRUE)
  files <- files[!grepl("tampered", files)]
  texts <- vapply(files, function(f) paste(readLines(f, encoding = "UTF-8"), collapse = "\n"), "", USE.NAMES = FALSE)
  r <- vapply(files, function(f) surveyframe:::sframe_content_hash(suppressMessages(read_sframe(f))), "", USE.NAMES = FALSE)
  for (page in canon_pages()) expect_identical(canon_fingerprints(page, texts), r, label = basename(dirname(page)))
})
