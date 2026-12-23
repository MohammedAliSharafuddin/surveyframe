# tests/testthat/fixtures/make_bundle_fixture.R
#
# Writes tests/testthat/fixtures/bundle_two_group, a signed bundle of the
# two_group demo, which test-bundle.R verifies on every CI system. The key
# is made here and dropped at the end, so no private key is ever saved.
# Run from the package root: Rscript tests/testthat/fixtures/make_bundle_fixture.R
pkgload::load_all(".", quiet = TRUE)
d <- sframe_demo("two_group")
res <- run_analysis_plan(d$responses, d$instrument)
dir <- file.path("tests", "testthat", "fixtures", "bundle_two_group")
unlink(dir, recursive = TRUE)
key <- openssl::ed25519_keygen()
sframe_bundle(dir, d$instrument, d$responses, results = res,
              ai_log = sframe_ai_log(), key = key)
rm(key)
print(verify_bundle(dir))
