# tests/testthat/test-studio-download-browser-build.R
#
# In the browser build of SurveyStudio, a pressed download link gave no
# file: the browser cancelled the download, while a fetch of the same
# address from the page returned the file. Studio now fetches a pressed
# download itself in the browser build and saves the file from memory.

test_that("the browser build fetches a pressed download and saves it from memory", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(src, "function sfSaveDownload(", fixed = TRUE)
  expect_match(src, "closest('a.shiny-download-link')", fixed = TRUE)
  expect_match(src, "URL.createObjectURL", fixed = TRUE)
  # Only in the browser build, whose app runs under an app_ address.
  expect_match(src, "location.pathname.indexOf('/app_')", fixed = TRUE)
})
