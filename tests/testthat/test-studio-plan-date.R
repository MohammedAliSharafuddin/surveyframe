# tests/testthat/test-studio-plan-date.R
#
# SurveyStudio's Date your plan card on Host: dating the open questionnaire,
# adding a receipt from elsewhere, and the receipt reaching the report.
# The time stamp service is replaced by a saved receipt, so nothing is sent.

skip_if_not_installed("shiny")

pd_dir <- test_path("fixtures", "plan_date")
pd_bytes <- function(name) {
  f <- file.path(pd_dir, paste0(name, ".tsr"))
  readBin(f, "raw", file.size(f))
}

# Dating is offered once the survey is sealed. The seal is outside the
# content, so the saved receipts still match.
pd_sealed <- function() seal_sframe(read_sframe(file.path(pd_dir, "plan.sframe")))

test_that("a draft is asked to be sealed before it is dated", {
  studio_save_server(instrument = read_sframe(file.path(pd_dir, "plan.sframe")), screen = "host", {
    body <- as.character(output$plan_date_body$html)
    expect_match(body, "Seal the survey above first.", fixed = TRUE)
    expect_false(grepl("plan_date_btn", body, fixed = TRUE))
  })
})

test_that("Host dates the open questionnaire and the report receives the receipt", {
  skip_if_not_installed("curl")
  old <- options(surveyframe.plan_date_roots = list(openssl::read_cert(file.path(pd_dir, "root.pem"))))
  on.exit(options(old), add = TRUE)
  fixture_nonce <- as.raw(c(0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88))
  real_request <- sframe_ts_request
  local_mocked_bindings(sframe_ts_request = function(imprint, nonce = NULL) real_request(imprint, fixture_nonce))
  local_mocked_bindings(curl_fetch_memory = function(url, handle) list(status_code = 200L, content = pd_bytes("rsa")),
                        .package = "curl")
  studio_save_server(instrument = pd_sealed(), screen = "host", {
    body <- as.character(output$plan_date_body$html)
    expect_match(body, "Only a 64-character fingerprint is sent.", fixed = TRUE)
    expect_match(body, "Do this last, just before you collect.", fixed = TRUE)
    expect_match(body, "Date the plan", fixed = TRUE)
    session$setInputs(plan_date_btn = 1)
    expect_identical(srv$rv$plan_receipt, pd_bytes("rsa"))
    body <- as.character(output$plan_date_body$html)
    expect_match(body, "Dated .* by surveyframe test rsa\\. Download the receipt and the dated questionnaire, and keep both\\.")
    expect_identical(srv$studio_report_args()$plan_receipt, pd_bytes("rsa"))
    expect_match(body, "Date it again", fixed = TRUE)
    expect_false(grepl("sf-primary", body, fixed = TRUE))
    expect_match(body, "plan_receipt_dl.*plan_dated_sframe_dl.*plan_date_btn")
  })
})

test_that("a failed service leaves Studio undated and says what to do", {
  skip_if_not_installed("curl")
  local_mocked_bindings(curl_fetch_memory = function(url, handle) stop("Could not resolve host"), .package = "curl")
  studio_save_server(instrument = pd_sealed(), screen = "host", {
    session$setInputs(plan_date_btn = 1)
    expect_null(srv$rv$plan_receipt)
    expect_match(as.character(output$plan_date_body$html), "did not answer, so the plan is not dated", fixed = TRUE)
  })
})

test_that("Add a receipt takes a receipt for this plan and refuses a file that is not one", {
  old <- options(surveyframe.plan_date_roots = list(openssl::read_cert(file.path(pd_dir, "root.pem"))))
  on.exit(options(old), add = TRUE)
  studio_save_server(instrument = pd_sealed(), screen = "host", {
    session$setInputs(plan_receipt_in = list(name = "x.tsr", datapath = file.path(pd_dir, "refused.tsr")))
    expect_null(srv$rv$plan_receipt)
    expect_match(as.character(output$plan_date_body$html), "not a receipt this questionnaire can use", fixed = TRUE)
    session$setInputs(plan_receipt_in = list(name = "ec.tsr", datapath = file.path(pd_dir, "ec.tsr")))
    expect_identical(srv$rv$plan_receipt, pd_bytes("ec"))
  })
})

