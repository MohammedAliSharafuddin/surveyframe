# tests/testthat/test-studio-stopping-rule.R
#
# Explore's Overview shows the responses so far against the planned sample
# size, with a progress bar, and the stopping rule the preregistration
# declares. Without a planned size or a rule it says where to set them.

stopping_rule_demo <- function(planned_n = 128L, rule = NULL) {
  d <- sframe_demo("two_group")
  d$instrument$study$sampling$planned_n <- planned_n
  if (!is.null(rule)) {
    d$instrument$study$preregistration <- list(stopping_rule = rule)
  }
  d
}

test_that("Overview shows the responses so far against the planned sample size", {
  skip_if_not_installed("shiny")
  d <- stopping_rule_demo(128L,
    rule = "Collection ends when 128 complete responses arrive or on 30 June 2027.")
  n <- nrow(d$responses)
  pct <- round(100 * n / 128)
  studio_save_server({
    session$setInputs(dashboard_view = "Overview")
    html <- as.character(output$studio_dashboard_content$html)
    expect_match(html, "Sample size and stopping rule", fixed = TRUE)
    expect_match(html, sprintf("%d of 128 planned responses (%d%%)", n, pct), fixed = TRUE)
    expect_match(html, 'role="progressbar"', fixed = TRUE)
    expect_match(html, sprintf('aria-valuenow="%d"', n), fixed = TRUE)
    expect_match(html, 'aria-valuemax="128"', fixed = TRUE)
    expect_match(html, sprintf("width: %d%%", pct), fixed = TRUE)
    # The count is every response received, so say so.
    expect_match(html, "before the plan's exclusions", fixed = TRUE)
    expect_match(html,
      "Stopping rule: Collection ends when 128 complete responses arrive or on 30 June 2027.",
      fixed = TRUE)
  }, instrument = d$instrument, responses = d$responses, demo = "two_group")
})

test_that("the progress counts every response, whatever the filters keep", {
  skip_if_not_installed("shiny")
  d <- stopping_rule_demo(128L)
  n <- nrow(d$responses)
  studio_save_server({
    session$setInputs(dashboard_view = "Overview")
    keep <- as.character(d$responses$format[1])
    session$setInputs(dash_filter_format = keep)
    html <- as.character(output$studio_dashboard_content$html)
    # The filter keeps fewer rows, and the progress still counts them all.
    expect_lt(sum(as.character(d$responses$format) == keep), n)
    expect_match(html, sprintf("<div class=\"stat-val\">%d</div>",
      sum(as.character(d$responses$format) == keep)), fixed = TRUE)
    expect_match(html, sprintf("%d of 128 planned responses", n), fixed = TRUE)
  }, instrument = d$instrument, responses = d$responses, demo = "two_group")
})

test_that("a sample past the planned size fills the bar and says it is reached", {
  skip_if_not_installed("shiny")
  d <- stopping_rule_demo(40L)
  n <- nrow(d$responses)
  studio_save_server({
    session$setInputs(dashboard_view = "Overview")
    html <- as.character(output$studio_dashboard_content$html)
    expect_match(html, sprintf("%d of 40 planned responses (%d%%)", n, round(100 * n / 40)),
                 fixed = TRUE)
    expect_match(html, "width: 100%", fixed = TRUE)
    expect_match(html, "The planned sample size is reached.", fixed = TRUE)
  }, instrument = d$instrument, responses = d$responses, demo = "two_group")
})

test_that("without a planned size or a rule, Overview says where to set them", {
  skip_if_not_installed("shiny")
  d <- stopping_rule_demo(NULL)
  n <- nrow(d$responses)
  studio_save_server({
    session$setInputs(dashboard_view = "Overview")
    html <- as.character(output$studio_dashboard_content$html)
    expect_match(html, "Sample size and stopping rule", fixed = TRUE)
    expect_match(html, sprintf("%d responses so far.", n), fixed = TRUE)
    expect_match(html,
      "No planned sample size is set. Set it on the Design screen, in Survey settings under Study.",
      fixed = TRUE)
    expect_match(html,
      "No stopping rule is declared. Declare it on the Design screen, in Survey settings under Study.",
      fixed = TRUE)
    expect_false(grepl('role="progressbar"', html, fixed = TRUE))
  }, instrument = d$instrument, responses = d$responses, demo = "two_group")
})
