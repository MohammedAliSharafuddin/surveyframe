# tests/testthat/test-studio-report-no-data.R
#
# Before any data the Report screen opened on Interpret, asked for an
# interpretation of results that did not exist yet and headed each card
# with the block's internal id ("RQ 1: mvws81x"). With no responses it now
# opens on Reproduce and register, Interpret says it needs response data,
# and every card is headed by the plan's own label (RQ n or Check n).

report_ids <- c("mvws81x", "k2p9qrz", "t7hd04a", "b5ne2cw", "q8zx1lm")

# The likert demo with builder-made block ids, and its reliability and item
# checks serving no objective, so the plan labels them Check 1 to Check 3.
report_instrument <- function() {
  ins <- sframe_demo("likert_scale", preview = FALSE)$instrument
  for (i in seq_along(ins$analysis_plan)) ins$analysis_plan[[i]]$id <- report_ids[i]
  for (i in 2:4) ins$analysis_plan[[i]]$objective <- ""
  ins
}

# The text of every element of a class in some HTML.
report_class_text <- function(html, cls) {
  hits <- regmatches(html, gregexpr(paste0('class="', cls, '"[^>]*>[^<]*<'), html))[[1]]
  sub(".*>([^<]*)<$", "\\1", hits)
}

report_tab_sent <- function(sent) {
  vapply(sent("studio-report-tab"), function(m) as.character(m$message$tab), character(1))
}

test_that("with no responses Report opens on Reproduce and register", {
  skip_if_not_installed("shiny")
  studio_save_server({
    tabs <- report_tab_sent(sent)
    expect_true(length(tabs) >= 1L)
    expect_identical(tabs[[length(tabs)]], "reproduce")
  }, instrument = report_instrument(), screen = "export")
})

test_that("with no responses Interpret says it needs data and shows no ids", {
  skip_if_not_installed("shiny")
  studio_save_server({
    html <- paste(output$export_interpretations_ui$html, collapse = "")
    expect_match(html, "Interpret needs response data", fixed = TRUE)
    expect_false(grepl("<textarea", html, fixed = TRUE))
    for (id in report_ids) expect_false(grepl(id, html, fixed = TRUE))
  }, instrument = report_instrument(), screen = "export")
})

test_that("with responses Report opens on Interpret, headed by the plan labels", {
  skip_if_not_installed("shiny")
  studio_save_server({
    tabs <- report_tab_sent(sent)
    expect_identical(tabs[[length(tabs)]], "interpret")
    html <- paste(output$export_interpretations_ui$html, collapse = "")
    expect_identical(report_class_text(html, "card-title"),
                     c("RQ 1", "Check 1", "Check 2", "Check 3", "RQ 2"))
    # The ids stay in attributes the page uses, never in the text it shows.
    expect_false(any(grepl("mvws81x", report_class_text(html, "sf-interp-text"))))
    expect_match(html, 'data-cite="Interpretation of Check 1"', fixed = TRUE)
    expect_false(grepl('data-cite="Interpretation of k2p9qrz"', html, fixed = TRUE))
  }, instrument = report_instrument(),
  responses = sframe_demo("likert_scale", preview = FALSE)$responses,
  screen = "export")
})

test_that("loading responses moves Report to Interpret once", {
  skip_if_not_installed("shiny")
  studio_save_server({
    expect_identical(report_tab_sent(sent), "reproduce")
    srv$rv$responses <- sframe_demo("likert_scale", preview = FALSE)$responses
    session$flushReact()
    expect_identical(report_tab_sent(sent), c("reproduce", "interpret"))
    # New responses over old ones leave the tab the user is on.
    srv$rv$responses <- sframe_demo("likert_scale", preview = FALSE)$responses
    session$flushReact()
    expect_identical(report_tab_sent(sent), c("reproduce", "interpret"))
  }, instrument = report_instrument(), screen = "export")
})

test_that("a result's table names its block by the plan label", {
  src <- strsplit(sframe_installed_text("inst", "shiny", "app.R"), "\n", fixed = TRUE)[[1]]
  from <- grep("^  studio_interp_more <- function", src)
  expect_length(from, 1L)
  body <- paste(src[from:(from + 20L)], collapse = "\n")
  expect_false(grepl("studio_rq_heading", body, fixed = TRUE))
})
