# tests/testthat/test-studio-missing-codebook.R
#
# SurveyStudio had no missing data screen and no codebook screen. Quality
# gave 1 line on missingness, and item missingness, the patterns, the
# listwise n, Little's MCAR test and the codebook were only in R or in the
# report. The Responses stage now holds a Missing data screen and a Codebook
# screen, built from the functions the report calls:
# sframe_missing_data_results(), sframe_respondent_missing_summary() and
# sframe_codebook() with sframe_codebook_items_display().

studio_mc_page <- function() {
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  as.character(htmltools::renderTags(env$ui)$html)
}

studio_mc_text <- function(html) {
  gsub("\\s+", " ", xml2::xml_text(xml2::read_html(paste0("<div>", html, "</div>"))))
}

test_that("the Responses stage holds a Missing data and a Codebook screen", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("xml2")
  screens <- sframe_studio_screens()
  expect_true(all(c("missing", "codebook") %in% screens))
  expect_identical(match("codebook", screens), match("responses", screens) + 1L)
  expect_identical(match("missing", screens), match("quality", screens) + 1L)
  expect_identical(sframe_studio_screen("missing"), "missing")
  expect_identical(sframe_studio_screen("codebook"), "codebook")

  html <- studio_mc_page()
  page <- xml2::read_html(html)
  for (id in c("missing", "codebook")) {
    expect_false(inherits(xml2::xml_find_first(page, sprintf("//div[@id='screen-%s']", id)),
                          "xml_missing"))
  }
  # The sidebar names them, and the sub-tabs take their labels from there.
  nav <- xml2::xml_find_all(page, "//ul[contains(@class,'studio-nav')]//a[@data-tab]")
  labels <- stats::setNames(
    xml2::xml_text(xml2::xml_find_first(nav, ".//span[contains(@class,'nav-label')]")),
    xml2::xml_attr(nav, "data-tab"))
  expect_identical(unname(labels[c("missing", "codebook")]), c("Missing data", "Codebook"))
  expect_identical(names(labels)[names(labels) %in% sframe_studio_screens()],
                   sframe_studio_screens())
  # The Responses stage lists both, so they show as its sub-tabs.
  expect_match(html, "responses: ['responses', 'codebook', 'quality', 'missing', 'dashboard',",
               fixed = TRUE)
})

test_that("Missing data shows the report's tables, the listwise n and the MCAR note", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("xml2")
  d <- sframe_demo("likert_scale", preview = FALSE)
  kept <- sframe_with_exclusions(TRUE, sframe_screen_data(d$responses, d$instrument))
  mr <- sframe_missing_data_results(kept, d$instrument)
  rs <- sframe_respondent_missing_summary(mr)
  studio_save_server({
    session$setInputs(start_demo_pick = "likert_scale", start_demo_btn = 1)
    expect_null(output$missing_gate$html %||% NULL)
    text <- studio_mc_text(paste(output$missing_output$html, collapse = ""))
    for (title in c("Item-wise missingness",
                    "Respondents by the number of items they left unanswered",
                    "Missing-data patterns", "Little's MCAR test")) {
      expect_match(text, title, fixed = TRUE)
    }
    expect_match(text, rs$sentence, fixed = TRUE)
    expect_match(text, sprintf("Uses the %s the plan keeps, as Analyse and Report do.",
                               sframe_count_noun(nrow(kept), "respondent")), fixed = TRUE)
    # Every pattern, by its description, with its count.
    for (k in seq_len(nrow(mr$patterns))) expect_match(text, mr$patterns$description[k], fixed = TRUE)
    # The screen gives the MCAR line the results hold. Without naniar the
    # test is not run, and the screen says what it needs. With naniar it
    # gives the result, or says why the test could not be computed.
    if (isTRUE(mr$mcar$available)) {
      expect_match(text, "Little's MCAR test gave", fixed = TRUE)
    } else {
      expect_match(text, mr$mcar$warning, fixed = TRUE)
    }
    if (!requireNamespace("naniar", quietly = TRUE)) {
      expect_match(text, "needs the naniar package", fixed = TRUE)
    }
    page <- xml2::read_html(paste0("<div>", paste(output$missing_output$html, collapse = ""), "</div>"))
    # Each table scrolls inside its own region, as the other screens' do.
    tabs <- xml2::xml_find_all(page, "//table[contains(@class,'sf-table')]")
    expect_gte(length(tabs), 3)
    wrapped <- xml2::xml_find_all(page, "//div[contains(@class,'sf-scroll')]/table[contains(@class,'sf-table')]")
    expect_identical(length(wrapped), length(tabs))
    # The item table has a row per item column, as the report's does.
    item_rows <- xml2::xml_find_all(tabs[[1]], ".//tbody/tr")
    expect_length(item_rows, nrow(mr$item_missing))
    # The plan's exclusions switched off, every response is used.
    session$setInputs(apply_exclusions = FALSE)
    all_rs <- sframe_respondent_missing_summary(sframe_missing_data_results(d$responses, d$instrument))
    text <- studio_mc_text(paste(output$missing_output$html, collapse = ""))
    expect_match(text, all_rs$sentence, fixed = TRUE)
    expect_false(grepl("the plan keeps", text, fixed = TRUE))
  }, screen = "missing")
})

