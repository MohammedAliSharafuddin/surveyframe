# tests/testthat/test-batch6-ui.R
# Walkthrough findings 91, 92, 93, 95, 96 and 97: what Studio shows while a
# screen works, the MCAR line in the browser build, the Quality count, a
# download link Shiny has not bound yet, the editor at laptop height and
# text cut short at laptop width.

batch6_ui_env <- function() {
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  env
}
batch6_ui_page <- function(env = batch6_ui_env()) {
  xml2::read_html(as.character(htmltools::renderTags(env$ui)$html))
}
batch6_app_src <- function() {
  paste(readLines(system.file("shiny", "app.R", package = "surveyframe"),
                  warn = FALSE), collapse = "\n")
}

test_that("Quality and Missing data say they are working until they draw (91)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("xml2")
  page <- batch6_ui_page()
  for (id in c("quality_output", "missing_output")) {
    hint <- xml2::xml_find_first(page, sprintf(
      "//div[@id='%s']/p[contains(@class,'studio-pending')]", id))
    expect_false(inherits(hint, "xml_missing"), label = id)
    expect_identical(xml2::xml_attr(hint, "role"), "status")
    expect_match(xml2::xml_text(hint), "first time", fixed = TRUE)
  }
})

test_that("the browser build's MCAR line asks for no install (92)", {
  local_mocked_bindings(sframe_has_package = function(package) FALSE)
  old <- options(surveyframe.webr = TRUE)
  on.exit(options(old), add = TRUE)
  m <- sframe_mcar_test(data.frame(a = c(1, NA, 3), b = c(2, 3, NA)))
  expect_false(m$available)
  expect_no_match(m$warning, "install.packages", fixed = TRUE)
  expect_match(m$warning, "browser version of SurveyStudio", fixed = TRUE)
  options(surveyframe.webr = FALSE)
  m <- sframe_mcar_test(data.frame(a = c(1, NA, 3), b = c(2, 3, NA)))
  expect_match(m$warning, "install.packages(\"naniar\")", fixed = TRUE)
})

test_that("Quality counts answer columns, not items (93)", {
  src <- batch6_app_src()
  expect_match(src, "stat_box(qr$summary$n_items, \"Answer columns\")", fixed = TRUE)
  expect_no_match(src, "stat_box(qr$summary$n_items, \"Items\")", fixed = TRUE)
})

test_that("a download link Shiny has not bound looks disabled (95)", {
  src <- batch6_app_src()
  expect_match(src, ".studio-main a.btn.shiny-download-link[aria-disabled='true']", fixed = TRUE)
  expect_match(src, "outputOptions(output, \"collect_gs_dl\", suspendWhenHidden = FALSE)", fixed = TRUE)
})

test_that("the editor keeps 420 px at laptop width, and the canvas bar 1 row (96)", {
  src <- batch6_app_src()
  expect_match(src, "var least = size === 'phone' ? 320 : 420;", fixed = TRUE)
  html <- paste(readLines(system.file("builder", "survey_builder.html", package = "surveyframe"),
                          warn = FALSE), collapse = "\n")
  expect_match(html, "html:not([data-size=\"phone\"]) .cv-pv-bar{flex-wrap:nowrap}", fixed = TRUE)
  expect_match(html, "html:not([data-size=\"phone\"]) .cv-pv-bar #cvPvT{flex:1 1 0;min-width:0}", fixed = TRUE)
})

test_that("text at laptop width shows whole (97)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("xml2")
  src <- batch6_app_src()
  # The file name sits under the Browse button, at the card's width.
  expect_match(src, "#start_open .input-group { display: flex; flex-direction: column;", fixed = TRUE)
  expect_match(src, "#amendment_log_table td:first-child { white-space: nowrap; }", fixed = TRUE)
  expect_match(src, "selectInput(\"dash_item_sel\", \"Select item\", choices = ch, width = \"100%\")",
               fixed = TRUE)
  # The laptop rules come before the phone block, so a phone still hides
  # the file name box.
  expect_lt(regexpr("#start_open .input-group { display: flex", src, fixed = TRUE),
            regexpr("#start_open .input-group .form-control { display: none; }", src, fixed = TRUE))
})