test_that("a receipt for another version says to date the plan again", {
  studio_save_server(instrument = pd_sealed(), screen = "host", {
    srv$rv$plan_receipt <- pd_bytes("other_plan")
    session$flushReact()
    expect_match(as.character(output$plan_date_body$html),
                 "The questionnaire has changed since it was dated. Date it again before you collect.", fixed = TRUE)
  })
})

test_that("the browser version offers the 3 manual ways and no button that sends", {
  old <- options(surveyframe.webr = TRUE)
  on.exit(options(old), add = TRUE)
  studio_save_server(instrument = pd_sealed(), screen = "host", {
    body <- as.character(output$plan_date_body$html)
    expect_match(body, "Register the plan on OSF", fixed = TRUE)
    expect_match(body, "Save the plan note", fixed = TRUE)
    expect_match(body, "Add a receipt (.tsr)", fixed = TRUE)
    expect_false(grepl("plan_date_btn", body, fixed = TRUE))
  })
})

test_that("the questionnaire Studio holds and the file it writes keep the receipt", {
  old <- options(surveyframe.plan_date_roots = list(openssl::read_cert(file.path(pd_dir, "root.pem"))))
  on.exit(options(old), add = TRUE)
  folder <- tempfile("studio-records-")
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  fp <- surveyframe:::sframe_content_hash(pd_sealed())
  studio_save_server(instrument = pd_sealed(), screen = "host", path = folder, {
    session$setInputs(plan_receipt_in = list(name = "rsa.tsr", datapath = file.path(pd_dir, "rsa.tsr")))
    expect_length(srv$rv$instrument$plan_records, 1L)
    expect_match(as.character(output$plan_date_body$html), "The questionnaire file holds the receipt too.", fixed = TRUE)
    expect_match(as.character(output$plan_records_body$html), "Dated 23 December 2026", fixed = TRUE)
    # The draft Studio rebuilds from Design keeps it too, with no amendment.
    expect_length(srv$draft_result()$instrument$plan_records, 1L)
    expect_null(srv$draft_result()$revision_problem)
    expect_length(srv$rv$instrument$amendments, 0L)
  })
  f <- list.files(folder, "\\.sframe$", full.names = TRUE)
  expect_length(f, 1L)
  back <- read_sframe(f)
  expect_identical(sframe_check_plan_date(back)$status, "dated")
  expect_identical(surveyframe:::sframe_content_hash(back), fp)
  expect_identical(surveyframe:::sframe_seal_state(back)$state, "sealed")
  # Opened again, Host shows it as dated with no receipt added.
  studio_save_server(instrument = back, screen = "host", {
    expect_match(as.character(output$plan_date_body$html), "Dated 23 December 2026", fixed = TRUE)
    expect_null(srv$rv$plan_receipt)
  })
})

test_that("Host records a registration as stated, says what is missing, and removes it when asked", {
  studio_save_server(instrument = pd_sealed(), screen = "host", {
    session$setInputs(registration_registry = "osf", registration_id = "", registration_url = "", registration_date = "2026-12-24")
    session$setInputs(registration_add = 1)
    expect_match(as.character(output$registration_note$html), "Give the registration's DOI", fixed = TRUE)
    session$setInputs(registration_id = "ABCDE")
    session$setInputs(registration_add = 2)
    expect_match(as.character(output$registration_note$html), "Not added:", fixed = TRUE)
    expect_length(srv$rv$instrument$plan_records, 0L)
    session$setInputs(registration_id = "https://doi.org/10.17605/OSF.IO/ABCDE", registration_date = "")
    session$setInputs(registration_add = 3)
    expect_match(as.character(output$registration_note$html), "Give the date", fixed = TRUE)
    session$setInputs(registration_date = "2026-12-24")
    session$setInputs(registration_add = 4)
    expect_identical(srv$rv$instrument$plan_records[[1]]$id, "10.17605/OSF.IO/ABCDE")
    body <- as.character(output$plan_records_body$html)
    expect_match(body, "stated by the researcher", fixed = TRUE)
    expect_match(body, "Remove the registration of 2026-12-24", fixed = TRUE)
    # The same one again is not added twice.
    session$setInputs(registration_add = 5)
    expect_match(as.character(output$registration_note$html), "holds that registration already", fixed = TRUE)
    session$setInputs(plan_record_drop = 1)
    expect_length(srv$rv$instrument$plan_records, 1L)
    session$setInputs(plan_record_drop_confirm = 1)
    expect_length(srv$rv$instrument$plan_records, 0L)
  })
})

