# tests/testthat/test-studio-demo-no-saved.R
# In a demo, Design shows no "Saved" beside the "Demo, not saved" badge
# (finding 72). The rule must beat the jQuery toggle's inline display.

test_that("Design hides Saved while the demo banner is on the page", {
  app <- readLines(system.file("shiny", "app.R", package = "surveyframe"),
                   warn = FALSE, encoding = "UTF-8")
  expect_true(any(grepl(
    ".studio-main:has(#studio_demo_banner) #design_saved { display: none !important; }",
    app, fixed = TRUE)))
})
