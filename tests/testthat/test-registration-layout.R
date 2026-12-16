# tests/testthat/test-registration-layout.R
#
# The registration answers are set as a document: a cover table with the
# hash, one box for the questions the registry's form answers from its own
# lists, each question numbered with the registry's prompt under it, and
# tables for the questionnaire, the indices, the models and the inference
# criteria. The "Asks:" lines and the run-in labels of the old layout are
# gone, and a citation typed as plain text reaches the reference list.

layout_instrument <- function() {
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  ins$study$problem <- "Students now use AI tools widely (Davis, 1989)."
  ins$references <- list(list(id = "davis_1989", type = "article-journal",
    title = "Perceived usefulness, perceived ease of use, and user acceptance of information technology",
    author = list(list(family = "Davis", given = "Fred D.")),
    issued = list(`date-parts` = list(list(1989L))),
    `container-title` = "MIS Quarterly", volume = "13", issue = "3", page = "319-340"))
  ins
}

osf_html <- function(ins) {
  out <- tempfile(fileext = ".html")
  suppressMessages(sframe_registration_answers(ins, "osf", output_file = out, format = "html"))
  paste(readLines(out, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}

test_that("the cover table carries the study, the version and the full hash", {
  ins <- layout_instrument()
  h <- osf_html(ins)
  expect_match(h, "<table class=\"sf-cover\">", fixed = TRUE)
  expect_match(h, paste0("<code class=\"sf-hash\">", surveyframe:::sframe_hash_value(ins), "</code>"), fixed = TRUE)
  expect_match(h, "<th>Questionnaire</th><td>Version ", fixed = TRUE)
  expect_false(grepl("live form on \\d{4}-\\d{2}-\\d{2}", h))
})

test_that("the questionnaire is a table with a note for the rating scale", {
  ins <- layout_instrument()
  h <- osf_html(ins)
  expect_match(h, "<table class=\"sf-t items\">", fixed = TRUE)
  expect_match(h, "<th>Response options</th>", fixed = TRUE)
  ids <- vapply(Filter(function(it) !(it$type %in% c("section_break", "text_block")), ins$items),
                function(it) it$id, character(1))
  for (id in ids) expect_match(h, paste0("<td><code>", id, "</code></td>"), fixed = TRUE)
  expect_false(grepl("Measured variables: ", h, fixed = TRUE))
})

test_that("the form box lists each question the form answers from a list, once", {
  h <- osf_html(layout_instrument())
  box <- regmatches(h, regexpr("<aside class=\"sf-form\">.*?</aside>", h))
  for (q in c("License", "Subject", "Tags", "Foreknowledge of data or evidence", "Study type",
              "Blinding of experimental treatments")) {
    expect_match(box, paste0(q, "</dt>"), fixed = TRUE)
  }
  body <- sub(".*</aside>", "", h)
  expect_false(grepl("<h3><span class=\"sf-qn\">Q10</span>", body, fixed = TRUE))
})

test_that("a citation typed as plain text is listed in the references", {
  h <- osf_html(layout_instrument())
  refs <- sub(".*<h2>References</h2>", "", h)
  expect_match(refs, "Davis, F. D. (1989)", fixed = TRUE)
})

test_that("AsPredicted keeps its own numbering and every registry writes Markdown", {
  ins <- layout_instrument()
  out <- tempfile(fileext = ".html")
  suppressMessages(sframe_registration_answers(ins, "aspredicted", output_file = out, format = "html"))
  h <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(h, "<h3>1) Data collection</h3>", fixed = TRUE)
  expect_false(grepl("sf-qn\">Q", h, fixed = TRUE))
  for (r in c("generic", "osf", "aspredicted")) {
    md <- tempfile(fileext = ".md")
    suppressMessages(sframe_registration_answers(ins, r, output_file = md, format = "md"))
    txt <- paste(readLines(md, warn = FALSE), collapse = "\n")
    expect_match(txt, surveyframe:::sframe_hash_value(ins), fixed = TRUE, info = r)
    expect_false(grepl("Asks:", txt, fixed = TRUE), info = r)
  }
})
