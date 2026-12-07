# tools/time-tests.R
#
# Times every test file as CRAN runs the suite (NOT_CRAN unset), slowest
# first, so tests/cran-skip.txt can be checked or regenerated. Install the
# package first, then run from the package root:
#   Rscript tools/time-tests.R
# A Windows check runs about 2.8 times slower than the Linux run that built
# the skip list on 6 December 2026 (617 s here against 29 min on win-builder).
# The tools/ folder is excluded from the build by .Rbuildignore.

Sys.setenv(NOT_CRAN = "false")
res <- as.data.frame(testthat::test_dir(
  "tests/testthat",
  package = "surveyframe",
  load_package = "installed",
  reporter = "silent",
  stop_on_failure = FALSE
))

by_file <- aggregate(real ~ file, data = res, FUN = sum)
by_file <- by_file[order(-by_file$real), ]
by_file$cumulative <- cumsum(by_file$real)

cat(sprintf("Total: %.0f s over %d files\n\n", sum(by_file$real), nrow(by_file)))
print(head(by_file, 40), row.names = FALSE)
write.csv(by_file, "test-timings.csv", row.names = FALSE)

# Files at or over 0.5 s, as names for tests/cran-skip.txt
slow <- sub("[.]R$", "", sub("^test-", "", by_file$file[by_file$real >= 0.5]))
writeLines(sort(slow), "cran-skip-candidates.txt")
