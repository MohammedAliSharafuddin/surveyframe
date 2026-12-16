# tests/testthat/test-text-direction-bom.R
#
# Arabic answers in the respondent form. Open text boxes carry dir="auto" so
# an answer typed right to left keeps digits and Latin text in their place,
# and the respondent's CSV download starts with a byte order mark so Excel
# reads it as UTF-8. Findings 51 and 53 of the Survey Research 101 walkthrough.

form_text <- function(...) {
  p <- system.file(..., package = "surveyframe")
  skip_if(!nzchar(p) || !file.exists(p), "shipped asset not found")
  paste(readLines(p, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}

test_that("the static survey's text, long-text and Other boxes set dir auto", {
  for (f in list(c("static_survey", "template.html"),
                 c("builder", "survey_builder.html"))) {
    tpl <- do.call(form_text, as.list(f))
    expect_match(tpl, "<input type=\"text\" class=\"inp-std\"[^\n]*\n[^\n]*dir=\"auto\"",
                 info = f[2])
    expect_match(tpl, "<textarea class=\"inp-std\"[^\n]*dir=\"auto\"", info = f[2])
    expect_match(tpl, "class=\"other-txt\"[^\n]*dir=\"auto\"", info = f[2])
  }
})

test_that("the respondent's CSV download starts with a byte order mark", {
  for (f in list(c("static_survey", "template.html"),
                 c("builder", "survey_builder.html"))) {
    tpl <- do.call(form_text, as.list(f))
    expect_match(tpl, "encodeURIComponent('\\uFEFF'+csv)", fixed = TRUE, info = f[2])
  }
})

test_that("a CSV with a byte order mark and Arabic answers reads back intact", {
  ins <- sframe_instrument("Arabic test",
    components = list(sframe_item("comment", "Comment", type = "textarea")))
  answer <- "مثال (B12)"
  path <- tempfile(fileext = ".csv")
  con <- file(path, "wb")
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)),
             charToRaw(enc2utf8(paste0("comment\r\n\"", answer, "\"\r\n")))), con)
  close(con)
  r <- read_responses(path, ins)
  expect_identical(names(r)[1], "comment")
  expect_identical(enc2utf8(r$comment[1]), enc2utf8(answer))
})

test_that("the Shiny survey's text boxes set dir auto", {
  skip_if_not_installed("shiny")
  short <- sframe_item("short", "One word", type = "text")
  long <- sframe_item("long", "Tell us more", type = "textarea")
  for (it in list(short, long)) {
    html <- as.character(sframe_render_input(it, list()))
    expect_match(html, "dir=\"auto\"", fixed = TRUE, info = it$id)
  }
  other <- as.character(sframe_with_other(short, list(), TRUE, shiny::tags$div()))
  expect_match(other, "dir=\"auto\"", fixed = TRUE)
})