test_that("Missing data reports Little's MCAR test when naniar gives one", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("xml2")
  # naniar is not installed here, so its result is stood in for, in the
  # shape sframe_mcar_test() returns it.
  local_mocked_bindings(sframe_mcar_test = function(item_data) list(
    available = TRUE, statistic = 31.4567, df = 24L, p_value = 0.1423,
    interpretation = "No evidence against missing completely at random."))
  studio_save_server({
    session$setInputs(start_demo_pick = "likert_scale", start_demo_btn = 1)
    text <- studio_mc_text(paste(output$missing_output$html, collapse = ""))
    expect_match(text, "Little's MCAR test gave χ²(24) = 31.46, p = .142.", fixed = TRUE)
    expect_match(text, "No evidence against missing completely at random.", fixed = TRUE)
    expect_false(grepl("needs the naniar package", text, fixed = TRUE))
  }, screen = "missing")
})

test_that("Missing data and Codebook point to the stage they wait on", {
  skip_if_not_installed("shiny")
  studio_save_server({
    expect_match(paste(output$missing_gate$html, collapse = ""), "No questionnaire is open",
                 fixed = TRUE)
    expect_match(paste(output$codebook_gate$html, collapse = ""), "No questionnaire is open",
                 fixed = TRUE)
  }, screen = "missing")
  d <- sframe_demo("two_group", preview = FALSE)
  studio_save_server({
    expect_match(paste(output$missing_gate$html, collapse = ""), "No responses are loaded",
                 fixed = TRUE)
    # The codebook needs the questionnaire alone.
    expect_null(output$codebook_gate$html %||% NULL)
    expect_match(paste(output$codebook_output$html, collapse = ""), "Survey items", fixed = TRUE)
  }, instrument = d$instrument, screen = "codebook")
})

test_that("Codebook shows the report's item, scale and plan tables", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("xml2")
  d <- sframe_demo("likert_scale", preview = FALSE)
  cb <- sframe_codebook(d$instrument)
  items <- sframe_codebook_items_display(cb)
  expect_gt(nrow(cb$scales_table), 0)
  studio_save_server({
    html <- paste(output$codebook_output$html, collapse = "")
    page <- xml2::read_html(paste0("<div>", html, "</div>"))
    text <- studio_mc_text(html)
    for (title in c("Survey items", "Scale definitions", "Pre-declared analysis plan"))
      expect_match(text, title, fixed = TRUE)
    tabs <- xml2::xml_find_all(page, "//div[contains(@class,'sf-scroll')]/table[contains(@class,'sf-table')]")
    expect_length(tabs, 3)
    # The headings the report prints.
    heads <- xml2::xml_text(xml2::xml_find_all(tabs[[1]], ".//thead//th"))
    expect_identical(heads, c("ID", "Label", "Type", "Response options", "Scale",
                              "Reverse", "Required", "Help text"))
    expect_length(xml2::xml_find_all(tabs[[1]], ".//tbody/tr"), nrow(items))
    for (k in seq_len(nrow(items))) expect_match(text, items$label[k], fixed = TRUE)
    expect_length(xml2::xml_find_all(tabs[[2]], ".//tbody/tr"), nrow(cb$scales_table))
    expect_length(xml2::xml_find_all(tabs[[3]], ".//tbody/tr"), nrow(cb$plan_table))
  }, instrument = d$instrument, screen = "codebook")
})
