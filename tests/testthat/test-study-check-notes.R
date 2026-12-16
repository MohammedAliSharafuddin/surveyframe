# tests/testthat/test-study-check-notes.R
#
# validate_sframe() noted each reliability check with no objective as a
# research question that names no objective. A measurement check serves no
# objective by design, so it gets no note. A real research question with no
# objective still does.

test_that("a measurement check with no objective gets no note", {
  ins <- sframe_demo("likert_scale")$instrument
  for (k in 1:5) ins$analysis_plan[[k]]$objective <- ""
  notes <- surveyframe:::sframe_study_problems(ins)$notes
  expect_true("Research question 'RQ1' names no objective." %in% notes)
  for (id in c("RQ2", "RQ3", "RQ4", "RQ5")) {
    expect_false(any(grepl(sprintf("'%s' names no objective", id), notes, fixed = TRUE)))
  }
})
