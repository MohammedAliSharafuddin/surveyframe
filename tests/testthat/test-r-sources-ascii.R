# tests/testthat/test-r-sources-ascii.R
#
# R CMD check --as-cran warns about any non-ASCII character in the package's
# R code, comments included. Characters such as the less-or-equal sign, alpha
# and the multiplication sign are written as \u escapes. Runs from the source
# tree only, since an installed package holds no R/ folder.

test_that("every file in R/ is plain ASCII", {
  dir <- test_path("..", "..", "R")
  skip_if_not(dir.exists(dir), "the R/ sources are not beside the tests")
  files <- list.files(dir, pattern = "[.][Rr]$", full.names = TRUE)
  bad <- Filter(function(f) {
    any(grepl("[^\\x01-\\x7F]", readLines(f, warn = FALSE, encoding = "UTF-8"), perl = TRUE))
  }, files)
  expect_identical(basename(bad), character(0))
})