test_that("another questionnaire does not take the receipt of the one before", {
  other <- sframe_demo("first_survey")$instrument
  studio_save_server(instrument = pd_sealed(), screen = "host", {
    srv$rv$plan_receipt <- pd_bytes("freetsa")
    session$flushReact()
    expect_identical(srv$plan_date_now()$status, "dated")
    srv$rv$builder <- surveyframe:::sframe_builder_state_from_instrument(other)
    srv$rv$instrument <- other
    session$flushReact()
    expect_null(srv$rv$plan_receipt)
    expect_null(srv$plan_date_now())
  })
})

test_that("Host records a review and a pilot, says the file travels with the name, and removes one when asked", {
  folder <- tempfile("studio-reviews-")
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  fp <- surveyframe:::sframe_content_hash(pd_sealed())
  studio_save_server(instrument = pd_sealed(), screen = "host", path = folder, {
    session$setInputs(review_type = "review", review_reviewer = "", review_recommendation = "accept with changes",
                      review_date = "", review_comments = "An invented comment.")
    session$setInputs(review_add = 1)
    expect_match(as.character(output$review_note$html), "Give the date of the review", fixed = TRUE)
    session$setInputs(review_date = "12 January")
    session$setInputs(review_add = 2)
    expect_match(as.character(output$review_note$html), "Not added:", fixed = TRUE)
    session$setInputs(review_date = "2027-01-12")
    session$setInputs(review_add = 3)
    expect_length(srv$rv$instrument$meta$reviews, 1L)
    # Left empty, no name is stored.
    expect_null(srv$rv$instrument$meta$reviews[[1]]$reviewer)
    expect_match(as.character(output$review_records_body$html), "reviewer not named", fixed = TRUE)
    session$setInputs(review_reviewer = "Invented Reviewer")
    session$setInputs(review_add = 4)
    expect_match(as.character(output$review_records_body$html), "by Invented Reviewer", fixed = TRUE)
    # The same review with another comment is a second copy of it, and waits.
    session$setInputs(review_comments = "Another comment.")
    session$setInputs(review_add = 5)
    expect_match(as.character(output$review_note$html), "the 2 copies differ in the comments", fixed = TRUE)
    session$setInputs(review_type = "pilot", pilot_n = 12, pilot_finished = 13, review_date = "2027-01-20")
    session$setInputs(review_add = 6)
    expect_match(as.character(output$review_note$html), "how many of them finished", fixed = TRUE)
    session$setInputs(pilot_finished = 11)
    session$setInputs(review_add = 7)
    expect_match(as.character(output$review_records_body$html), "12 took part, 92% finished", fixed = TRUE)
    # The draft rebuilt from Design keeps them, and asks for no amendment.
    expect_length(srv$draft_result()$instrument$meta$reviews, 2L)
    expect_null(srv$draft_result()$revision_problem)
    session$setInputs(review_drop = 1)
    expect_length(srv$rv$instrument$meta$reviews, 2L)
    session$setInputs(review_drop_confirm = 1)
    expect_length(srv$rv$instrument$meta$reviews, 1L)
    # A file the reviewer sent is added as it is.
    f <- tempfile(fileext = ".json")
    sframe_write_record(sframe_review(srv$rv$instrument, "Another Invented Reviewer", "accept", "2027-01-14"), f)
    session$setInputs(review_file = list(name = "review.json", datapath = f))
    expect_length(srv$rv$instrument$meta$reviews, 2L)
    unlink(f)
  })
  back <- read_sframe(list.files(folder, "\\.sframe$", full.names = TRUE))
  expect_identical(nrow(sframe_get_records(back)), 3L)
  expect_identical(surveyframe:::sframe_content_hash(back), fp)
  expect_identical(surveyframe:::sframe_seal_state(back)$state, "sealed")
  app <- paste(readLines(system.file("shiny", "app.R", package = "surveyframe"), encoding = "UTF-8"), collapse = "\n")
  expect_match(app, "The questionnaire file travels with this record.", fixed = TRUE)
})
