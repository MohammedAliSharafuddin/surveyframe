# tests/testthat/test-studio-result-table-wrap.R
#
# Result tables in SurveyStudio broke numbers inside themselves at 1440 px
# ("3.2" over "2", "<.00" over "1"), since every cell could break at any
# character. On a phone a result table of 5 columns or fewer was set as
# stacked cards, which shrank it to a column about 90 px wide with its note 1
# word to a line. A number cell now never breaks, a result table keeps its
# rows and scrolls sideways in its own box, and on a phone its note takes
# the full width.

studio_src <- function() sframe_installed_text("inst", "shiny", "app.R")

# studio_scroll() and studio_result_table_tag() from the app, run against the
# package's own functions.
studio_table_fns <- function() {
  txt <- strsplit(studio_src(), "\n", fixed = TRUE)[[1]]
  grab <- function(name) {
    from <- grep(paste0("^", name, " <- function"), txt)[1]
    to <- from - 1L + which(txt[from:length(txt)] == "}")[1]
    paste(txt[from:to], collapse = "\n")
  }
  env <- new.env(parent = asNamespace("surveyframe"))
  env$tags <- htmltools::tags
  env$HTML <- htmltools::HTML
  env$tagList <- htmltools::tagList
  eval(parse(text = grab("studio_scroll")), envir = env)
  eval(parse(text = grab("studio_result_table_tag")), envir = env)
  env
}

test_that("a number cell in a result table never breaks inside itself", {
  src <- studio_src()
  expect_match(src, "      table.sf-table td.num { white-space: nowrap; overflow-wrap: normal; }", fixed = TRUE)
  # The rule holds at every width, not only on a phone.
  phone <- studio_css_media_block(src, "@media (max-width: 599px) {")
  expect_false(grepl("td.num { white-space: nowrap", phone, fixed = TRUE))
  # Text cells may still wrap, as before.
  expect_match(src, ".sf-table td { padding: 8px 12px; border: none; vertical-align: top; overflow-wrap: anywhere; }",
               fixed = TRUE)
})

test_that("the numbers of a descriptives table and a p value sit in number cells", {
  env <- studio_table_fns()
  tbl <- data.frame(Variable = c("Perceived usefulness", "Ease of use"),
                    n = c(128L, 128L), M = c(3.2234, 4.4312), SD = c(0.8123, 0.6611),
                    p = c(0.0004, 0.2), stringsAsFactors = FALSE)
  html <- as.character(env$studio_result_table_tag(tbl, "Descriptives"))
  expect_match(html, 'class="sf-table sf-result-table"', fixed = TRUE)
  cells <- regmatches(html, gregexpr("<td[^>]*>[^<]*</td>", html))[[1]]
  num <- cells[grepl('class="num"', cells, fixed = TRUE)]
  text <- cells[!grepl('class="num"', cells, fixed = TRUE)]
  expect_true(any(grepl(">3.22<", num, fixed = TRUE)))
  expect_true(any(grepl(">&lt;.001<", num, fixed = TRUE)))
  expect_true(any(grepl(">Perceived usefulness<", text, fixed = TRUE)))
})

test_that("on a phone a result table keeps its rows and scrolls, with its note at full width", {
  src <- studio_src()
  expect_match(src, "            var t = $(this);\n            if (t.hasClass('sf-result-table')) return;", fixed = TRUE)
  phone <- studio_css_media_block(src, "@media (max-width: 599px) {")
  expect_match(phone, ".studio-main .sf-table-block { width: auto; }", fixed = TRUE)
  # The base rule comes later in the sheet, so the phone rule names
  # .studio-main to outweigh it.
  expect_gt(regexpr("      .sf-table-block { width: fit-content;", src, fixed = TRUE),
            regexpr(".studio-main .sf-table-block { width: auto; }", src, fixed = TRUE))
  # The table scrolls inside its own box.
  expect_match(src, ".sf-scroll { max-width: 100%; overflow-x: auto; }", fixed = TRUE)
  expect_match(src, 'studio_scroll <- function(table, label) {\n  tags$div(class = "sf-scroll", tabindex = "0", role = "region",',
               fixed = TRUE)
})
