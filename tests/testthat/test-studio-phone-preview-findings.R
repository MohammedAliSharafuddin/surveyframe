# tests/testthat/test-studio-phone-preview-findings.R
#
# Findings from a check of the Studio preview at 500 px. A result table's
# first column broke words letter by letter ("Beha viour al"). The Declared
# plan table on Analyse was cut at the card's edge, with its variable lists in
# 1 tall narrow cell. A greyed button in the bottom bar let the page show
# through it, and Browse CSV file on Responses wrapped onto 3 lines. The help
# on Responses had an Oxford comma, named Open Questionnaire as a screen of
# its own and did not say what Or load the bundled demo opens.

studio_src <- function() sframe_installed_text("inst", "shiny", "app.R")
studio_phone_css <- function() studio_css_media_block(studio_src(), "@media (max-width: 599px) {")

test_that("on a phone a result table breaks only between words and scrolls sideways", {
  phone <- studio_phone_css()
  expect_match(phone, paste0(
    ".studio-main table.sf-result-table th, .studio-main table.sf-result-table td {",
    " word-break: normal; overflow-wrap: normal;"), fixed = TRUE)
})

test_that("on a phone the Declared plan table scrolls sideways with readable cells", {
  phone <- studio_phone_css()
  expect_match(phone, ".studio-main #declared_plan_card .sf-scroll { overflow-x: auto; }", fixed = TRUE)
  expect_match(phone, ".studio-main #declared_plan_card table { width: auto; max-width: none; }", fixed = TRUE)
  expect_match(phone, ".studio-main #declared_plan_card th { white-space: nowrap; }", fixed = TRUE)
  expect_match(phone, ".studio-main #declared_plan_card td { min-width: 8em; }", fixed = TRUE)
  expect_match(phone, ".studio-main #declared_plan_card td:nth-child(3) { min-width: 14em; }", fixed = TRUE)
})

test_that("on a phone a greyed button in the bottom bar is opaque", {
  phone <- studio_phone_css()
  expect_match(phone, paste0(
    ".studio-main .screen.active .sf-dock.disabled, .studio-main .screen.active .sf-dock[disabled],",
    " .studio-main .screen.active .sf-dock:disabled {"), fixed = TRUE)
  rule <- regmatches(phone, regexpr("\\.studio-main \\.screen\\.active \\.sf-dock\\.disabled[^}]*\\}", phone))
  expect_length(rule, 1)
  expect_match(rule, "opacity: 1;", fixed = TRUE)
  expect_match(rule, "color-mix(in srgb, var(--sf-text-3) 65%, var(--sf-surface))", fixed = TRUE)
})

test_that("on a phone Browse CSV file on Responses stays on 1 line", {
  phone <- studio_phone_css()
  expect_match(phone, ".studio-main #screen-responses .btn-file { white-space: nowrap; }", fixed = TRUE)
})

test_that("the Responses help has no Oxford comma and names the menu and the demo", {
  src <- studio_src()
  expect_match(src, "(Microsoft Forms, Qualtrics, Google Forms and similar)", fixed = TRUE)
  expect_false(grepl("Google Forms, and similar", src, fixed = TRUE))
  expect_false(grepl("on the Open Questionnaire screen", src, fixed = TRUE))
  expect_match(src, "Open the matching questionnaire with Open Questionnaire in the \\u22ef More actions menu.",
               fixed = TRUE)
  # The demo the button opens is the input_types demo, whose title is the
  # Visitor experience survey.
  expect_match(src, 'demo <- sframe_demo("input_types", preview = FALSE)', fixed = TRUE)
  expect_identical(sframe_demo("input_types", preview = FALSE)$instrument$meta$title,
                   "Visitor experience survey")
  expect_match(src, paste0(
    "This opens the Visitor experience survey demo with its responses,",
    " in place of the open questionnaire."), fixed = TRUE)
})
