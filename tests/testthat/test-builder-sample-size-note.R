# tests/testthat/test-builder-sample-size-note.R
#
# The planned sample size answers as it is typed: 0, a negative number and a
# decimal are refused under the box, and a sample under 30 is kept with a
# note. validate_sframe() gives the same note.

test_that("the box says at once what it cannot take", {
  ctx <- builder_context()
  msg <- function(v) ctx$call("studyNMsg", v, FALSE)
  for (v in c("-5", "0", "2.5")) {
    expect_true(msg(v)$bad)
    expect_identical(msg(v)$msg, "Enter a whole number of 1 or more.")
  }
  for (v in c("1", "2", "29")) {
    expect_false(msg(v)$bad)
    expect_match(msg(v)$msg, "very small sample", fixed = TRUE)
  }
  for (v in c("30", "128", "")) expect_identical(msg(v)$msg, "")
  # Text the browser cannot read as a number leaves the box empty.
  expect_true(ctx$call("studyNMsg", "", TRUE)$bad)
})

test_that("a wrong size is not saved, and a small one is", {
  ctx <- builder_context()
  planned <- function(v) {
    ctx$call("openSettings", "study")
    ctx$eval(sprintf("document.getElementById('s-n').value = '%s';", v))
    ctx$call("saveSettings")
    ctx$get("((S._carry||{}).study||{sampling:{}}).sampling.planned_n||null")
  }
  expect_null(planned("-5"))
  expect_equal(planned("2"), 2)
  expect_equal(planned("0"), 2)
})

test_that("validate_sframe() notes a planned sample under 30", {
  make <- function(n) sframe_instrument("Small", components = list(sframe_item("q1", "A question", type = "text")),
    study = list(problem = "A problem.", sampling = list(planned_n = n)))
  has <- function(n) any(grepl("under 30", utils::capture.output(print(validate_sframe(make(n))))))
  expect_true(has(2L))
  expect_true(has(29L))
  expect_false(has(30L))
})

test_that("the layout and study wording is the agreed one", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, ">Question layout</label>", fixed = TRUE)
  expect_false(grepl("Presentation mode", src, fixed = TRUE))
  expect_match(src, "Respondents never see them, because knowing the aims can influence their answers.", fixed = TRUE)
})
