# tests/testthat/test-provenance-verified-current.R
#
# The provenance said "verified by read_sframe()" for an instrument changed
# in memory after it was read, beside a hash that matched no file. The
# verified mark now holds only while the content still hashes to what
# read_sframe() verified.

test_that("an instrument as read is verified", {
  ins <- read_sframe(sframe_demo("two_group", preview = FALSE)$instrument_path)
  expect_identical(sframe_instrument_verification(ins), "verified by read_sframe()")
  prov <- sframe_report_provenance(ins, NULL, "abc")
  expect_identical(prov$Value[prov$Field == "Questionnaire check"],
                   "verified by read_sframe()")
})

test_that("an instrument changed in memory after it was read is not verified", {
  ins <- read_sframe(sframe_demo("two_group", preview = FALSE)$instrument_path)
  ins$study$authors <- list(list(name = "A. Researcher"))
  expect_identical(sframe_instrument_verification(ins),
                   "changed since it was read, so this content is not verified")
  prov <- sframe_report_provenance(ins, NULL, "abc")
  expect_no_match(prov$Value[prov$Field == "Questionnaire check"], "verified by")
})

test_that("an instrument read with verify = FALSE and one built in R keep their words", {
  built <- sframe_demo("two_group", preview = FALSE)$instrument
  attr(built, "sframe_verified") <- NULL
  attr(built, "sframe_read_hash") <- NULL
  expect_identical(sframe_instrument_verification(built),
                   "not read from a .sframe file in this session")
  attr(built, "sframe_verified") <- FALSE
  expect_identical(sframe_instrument_verification(built),
                   "not verified: read with verify = FALSE")
})
