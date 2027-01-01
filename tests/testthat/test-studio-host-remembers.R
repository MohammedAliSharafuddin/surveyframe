# tests/testthat/test-studio-host-remembers.R
#
# Host and Collect keep what the researcher set up. The web app address goes
# into the .sframe with its date and outside the content hash, so it needs no
# amendment. The Sheet link, the test that passed and the shared link stay on
# the researcher's computer, by study, and never reach the file.

app_url <- "https://script.google.com/macros/s/INVENTED/exec"
sheet_url <- "https://docs.google.com/spreadsheets/d/INVENTED/edit"
one_text <- function(id = "q1") sframe_item(id, paste("Question", id), type = "text")
study_of <- function(ids = "q1", title = "Host study", created = "2026-12-25T08:00:00Z") {
  ins <- sframe_instrument(title, components = lapply(ids, one_text))
  ins$meta$created_at <- created
  ins
}
file_of <- function(ins) { f <- tempfile(fileext = ".sframe"); write_sframe(ins, f); f }

test_that("the address is stored with its date, outside the content hash", {
  ins <- study_of()
  out <- sframe_set_collection_endpoint(ins, app_url, at = "2026-12-25T09:00:00Z")
  expect_identical(sframe_content_hash(out), sframe_content_hash(ins))
  back <- read_sframe(file_of(out))
  expect_identical(sframe_collection_endpoint(back), app_url)
  expect_identical(back$collection$changes[[1]]$at, "2026-12-25T09:00:00Z")
  expect_identical(sframe_set_collection_endpoint(back, app_url), back)
  expect_length(sframe_set_collection_endpoint(back, "")$collection$changes, 2)
  expect_match(paste(sframe_collection_problems(list(collection = list(endpoint = "not an address"))), collapse = ""), "web address")
})

test_that("a file with no address is written as before, and the older field is still read", {
  ins <- study_of()
  expect_false("collection" %in% names(jsonlite::fromJSON(file_of(ins), simplifyVector = FALSE)))
  ins$render$google_sheets_endpoint <- app_url
  expect_identical(sframe_collection_endpoint(ins), app_url)
})

test_that("a fixed plan takes a new address with no amendment", {
  ins <- read_sframe(file_of(study_of()))
  out <- sframe_set_collection_endpoint(ins, app_url)
  f <- tempfile(fileext = ".sframe")
  expect_no_error(write_sframe(out, f))
  expect_length(read_sframe(f)$amendments, 0)
})

test_that("an exported survey posts to the stored address, and a preview to none", {
  out <- sframe_set_collection_endpoint(study_of(), app_url)
  page <- function(...) paste(readLines(suppressMessages(export_survey(out, output_path = tempfile(fileext = ".html"), open = FALSE, ...)), warn = FALSE), collapse = "\n")
  expect_match(page(), paste0("data-endpoint=\"", app_url, "\""), fixed = TRUE)
  expect_false(grepl("INVENTED", page(preview = TRUE), fixed = TRUE))
})

test_that("the builder and R give the same content hash and keep the address", {
  out <- sframe_set_collection_endpoint(study_of(), app_url)
  ctx <- builder_context()
  builder_open(ctx, out)
  expect_identical(ctx$get("sframeContentHash(sframePayload())"), sframe_content_hash(read_sframe(file_of(out))))
  expect_identical(sframe_collection_endpoint(read_sframe(builder_save(ctx))), app_url)
})

pass_test <- function(session) {
  session$setInputs(host_test_btn = sample.int(1e6, 1))
  session$setInputs(host_test_result = list(url = app_url, ok = TRUE,
    reply = list(status = "ok", test = TRUE, literal = TRUE, missing = list())))
}

