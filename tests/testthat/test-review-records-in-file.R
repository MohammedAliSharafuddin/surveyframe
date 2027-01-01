# tests/testthat/test-review-records-in-file.R
#
# Review and pilot records kept inside the .sframe file, in meta$reviews and
# meta$pilots. Every reviewer and comment here is invented.

rr_plan <- function() read_sframe(test_path("fixtures", "plan_date", "plan.sframe"))
rr_round <- function(x) {
  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f), add = TRUE)
  write_sframe(x, f)
  read_sframe(f)
}
rr_review <- function(x, reviewer = "Invented Reviewer", recommendation = "accept with changes", ...) {
  sframe_review(x, reviewer, recommendation, "2027-01-12", comments = "Shorten the consent text.", ...)
}
rr_both <- function(x = rr_plan()) {
  sframe_add_record(sframe_add_record(x, rr_review(x)), sframe_pilot(x, 12, 11 / 12, "2027-01-20", notes = "1 stopped early."))
}
rr_amend <- function(x, label = "Reworded") {
  new <- x
  new$items[[1]]$label <- label
  suppressMessages(amend_sframe(x, new, "instrument_revision", "Clearer wording",
                                deviation_report = "Wording of question 1 only."))
}
rr_json <- function(x, file = tempfile(fileext = ".json")) { sframe_write_record(x, file); file }

test_that("a review added, changed or removed leaves the fingerprint as it was", {
  ins <- rr_plan()
  fp <- sframe_content_hash(ins)
  both <- rr_both(ins)
  back <- rr_round(both)
  expect_identical(sframe_content_hash(both), fp)
  expect_identical(sframe_content_hash(back), fp)
  expect_identical(sframe_get_records(back), sframe_get_records(both))
  expect_identical(sframe_get_records(back)$type, c("review", "pilot"))
  # A hand edit moves the file's own hash, and not the fingerprint.
  edited <- back
  edited$meta$reviews[[1]]$comments <- "Something else."
  expect_identical(sframe_content_hash(edited), fp)
  expect_false(identical(sframe_hash_value(edited), sframe_hash_value(back)))
  # Removed again, the file is the one it was before.
  gone <- sframe_drop_record(sframe_drop_record(back, 2), 1)
  expect_identical(sframe_hash_value(gone), sframe_hash_value(ins))
})

test_that("only a file that holds a record asks for a newer surveyframe", {
  format_of <- function(x) {
    f <- tempfile(fileext = ".sframe")
    on.exit(unlink(f), add = TRUE)
    write_sframe(x, f)
    jsonlite::read_json(f)$sframe_format
  }
  ins <- rr_plan()
  expect_identical(format_of(ins), "1.0")
  expect_identical(format_of(sframe_add_record(ins, rr_review(ins))), "2.0")
  expect_identical(format_of(sframe_add_record(ins, sframe_pilot(ins, 12, 0.5, "2027-01-20"))), "2.0")
  expect_identical(format_of(sframe_drop_record(sframe_add_record(ins, rr_review(ins)), 1)), "1.0")
})

test_that("a name is stored only when it is typed, and no other detail of the computer's user is", {
  ins <- rr_plan()
  for (none in list(NULL)) {
    x <- rr_round(sframe_add_record(ins, rr_review(ins, reviewer = none)))
    expect_null(x$meta$reviews[[1]]$reviewer)
    expect_true(is.na(sframe_get_records(x)$reviewer))
    expect_output(print(x$meta$reviews[[1]]), "A reviewer not named")
  }
  expect_setequal(names(surveyframe:::sframe_record_bare(rr_review(ins, NULL))),
                  c("record", "record_version", "record_id", "instrument_hash", "content_hash", "instrument_title",
                    "instrument_version", "recommendation", "date", "comments"))
  expect_error(rr_review(ins, ""), "NULL to keep the review with no name")
  expect_error(rr_review(ins, NA_character_), "1 name")
})

