# tests/testthat/test-review-pilot.R
#
# Review and pilot records bind to the content hash of the questionnaire
# version they are about. Invented data: the two_group demo.

test_that("a review binds to the version reviewed and fails on any other", {
  d <- sframe_demo("two_group")
  inst <- d$instrument
  item <- vapply(inst$items, `[[`, "", "id")[1]
  rv <- sframe_review(inst, "Reviewer A", "accept with changes", "2027-01-12",
                      item_flags = stats::setNames(list("Two questions in one."), item))
  expect_true(sframe_check_record(rv, inst))
  changed <- inst
  changed$items[[1]]$label <- paste(changed$items[[1]]$label, "today")
  ok <- sframe_check_record(rv, changed)
  expect_false(ok)
  expect_match(attr(ok, "reason"), "another version")
  expect_output(print(rv), "accept with changes")
})

test_that("a record survives a write and a read, byte for byte", {
  d <- sframe_demo("two_group")
  pl <- sframe_pilot(d$instrument, 12, 11 / 12, "2027-01-20", responses = d$responses,
                     notes = "2 people asked what the second question meant.")
  path <- tempfile(fileext = ".json")
  sframe_write_record(pl, path)
  back <- sframe_read_record(path)
  expect_s3_class(back, "sframe_pilot")
  expect_true(sframe_check_record(path, d$instrument))
  expect_identical(back$data_sha256, surveyframe:::sframe_responses_sha256(d$responses))
  path2 <- tempfile(fileext = ".json")
  sframe_write_record(back, path2)
  expect_identical(unname(tools::md5sum(path)), unname(tools::md5sum(path2)))
})

test_that("a record naming items or scales the questionnaire lacks is refused", {
  d <- sframe_demo("two_group")
  expect_error(sframe_review(d$instrument, "A", "accept", "2027-01-12", item_flags = list(nope = "x")),
               "'nope'")
  expect_error(sframe_pilot(d$instrument, 12, 1.2, "2027-01-20"), "from 0 to 1")
  expect_error(sframe_pilot(d$instrument, 12, 0.9, "20 January"), "YYYY-MM-DD")
  expect_error(sframe_review(d$instrument, "A", "maybe", "2027-01-12"))
  item <- vapply(d$instrument$items, `[[`, "", "id")[1]
  expect_error(sframe_review(d$instrument, "A", "accept", "2027-01-12",
                             item_flags = stats::setNames(list(character(0)), item)), "has none")
  expect_error(sframe_pilot(d$instrument, 12, 0.9, "2027-01-20",
                            flagged_items = stats::setNames(list(NA_character_), item)), "has none")
  ls <- sframe_demo("likert_scale")
  sc <- vapply(ls$instrument$scales, `[[`, "", "id")[1]
  expect_error(sframe_pilot(ls$instrument, 12, 0.9, "2027-01-20", reliability = stats::setNames(NA_real_, sc)),
               "no missing value")
})

test_that("a pilot with no responses writes its data hash as null and reads back the same", {
  d <- sframe_demo("two_group")
  path <- tempfile(fileext = ".json")
  sframe_write_record(sframe_pilot(d$instrument, 12, 0.9, "2027-01-20"), path)
  expect_match(paste(readLines(path), collapse = ""), "\"data_sha256\":null", fixed = FALSE)
  path2 <- tempfile(fileext = ".json")
  sframe_write_record(sframe_read_record(path), path2)
  expect_identical(readLines(path), readLines(path2))
})

test_that("records travel in a bundle and a changed record fails there", {
  d <- sframe_demo("two_group")
  path <- file.path(tempdir(), "review.json")
  sframe_write_record(sframe_review(d$instrument, "Reviewer A", "accept", "2027-01-12"), path)
  dir <- tempfile("bundle")
  on.exit(unlink(c(dir, path), recursive = TRUE), add = TRUE)
  sframe_bundle(dir, d$instrument, d$responses, extras = path)
  expect_true(verify_bundle(dir)$valid)
  f <- file.path(dir, "extras", "review.json")
  writeLines(sub("accept", "reject", readLines(f)), f)
  v <- verify_bundle(dir)
  expect_identical(v$files$component[v$files$status != "pass"], "extras")
})
