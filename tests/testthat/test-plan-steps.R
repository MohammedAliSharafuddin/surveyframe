# tests/testthat/test-plan-steps.R
#
# SurveyStudio runs an analysis plan 1 research question at a time, so each
# result shows as it finishes. The steps give the same results as
# run_analysis_plan(), and leave the caller's random stream as it was.

test_that("a plan run in steps gives what run_analysis_plan() gives", {
  skip_on_cran()
  seed <- formals(run_analysis_plan)$seed
  for (name in c("two_group", "paired", "first_survey")) {
    demo <- suppressWarnings(sframe_demo(name, preview = FALSE))
    whole <- suppressWarnings(run_analysis_plan(demo$responses, demo$instrument,
                                                plots = TRUE))
    set.seed(99)
    before <- .Random.seed
    st <- sframe_plan_seeded(seed, sframe_plan_start(demo$responses, demo$instrument,
                                                    plots = TRUE))
    expect_identical(.Random.seed, before)
    seen <- integer(0)
    while (st$done < st$total) {
      suppressWarnings(sframe_plan_seeded(seed, sframe_plan_step(st)))
      seen <- c(seen, st$done)
      expect_identical(sframe_plan_stamp(st$results[[st$done]], st$data)$apa,
                       whole[[st$done]]$apa)
    }
    expect_identical(.Random.seed, before)
    expect_identical(seen, seq_len(st$total))
    stepped <- sframe_plan_finish(st)
    attr(stepped, "seed") <- seed
    strip <- function(res) lapply(unclass(res), function(r) { r$plot <- NULL; r$diagnostic_plots <- NULL; r })
    expect_identical(strip(stepped), strip(whole), label = name)
    expect_identical(attributes(stepped), attributes(whole))
  }
})
