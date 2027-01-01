# tests/testthat/test-newer-format.R
#
# A .sframe file of a newer major format may hold a field this version cannot
# keep. read_sframe() refused it, while SurveyBuilder opened it and dropped
# that field at the next save, and the website's verify page gave it a verdict.
# All 3 refuse it now. The record in the newer file is invented.

newer_text <- function(format = "2.0", ins = sframe_demo("two_group")$instrument) {
  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f))
  write_sframe(ins, f)
  p <- jsonlite::read_json(f)
  p["sframe_format"] <- list(format)
  p$meta$title <- "From a newer surveyframe"
  p$plan_records <- list(list(type = "registration", registry = "osf", date = "2026-12-24",
                              id = "10.17605/OSF.IO/ABCDE", fingerprint = strrep("a", 64)))
  p$hash$value <- ""
  p$hash$value <- sframe_hash_payload(p)
  as.character(jsonlite::toJSON(p, auto_unbox = TRUE, null = "null", digits = NA))
}

test_that("SurveyBuilder refuses a newer format in R's words, and keeps the survey that is open", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  ctx$eval("S.items[0].label = 'A change not saved yet'; setDirty();")
  before <- ctx$eval("JSON.stringify(S)")
  ctx$call("openSframeText", newer_text())
  said <- tail(builder_toasts(ctx), 1)
  expect_identical(said$kind, "err")
  expect_match(said$msg, "This .sframe file uses format 2.0, newer than the 1.0 this version of surveyframe reads.", fixed = TRUE)
  expect_match(said$msg, "Update surveyframe to open it.", fixed = TRUE)
  expect_identical(ctx$eval("JSON.stringify(S)"), before)
  expect_true(ctx$get(V8::JS("dirty")))
  # R refuses the same text with the same first sentence.
  err <- expect_error(read_sframe(text = newer_text()), class = "sframe_error")
  expect_match(conditionMessage(err), "uses format 2.0, newer than the 1.0 this version of surveyframe reads.", fixed = TRUE)
})

test_that("SurveyBuilder opens every format R opens, and no format R refuses", {
  ctx <- builder_context()
  for (format in list("1.0", "1.9", NULL, "2.0", "3.1", "10.0", "1", "two")) {
    text <- newer_text(format)
    r <- tryCatch({
      suppressWarnings(suppressMessages(read_sframe(text = text)))
      TRUE
    }, error = function(e) FALSE)
    ctx$eval("S.meta = { title: 'Open before' };")
    ctx$call("openSframeText", text)
    opened <- identical(ctx$eval("S.meta.title"), "From a newer surveyframe")
    expect_identical(opened, r, info = if (is.null(format)) "no format" else format)
  }
})

test_that("every demo still opens in SurveyBuilder", {
  ctx <- builder_context()
  files <- list.files(system.file("extdata", package = "surveyframe"), "\\.sframe$", recursive = TRUE, full.names = TRUE)
  files <- files[!grepl("tampered", files)]
  expect_gt(length(files), 25L)
  for (f in files) {
    ctx$call("openSframeText", paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n"))
    expect_identical(tail(builder_toasts(ctx), 1)$kind == "err", FALSE, info = basename(f))
    expect_identical(ctx$eval("S.meta.title"), suppressMessages(read_sframe(f))$meta$title, info = basename(f))
  }
})

test_that("the website's verify page gives a newer format no verdict", {
  skip_on_cran()
  page <- test_path("..", "..", "pkgdown", "extra", "verify", "index.html")
  skip_if_not(file.exists(page), "the website source is not here")
  skip_if(!nzchar(Sys.which("node")), "node is not installed")
  inp <- tempfile(fileext = ".json")
  out <- tempfile(fileext = ".json")
  on.exit(unlink(c(inp, out)), add = TRUE)
  texts <- c(newer_text("2.0"), newer_text("two"), newer_text("1.0"), newer_text("1.9"), newer_text(NULL))
  writeLines(jsonlite::toJSON(texts), inp, useBytes = TRUE)
  status <- system2("node", c(shQuote(test_path("fixtures", "canonical", "canon_hash.js")),
                              shQuote(page), "verdict", shQuote(inp), shQuote(out)))
  expect_equal(status, 0L)
  got <- jsonlite::read_json(out)
  expect_identical(vapply(got, function(v) v$verdict, ""), c("refused", "refused", "ok", "ok", "ok"))
  expect_match(got[[1]]$message, "This file uses format 2.0, which this page does not know. The file needs a newer surveyframe.", fixed = TRUE)
})