test_that("a sealed questionnaire takes a review with no amendment, and stays sealed", {
  ins <- seal_sframe(rr_plan())
  back <- rr_round(rr_both(ins))
  expect_identical(surveyframe:::sframe_seal_state(back)$state, "sealed")
  expect_length(back$amendments, 0L)
  # Each record still counts as about this version after the seal.
  expect_true(all(sframe_get_records(rr_round(seal_sframe(rr_both())))$current))
})

test_that("a review of an earlier version says how many amendments came after it", {
  ins <- rr_plan()
  rv <- rr_review(ins)
  two <- rr_amend(rr_amend(rr_both(ins)), "Reworded again")
  r <- sframe_get_records(rr_round(two))
  expect_identical(r$amendments_after, c(2L, 2L))
  expect_false(any(r$current))
  ok <- sframe_check_record(rv, two)
  expect_false(ok)
  expect_match(attr(ok, "reason"), "another version of the questionnaire, before the last 2 amendments", fixed = TRUE)
  # It can still be added to the later version, whose log names the earlier 1.
  later <- rr_amend(ins)
  expect_identical(sframe_get_records(sframe_add_record(later, rv))$amendments_after, 1L)
  # A review of a version the log does not name is refused.
  other <- ins
  other$items[[1]]$label <- "Another wording"
  expect_error(sframe_add_record(other, rv), "It was not added")
})

test_that("an amended copy that lost the reviews keeps the earlier version's", {
  ins <- rr_both()
  new <- ins
  new$meta$reviews <- NULL
  new$meta$pilots <- NULL
  new$items[[1]]$label <- "Reworded"
  out <- suppressMessages(amend_sframe(ins, new, "instrument_revision", "Clearer wording",
                                       deviation_report = "Wording of question 1 only."))
  expect_identical(nrow(sframe_get_records(out)), 2L)
  expect_identical(out$amendments[[1]]$changed_fields, "items")
})

test_that("the same record in both places agrees, and 1 that differs is reported and never chosen", {
  ins <- rr_plan()
  rv <- rr_review(ins)
  held <- sframe_add_record(ins, rv)
  same <- sframe_check_record(rr_json(rv), held)
  expect_true(same)
  expect_identical(attr(same, "in_file"), "same")
  expect_identical(attr(sframe_check_record(rv, ins), "in_file"), "absent")
  # The same file added again changes nothing.
  expect_identical(sframe_get_records(sframe_add_record(held, rr_json(rv))), sframe_get_records(held))

  other <- rv
  other$recommendation <- "reject"
  other$comments <- "Start again."
  f <- rr_json(other)
  before <- sframe_hash_value(held)
  err <- expect_error(sframe_add_record(held, f), class = "sframe_record_conflict")
  expect_match(conditionMessage(err), "differ in the recommendation and the comments", fixed = TRUE)
  expect_identical(sframe_hash_value(held), before)
  said <- sframe_check_record(f, held)
  expect_identical(attr(said, "in_file"), "differs")
  expect_match(attr(said, "reason"), "Neither was chosen", fixed = TRUE)
  # A record made again by hand, with no id in common, is known by its
  # reviewer, date and version.
  again <- sframe_review(ins, "Invented Reviewer", "reject", "2027-01-12")
  expect_error(sframe_add_record(held, again), class = "sframe_record_conflict")
  # Another person's review of the same day is another record.
  expect_identical(nrow(sframe_get_records(sframe_add_record(held, rr_review(ins, "Another Invented Reviewer")))), 2L)
})

