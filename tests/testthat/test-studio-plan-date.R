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
