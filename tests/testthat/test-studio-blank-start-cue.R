# tests/testthat/test-studio-blank-start-cue.R
#
# A blank start showed "No questions yet" and nothing that said no
# questionnaire was open. The builder now says so, and a short cue on
# Survey settings shows the first tap. The cue plays 3 times, ends for good
# after the first tap, and stands still under reduced motion.

builder_src <- function() sframe_installed_text("inst", "builder", "survey_builder.html")
has <- function(src, x) grepl(x, src, fixed = TRUE)

test_that("a blank start says that no questionnaire is open", {
  src <- builder_src()
  expect_true(has(src, "No questionnaire open"))
  expect_true(has(src, "Start with Survey settings above, then add your first question."))
})

test_that("the cue on Survey settings plays 3 times with outline and opacity only", {
  src <- builder_src()
  expect_true(has(src, "@keyframes sf-cue{"))
  frames <- regmatches(src, regexpr("@keyframes sf-cue\\{[^@]*?\\}\\}", src))
  expect_length(frames, 1)
  props <- unique(regmatches(frames, gregexpr("[a-z-]+(?=:)", frames, perl = TRUE))[[1]])
  expect_true(all(props %in% c("outline-color", "opacity")))
  expect_true(has(src, "#settingsBtn.sf-cue{"))
  expect_true(has(src, "animation:sf-cue 1.4s ease-in-out 3"))
})

test_that("reduced motion gets a still highlight", {
  src <- builder_src()
  rm <- regexpr("@media (prefers-reduced-motion: reduce){#settingsBtn.sf-cue{animation:none;",
                src, fixed = TRUE)
  expect_gt(rm, 0)
})

test_that("the first tap on Survey settings ends the cue for good", {
  src <- builder_src()
  expect_true(has(src, "function cueDone(){"))
  expect_true(has(src, "localStorage.setItem('sf_cue_done','1')"))
  open <- regexpr("function openSettings(tab){\n  cueDone();", src, fixed = TRUE)
  expect_gt(open, 0)
})
