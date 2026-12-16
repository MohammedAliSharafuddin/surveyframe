# tests/testthat/test-studio-reliability-screened.R
# Found in the Survey Research 101 walkthrough. Reliability and validity
# computed alpha and omega on every response while Analyse and Report used
# the plan's screened data, so on likert_scale one scale read alpha .70 with
# N 46 on one screen and .72 with N 41 on the other.

test_that("Reliability uses the respondents the plan keeps, as Analyse does", {
  skip_if_not_installed("shiny")
  d <- sframe_demo("likert_scale", preview = FALSE)
  kept <- sframe_with_exclusions(TRUE, sframe_screen_data(d$responses, d$instrument))
  expect_lt(nrow(kept), nrow(d$responses))
  want <- sframe_reliability_results(kept, d$instrument)
  everyone <- sframe_reliability_results(d$responses, d$instrument)
  studio_save_server({
    session$setInputs(start_demo_pick = "likert_scale", start_demo_btn = 1)
    rr <- srv$reliability_result()
    expect_equal(vapply(rr, `[[`, numeric(1), "alpha"),
                 vapply(want, `[[`, numeric(1), "alpha"))
    expect_equal(vapply(rr, `[[`, integer(1), "n"), vapply(want, `[[`, integer(1), "n"))
    html <- paste(output$reliability_output$html, collapse = "")
    expect_match(html, sprintf("Uses the %d respondents the plan keeps", nrow(kept)), fixed = TRUE)
    # Switched off on Quality, every response comes back
    session$setInputs(apply_exclusions = FALSE)
    rr <- srv$reliability_result()
    expect_equal(vapply(rr, `[[`, integer(1), "n"), vapply(everyone, `[[`, integer(1), "n"))
    expect_false(grepl("the plan keeps", paste(output$reliability_output$html, collapse = ""), fixed = TRUE))
  }, screen = "reliability")
})
