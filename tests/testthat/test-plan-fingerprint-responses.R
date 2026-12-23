# tests/testthat/test-plan-fingerprint-responses.R
#
# Each response carries the content fingerprint of the plan it was collected
# with, sframe_plan_fingerprint, and the time it arrived,
# sframe_received_at. The survey page sends the fingerprint, the Apps Script
# collector sets the arrival time from Google's clock, and the Shiny route
# writes both. A preview sends neither. Old files and old Sheets that lack
# them keep working.

fp_instrument <- function() sframe_demo("two_group")$instrument

test_that("the survey page carries the plan's fingerprint and a preview carries none", {
  ins <- fp_instrument()
  p <- tempfile(fileext = ".html")
  on.exit(unlink(p), add = TRUE)
  suppressMessages(export_survey(ins, output_path = p, open = FALSE,
                                 endpoint_url = "https://script.google.com/macros/s/X/exec"))
  html <- paste(readLines(p, warn = FALSE), collapse = "\n")
  expect_match(html, paste0('data-plan="', surveyframe:::sframe_content_hash(ins), '"'), fixed = TRUE)
  suppressMessages(export_survey(ins, output_path = p, open = FALSE, preview = TRUE, overwrite = TRUE))
  html <- paste(readLines(p, warn = FALSE), collapse = "\n")
  expect_match(html, 'data-plan=""', fixed = TRUE)
})

test_that("the page sends the fingerprint with the response, and a preview does not", {
  ins <- fp_instrument()
  ctx <- static_survey_context(ins, endpoint_url = "https://script.google.com/macros/s/X/exec")
  ctx$eval("doSubmit();")
  body <- jsonlite::fromJSON(ctx$get("__posts[__posts.length - 1].body"))
  expect_identical(body$sframe_plan_fingerprint, surveyframe:::sframe_content_hash(ins))
  expect_null(body$sframe_received_at)
  pv <- static_survey_context(ins, preview = TRUE)
  pv$eval("doSubmit();")
  posts <- pv$get("__posts")
  sent <- if (length(posts)) paste(unlist(posts), collapse = " ") else ""
  expect_false(grepl("sframe_plan_fingerprint", sent, fixed = TRUE))
})

test_that("the collector sets the arrival time from its own clock and adds both columns", {
  ins <- fp_instrument()
  cols <- c(surveyframe:::sframe_response_template_columns(ins), surveyframe:::sframe_response_stamp_columns)
  ctx <- apps_script_context(cols)
  # An existing Sheet whose header predates the 2 columns.
  old <- surveyframe:::sframe_response_template_columns(ins)
  ctx$eval(sprintf("__ss.insertSheet('Responses').rows.push(%s);", jsonlite::toJSON(old)))
  apps_script_post(ctx, c(respondent_id = "R1", sframe_plan_fingerprint = "ab",
                          sframe_received_at = "1999-01-01T00:00:00Z"))
  expect_identical(apps_script_reply(ctx)$status, "ok")
  header <- ctx$get("__ss.sheets['Responses'].rows[0]")
  expect_true(all(c("sframe_plan_fingerprint", "sframe_received_at") %in% header))
  got <- apps_script_cell(ctx, 1, "sframe_received_at")
  expect_false(identical(got, "1999-01-01T00:00:00Z"))
  expect_match(got, "^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}")
  expect_identical(apps_script_cell(ctx, 1, "sframe_plan_fingerprint"), "ab")
  gs <- export_google_sheet(ins, "", output_dir = tempdir())
  expect_match(paste(readLines(gs), collapse = "\n"), "sframe_received_at", fixed = TRUE)
})

test_that("the Shiny route writes both, and appends to an older file without them", {
  ins <- fp_instrument()
  bl <- surveyframe:::sframe_branch_lookup(ins)
  row <- surveyframe:::sframe_response_row(ins, list(), bl, started_at = Sys.time())
  expect_identical(row$sframe_plan_fingerprint, surveyframe:::sframe_content_hash(ins))
  expect_identical(row$sframe_received_at, row$submitted_at)
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path), add = TRUE)
  older <- row[, setdiff(names(row), surveyframe:::sframe_response_stamp_columns), drop = FALSE]
  surveyframe:::sframe_write_csv_utf8(older, path)
  expect_message(surveyframe:::sframe_append_response_csv(path, row), class = "sframe_response_stamp_absent")
  back <- utils::read.csv(path, check.names = FALSE)
  expect_identical(nrow(back), 2L)
  expect_false("sframe_plan_fingerprint" %in% names(back))
})

test_that("a strict read accepts both columns, and an item cannot take their names", {
  ins <- fp_instrument()
  d <- sframe_demo("two_group")$responses
  d$sframe_plan_fingerprint <- surveyframe:::sframe_content_hash(ins)
  d$sframe_received_at <- d$submitted_at
  p <- tempfile(fileext = ".csv")
  on.exit(unlink(p), add = TRUE)
  utils::write.csv(d, p, row.names = FALSE)
  expect_no_error(suppressMessages(read_responses(p, ins, strict = TRUE)))
  bad <- sframe_instrument("Clash", components = list(
    sframe_item("sframe_received_at", "When?", type = "text")))
  expect_match(paste(sframe_problems(validate_sframe(bad, strict = FALSE)), collapse = " "),
               "reserved for response metadata", fixed = TRUE)
})

test_that("the receipt check counts the responses that carry the plan's fingerprint", {
  ins <- fp_instrument()
  fp <- surveyframe:::sframe_content_hash(ins)
  f <- surveyframe:::sframe_plan_date_fingerprints
  d <- data.frame(sframe_plan_fingerprint = rep(fp, 3))
  expect_identical(f(d, fp)$sentence, "All 3 responses carry this plan's fingerprint.")
  d$sframe_plan_fingerprint[2] <- paste(rep("0", 64), collapse = "")
  expect_identical(f(d, fp)$sentence,
                   "1 of 3 responses carry a different fingerprint, so it was collected with another version.")
  expect_identical(f(data.frame(x = 1:2), fp)$sentence,
                   "Responses do not record which version of the plan they were collected with.")
})

test_that("SurveyBuilder's page carries the same fingerprint as R gives its saved file", {
  ctx <- builder_context()
  ins <- fp_instrument()
  ins$meta$title <- "Fingerprint check"
  builder_open(ctx, ins, new_instrument = TRUE)
  # The stub page holds no template, so the builder's inlined copy is given
  # to it as the page would.
  lines <- readLines(system.file("builder", "survey_builder.html", package = "surveyframe"), warn = FALSE)
  from <- grep('id="staticSurveyTpl"', lines, fixed = TRUE)
  to <- grep("STATIC_TEMPLATE_END", lines, fixed = TRUE)
  ctx$assign("__tpl", paste(lines[(from + 1):(to - 2)], collapse = "\n"))
  ctx$eval("document.getElementById('staticSurveyTpl').textContent = __tpl;")
  html <- ctx$eval("surveyHtml(false)")
  fp <- regmatches(html, regexec('data-plan="([0-9a-f]{64})"', html))[[1]][2]
  saved <- read_sframe(builder_save(ctx))
  expect_identical(fp, surveyframe:::sframe_content_hash(saved))
  expect_match(ctx$eval("surveyHtml(true)"), 'data-plan=""', fixed = TRUE)
})
