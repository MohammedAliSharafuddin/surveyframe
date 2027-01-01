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

test_that("Quality, Missing data and Reliability say they are working until they draw (91)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("xml2")
  page <- batch6_ui_page()
  for (id in c("quality_output", "missing_output", "reliability_output")) {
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
  # 420 px where the window has room, and in a short window what is left, down to 240 px.
  expect_match(src, "var least = size === 'phone' ? 320 : room < 420 ? Math.max(240, Math.min(320, room)) : 420;", fixed = TRUE)
  expect_match(src, "var h = Math.max(room, least);", fixed = TRUE)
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

test_that("Explore's Select item list gives each label whole (97)", {
  dm <- sframe_demo("matrix_likert", preview = FALSE)
  ch <- sframe_studio_item_choices(dm$instrument$items)
  expect_identical(unname(ch), vapply(dm$instrument$items, `[[`, character(1), "id"))
  expect_true("session: How would you rate each part of the course?" %in% names(ch))
  expect_identical(names(sframe_studio_item_choices(list(list(id = "q9")))), "q9")
  src <- batch6_app_src()
  expect_false(grepl("substr(i$label %||% \"\", 1, 40)", src, fixed = TRUE))
})


test_that("Explore's matrix chart keeps its legend off the bars", {
  src <- batch6_app_src()
  # The legend sat inside the plot at the top right and covered the first
  # bar. It now sits in the top margin, in 1 row.
  expect_false(grepl("args.legend = list(x = \"topright\"", src, fixed = TRUE))
  expect_match(src, "legend(x = mean(usr[1:2]), y = usr[4], xjust = .5, yjust = 0,",
               fixed = TRUE)
  expect_match(src, "horiz = TRUE, bty = \"n\", cex = .8, xpd = TRUE)", fixed = TRUE)
  # Drawn the same way, the legend's lower edge is at or above the plot's
  # top edge, so no bar sits under it.
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  op <- graphics::par(mar = c(4, 9, 3, 1))
  on.exit(graphics::par(op), add = TRUE)
  tab <- matrix(c(3, 5, 9, 17, 14, 2, 6, 11, 15, 12), nrow = 5)
  graphics::barplot(tab, horiz = TRUE, las = 1, border = NA)
  usr <- graphics::par("usr")
  lg <- graphics::legend(x = mean(usr[1:2]), y = usr[4], xjust = .5, yjust = 0,
                         legend = c("Poor", "Fair", "Good", "Very good", "Excellent"),
                         fill = grDevices::grey.colors(5), border = NA,
                         horiz = TRUE, bty = "n", cex = .8, xpd = TRUE)
  expect_gte(lg$rect$top - lg$rect$h, usr[4] - 1e-9)
})

test_that("the builder fits a 573 px laptop window and keeps 420 px in a 768 px one", {
  skip_if_not_installed("V8")
  src <- batch6_app_src()
  a <- regexpr("var room = window.innerHeight", src, fixed = TRUE)
  b <- regexpr("var h = Math.max(room, least);", src, fixed = TRUE)
  expect_true(a > 0 && b > a)
  js <- substr(src, a, b + attr(b, "match.length") - 1L)
  ctx <- V8::v8()
  height_for <- function(inner, size = "laptop", top = 151, bar = 0, below = 16) {
    ctx$eval(sprintf("var window = {innerHeight: %d}, size = '%s', top = %d, bar = %d, below = %d;",
                     inner, size, top, bar, below))
    ctx$eval(js)
    ctx$get("h")
  }
  # 573 px: the builder ends at the window's foot, 151 + 406 + 16 = 573.
  expect_lte(151 + height_for(573) + 16, 573)
  expect_equal(height_for(768), 601)
  expect_gte(height_for(560), 320)
  expect_equal(height_for(480, "phone"), 320)
})