test_that("a bundle keeps both copies of a record and reports where they differ", {
  d <- sframe_demo("two_group")
  ins <- d$instrument
  rv <- rr_review(ins)
  held <- sframe_add_record(ins, rv)
  root <- tempfile("bundles-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  same <- rr_json(rv, file.path(root, "review.json"))
  b <- sframe_bundle(file.path(root, "same"), held, d$responses, extras = same)
  expect_null(b$record_conflicts)
  expect_length(verify_bundle(file.path(root, "same"))$record_conflicts, 0L)

  other <- rv
  other$comments <- "Start again."
  rr_json(other, same)
  expect_warning(b <- sframe_bundle(file.path(root, "differs"), held, d$responses, extras = same),
                 "review.json and the copy inside the questionnaire differ in the comments", fixed = TRUE)
  expect_length(b$record_conflicts, 1L)
  v <- verify_bundle(file.path(root, "differs"))
  expect_true(v$valid)
  expect_identical(unlist(v$record_conflicts[[1]]$differs_in), "the comments")
  expect_output(print(v), "Neither was chosen", fixed = TRUE)
  # The manifest and the printed verdict hold no reviewer's name.
  manifest <- paste(readLines(file.path(root, "differs", "bundle.json")), collapse = "\n")
  expect_false(grepl("Invented Reviewer", manifest, fixed = TRUE))
  # The separate file still works on its own, with nothing in the questionnaire.
  rr_json(rv, same)
  sframe_bundle(file.path(root, "apart"), ins, d$responses, extras = same)
  expect_true(verify_bundle(file.path(root, "apart"))$valid)
  expect_true(sframe_check_record(file.path(root, "apart", "extras", "review.json"), ins))
})

test_that("a record file written before content_hash is read and added", {
  ins <- rr_plan()
  old <- rr_review(ins)
  old$content_hash <- NULL
  old$record_id <- NULL
  f <- rr_json(old)
  expect_true(sframe_check_record(f, ins))
  held <- rr_round(sframe_add_record(ins, f))
  expect_true(sframe_get_records(held)$current)
  expect_identical(attr(sframe_check_record(f, held), "in_file"), "same")
  changed <- ins
  changed$items[[1]]$label <- "Another wording"
  expect_false(sframe_check_record(f, changed))
})

test_that("each field of a record that is wrong is named, and none that is right", {
  ok <- rr_both()
  expect_true(validate_sframe(ok, strict = FALSE)$valid)
  bad <- function(edit) {
    x <- ok
    x <- edit(x)
    paste(validate_sframe(x, strict = FALSE)$problems, collapse = " ")
  }
  expect_match(bad(function(x) { x$meta$reviews[[1]]$recommendation <- "maybe"; x }), "The review record 1: `recommendation`", fixed = TRUE)
  expect_match(bad(function(x) { x$meta$reviews[[1]]$content_hash <- "abc"; x }), "`content_hash` must be", fixed = TRUE)
  expect_match(bad(function(x) { x$meta$reviews[[1]]$date <- "2027-02-31"; x }), "`date` must be", fixed = TRUE)
  expect_match(bad(function(x) { x$meta$pilots[[1]]$n_pilot <- 0; x }), "The pilot record 1: `n_pilot`", fixed = TRUE)
  expect_match(bad(function(x) { x$meta$pilots[[1]]$completion_rate <- 92; x }), "`completion_rate`", fixed = TRUE)
  expect_match(bad(function(x) { x$meta$reviews <- "Good."; x }), "`meta$reviews` must be a list", fixed = TRUE)
  expect_match(bad(function(x) { x$meta$pilots <- x$meta$reviews; x }), "it is no pilot record", fixed = TRUE)
  expect_error(sframe_add_record(ok, list(record = "surveyframe review record")), "must come from")
  expect_error(sframe_drop_record(ok, 3), "from 1 to 2")
  expect_error(sframe_drop_record(rr_plan(), 1), "holds no review")
})

test_that("records that go missing are noticed at the next write, and a new questionnaire starts without them", {
  ins <- rr_round(rr_both())
  lost <- ins
  lost$meta$reviews <- NULL
  f <- tempfile(fileext = ".sframe")
  expect_error(write_sframe(lost, f), "missing or altered")
  expect_silent(suppressMessages(write_sframe(sframe_drop_record(ins, 1), f)))
  new <- ins
  new$meta$title <- "Another questionnaire"
  new$meta$version <- "9.0.0"
  expect_error(write_sframe(new, tempfile(fileext = ".sframe"), new_instrument = TRUE), "cannot carry the reviews and pilots")
  new$meta$reviews <- NULL
  new$meta$pilots <- NULL
  expect_no_error(suppressMessages(write_sframe(new, tempfile(fileext = ".sframe"), new_instrument = TRUE)))
})

test_that("a report counts the records without names, and the survey page carries none", {
  ins <- rr_both()
  prov <- surveyframe:::sframe_report_provenance(ins, NULL, "x")
  row <- prov$Value[prov$Field == "Reviews and pilots in the file"]
  expect_identical(row, "1 review and 1 pilot, all about this version.")
  expect_false(any(grepl("Invented Reviewer", unlist(prov), fixed = TRUE)))
  expect_match(surveyframe:::sframe_record_count_row(rr_amend(ins))$Value, "0 of 2 about this version", fixed = TRUE)
  expect_false("Reviews and pilots in the file" %in% surveyframe:::sframe_report_provenance(rr_plan(), NULL, "x")$Field)
  expect_false(any(c("reviews", "pilots") %in% names(sframe_meta(sframe_codebook(ins)))))
  f <- tempfile(fileext = ".html")
  on.exit(unlink(f), add = TRUE)
  suppressMessages(export_survey(ins, output_path = f, open = FALSE, preview = TRUE))
  doc <- paste(readLines(f, warn = FALSE), collapse = "\n")
  for (word in c("Invented Reviewer", "Shorten the consent text", "surveyframe review record")) {
    expect_false(grepl(word, doc, fixed = TRUE), info = word)
  }
})

test_that("SurveyBuilder carries the records through open, edit, undo and save, and agrees on the fingerprint", {
  skip_if_not_installed("V8")
  x <- rr_round(rr_both())
  ctx <- builder_context()
  builder_open(ctx, x)
  expect_identical(ctx$eval("sframeContentHash(sframePayload())"), sframe_content_hash(x))
  expect_identical(ctx$eval("sframePayload().sframe_format"), "2.0")
  back <- read_sframe(builder_save(ctx))
  expect_identical(sframe_get_records(back), sframe_get_records(x))
  expect_identical(sframe_hash_value(back), sframe_hash_value(x))
  ctx$eval("snap(); S.items[0].label = 'Another wording';")
  expect_identical(ctx$eval("sframeChangedFields(S._origin, sframePayload()).join()"), "items")
  ctx$eval("undo();")
  expect_identical(sframe_get_records(read_sframe(builder_save(ctx))), sframe_get_records(x))
})

test_that("the schema names each field a record holds, and the recommendations R takes", {
  schema <- jsonlite::read_json(system.file("schema", "sframe_schema.json", package = "surveyframe"))
  meta <- schema$properties$meta$properties
  expect_identical(unlist(meta$reviews$items$properties$recommendation$enum), .sframe_review_recommendations)
  ls <- sframe_demo("likert_scale")
  ins <- ls$instrument
  item <- ins$items[[1]]$id
  scale <- ins$scales[[1]]$id
  full <- sframe_add_record(ins, rr_review(ins, item_flags = stats::setNames(list("Unclear."), item),
                                           scale_flags = stats::setNames(list("Short."), scale)))
  full <- sframe_add_record(full, sframe_pilot(ins, 12, 0.9, "2027-01-20", responses = ls$responses, notes = "1 note.",
    flagged_items = stats::setNames(list("Skipped."), item), reliability = stats::setNames(0.8, scale)))
  f <- tempfile(fileext = ".sframe")
  on.exit(unlink(f), add = TRUE)
  write_sframe(full, f)
  held <- jsonlite::read_json(f)$meta
  for (k in c("reviews", "pilots")) {
    expect_setequal(names(held[[k]][[1]]), names(meta[[k]]$items$properties))
    expect_true(all(unlist(meta[[k]]$items$required) %in% names(held[[k]][[1]])), info = k)
  }
})