test_that("addresses, the test and the link survive an edit and a new session", {
  skip_if_not_installed("shiny")
  old_store <- options(surveyframe.interp_store_dir = tempfile("collect-"))
  on.exit(options(old_store), add = TRUE)
  studio_save_server({
    session$setInputs(collect_endpoint = "", collect_sheet_url = "", collect_survey_link = "")
    session$setInputs(collect_endpoint = app_url, collect_sheet_url = sheet_url, collect_survey_link = "https://example.org/s.html")
    session$elapse(900)
    expect_identical(sframe_collection_endpoint(srv$rv$instrument), app_url)
    pass_test(session)
    expect_true(srv$host_passed_state())
    # An edit of the wording leaves all of it.
    edited <- srv$rv$instrument
    edited$collection <- NULL
    edited$items[[1]]$label <- "Another wording"
    session$setInputs(builder_draft = studio_save_builder_text(edited))
    expect_identical(srv$rv$instrument$items[[1]]$label, "Another wording")
    expect_identical(sframe_collection_endpoint(srv$rv$instrument), app_url)
    expect_true(srv$host_passed_state())
    # A new question asks for a new test and is named.
    more <- srv$rv$instrument
    more$items <- c(more$items, list(one_text("q2")))
    session$setInputs(builder_draft = studio_save_builder_text(more))
    expect_false(srv$host_passed_state())
    expect_match(as.character(output$collect_test_why$html), "new column: q2", fixed = TRUE)
    # The Sheet link is in no file.
    expect_false(grepl("spreadsheets", sframe_studio_sframe_text(srv$rv$instrument)$text, fixed = TRUE))
  }, instrument = study_of())

  # The next session, with the study as first saved.
  studio_save_server({
    kept <- srv$collect_now()
    expect_identical(kept$sheet_url, sheet_url)
    expect_identical(kept$survey_link, "https://example.org/s.html")
    session$setInputs(collect_endpoint = app_url, collect_sheet_url = sheet_url)
    expect_true(srv$host_passed_state())
    expect_match(as.character(output$collect_connected$html), "Connected. Tested on", fixed = TRUE)
    expect_match(as.character(output$responses_sheet_link$html), sheet_url, fixed = TRUE)
  }, instrument = sframe_set_collection_endpoint(study_of(), app_url))
})

test_that("a study opened elsewhere asks for 1 test, and a demo is not remembered", {
  skip_if_not_installed("shiny")
  old_store <- options(surveyframe.interp_store_dir = tempfile("collect-"))
  on.exit(options(old_store), add = TRUE)
  studio_save_server({
    session$setInputs(collect_endpoint = app_url)
    expect_false(srv$host_passed_state())
    expect_match(as.character(output$collect_test_why$html), "was found with this questionnaire", fixed = TRUE)
  }, instrument = sframe_set_collection_endpoint(study_of(), app_url))
  studio_save_server({
    session$setInputs(collect_endpoint = app_url, collect_sheet_url = sheet_url)
    session$elapse(900)
    expect_null(srv$rv$instrument$collection)
    expect_length(srv$rv$collect, 0)
  }, demo = "two_group", screen = "auto")
})

test_that("only a Google Sheet address becomes a link", {
  expect_identical(sframe_sheet_link(sheet_url), sheet_url)
  expect_null(sframe_sheet_link("javascript:alert(1)"))
  expect_null(sframe_sheet_link("https://example.org/spreadsheets"))
  expect_null(sframe_sheet_link(""))
})

test_that("the ID and time boxes are filled from the file", {
  skip_if_not_installed("shiny")
  studio_save_server({
    filled <- list()
    session$sendInputMessage <- function(inputId, message) filled[[inputId]] <<- message$value
    csv <- tempfile(fileext = ".csv")
    writeLines(c("respondent_id,started_at,submitted_at,q1", "r1,2026-12-25T10:00:00Z,2026-12-25T10:05:00Z,Yes"), csv)
    session$setInputs(resp_id_col = "", resp_time_col = "")
    session$setInputs(resp_file = list(name = "answers.csv", size = file.size(csv), type = "text/csv", datapath = csv))
    expect_identical(filled$resp_id_col, "respondent_id")
    expect_identical(filled$resp_time_col, "submitted_at")
  }, instrument = study_of())
})

test_that("an address typed in 1 study never replaces another study's", {
  skip_if_not_installed("shiny")
  old_store <- options(surveyframe.interp_store_dir = tempfile("collect-"))
  on.exit(options(old_store), add = TRUE)
  studio_save_server({
    boxes <- list()
    session$sendInputMessage <- function(inputId, message) boxes[[inputId]] <<- message$value
    session$setInputs(collect_endpoint = app_url, collect_sheet_url = sheet_url)
    session$elapse(900)
    other <- sframe_set_collection_endpoint(
      study_of(title = "Another", created = "2026-12-20T08:00:00Z"), "https://script.google.com/macros/s/OTHER/exec")
    srv$rv$builder <- sframe_builder_state_from_instrument(other)
    srv$rv$instrument <- other
    session$flushReact()
    expect_identical(boxes$collect_endpoint, "https://script.google.com/macros/s/OTHER/exec")
    expect_identical(boxes$collect_sheet_url, "")
    expect_identical(sframe_collection_endpoint(srv$rv$instrument), "https://script.google.com/macros/s/OTHER/exec")
    expect_null(srv$collect_now()$sheet_url)
  }, instrument = study_of())
})
