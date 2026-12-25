# tests/testthat/test-seal.R
#
# A seal fixes 1 version of a survey. It sits outside the content hash, it
# travels in the file, and a change after it needs an amendment.

seal_study <- function(...) {
  ins <- sframe_instrument("Sealed study", components = list(sframe_item("q1", "First wording", type = "text")), ...)
  ins$meta$created_at <- "2026-12-25T08:00:00Z"
  as_sframe(validate_sframe(ins))
}
seal_file <- function(ins) { f <- tempfile(fileext = ".sframe"); write_sframe(ins, f); f }
seal_app <- "https://script.google.com/macros/s/INVENTED/exec"

test_that("a seal changes no content, and a sealed file opens as sealed", {
  ins <- seal_study()
  out <- seal_sframe(ins)
  expect_identical(sframe_content_hash(out), sframe_content_hash(ins))
  back <- read_sframe(seal_file(out))
  expect_identical(sframe_seal_state(back)$state, "sealed")
  expect_identical(back$seal, out$seal)
  # Sealing the same content again adds nothing.
  expect_length(seal_sframe(back)$seal, 1)
  # A draft's file has no such field.
  expect_false("seal" %in% names(jsonlite::fromJSON(seal_file(ins), simplifyVector = FALSE)))
})

test_that("where the answers are stored is inside the seal, the web app address is not", {
  out <- seal_sframe(seal_study(), storage = "own_file", access = "2 people", retention = "1 year")
  expect_identical(read_sframe(seal_file(out))$study$storage,
                   list(place = "own_file", access = "2 people", retention = "1 year"))
  expect_error(seal_sframe(out, storage = "google_sheet"), "is an amendment")
  addressed <- sframe_set_collection_endpoint(out, seal_app)
  expect_identical(sframe_seal_state(addressed)$state, "sealed")
  expect_no_error(seal_file(addressed))
  expect_error(seal_sframe(seal_study(), storage = "my drawer"), class = "sframe_error")
})

test_that("a change after the seal needs an amendment, which keeps the seal", {
  back <- read_sframe(seal_file(seal_sframe(seal_study())))
  changed <- back
  changed$items[[1]]$label <- "Second wording"
  expect_error(seal_file(changed), "sealed as version 0.1.0")
  # Built in the session, with no file read, the seal still holds.
  attr(changed, "sframe_origin") <- NULL
  expect_error(seal_file(changed), "sealed as version 0.1.0")
  done <- amend_sframe(back, changed, reason_code = "instrument_revision", reason_text = "Clearer.",
                       deviation_report = "The question was reworded.")
  again <- read_sframe(seal_file(done))
  expect_identical(sframe_seal_state(again)$state, "amended")
  expect_match(sframe_seal_sentence(again), "1 amendment is recorded since")
  resealed <- read_sframe(seal_file(seal_sframe(again)))
  expect_length(resealed$seal, 2)
  expect_identical(sframe_seal_state(resealed)$state, "sealed")
})

test_that("a seal cannot be dropped or altered, and a new questionnaire starts as a draft", {
  back <- read_sframe(seal_file(seal_sframe(seal_study())))
  gone <- back; gone$seal <- NULL
  expect_error(seal_file(gone), "removed or altered")
  old <- back; old$seal[[1]]$sealed_at <- "2020-01-01T00:00:00Z"
  expect_error(seal_file(old), "removed or altered")
  expect_error(write_sframe(back, tempfile(fileext = ".sframe"), new_instrument = TRUE), "Clear the seal first")
  gone$meta$title <- "Another study"
  expect_no_error(write_sframe(gone, tempfile(fileext = ".sframe"), new_instrument = TRUE))
})

test_that("the builder gives the same content hash for a sealed file and keeps the seal and storage", {
  out <- sframe_set_collection_endpoint(seal_sframe(seal_study(), storage = "google_sheet", access = "2 people"), seal_app)
  ctx <- builder_context()
  builder_open(ctx, out)
  expect_identical(ctx$get("sframeContentHash(sframePayload())"), out$seal[[1]]$content_hash)
  back <- read_sframe(builder_save(ctx))
  expect_identical(back$seal, out$seal)
  expect_identical(back$study$storage, out$study$storage)
  expect_identical(sframe_seal_state(back)$state, "sealed")
})

test_that("every demo keeps its hash and holds no seal, and its plan reads Draft", {
  for (id in sframe_list_demos()$name) {
    ins <- sframe_demo(id, preview = FALSE)$instrument
    expect_null(ins$seal, info = id)
    expect_null(ins$collection, info = id)
    expect_identical(sframe_content_hash(read_sframe(seal_file(ins))), sframe_content_hash(ins), info = id)
  }
  expect_match(sframe_seal_sentence(seal_study()), "^Draft\\.")
})

test_that("Studio seals from the dialog, keeps the seal through a save, and asks for an amendment", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(collect_endpoint = "")
    session$setInputs(seal_btn = 1)
    session$setInputs(seal_confirm = 1)
    expect_match(srv$seal_note(), "Choose where the answers will be stored")
    expect_false(srv$studio_locked())
    session$setInputs(seal_storage = "own_file", seal_access = " ", seal_retention = "1 year", seal_confirm = 2)
    expect_identical(sframe_seal_state(srv$rv$instrument)$state, "sealed")
    expect_identical(srv$rv$instrument$study$storage, list(place = "own_file", retention = "1 year"))
    expect_true(srv$studio_locked())
    expect_match(as.character(output$seal_body$html), "Sealed as version 0.1.0", fixed = TRUE)
    # The builder holds no seal. Its save keeps Studio's.
    same <- srv$rv$instrument; same$seal <- NULL
    session$setInputs(builder_sframe = studio_save_builder_text(same))
    expect_identical(sframe_seal_state(srv$rv$instrument)$state, "sealed")
    # A Google Sheet is another place than the one sealed.
    session$setInputs(collect_endpoint = seal_app)
    session$elapse(900)
    expect_match(as.character(output$host_storage_note$html), "A file on your computer", fixed = TRUE)
    expect_null(srv$rv$instrument$collection)
    expect_false(srv$host_passed_state())
  }, instrument = seal_study())
})

test_that("Studio takes a web app address into a survey sealed for a Google Sheet", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(collect_endpoint = "")
    session$setInputs(seal_storage = "google_sheet", seal_confirm = 1)
    session$setInputs(collect_endpoint = seal_app)
    session$elapse(900)
    expect_identical(sframe_collection_endpoint(srv$rv$instrument), seal_app)
    expect_identical(sframe_seal_state(srv$rv$instrument)$state, "sealed")
    expect_length(srv$rv$instrument$amendments, 0)
    expect_null(output$host_storage_note$html)
  }, instrument = seal_study())
})

test_that("the report says when the plan was sealed, and a draft's report does not", {
  d <- sframe_demo("two_group", preview = FALSE)
  page <- function(ins) {
    f <- tempfile(fileext = ".html")
    old <- options(surveyframe.use_quarto = FALSE)
    on.exit(options(old), add = TRUE)
    suppressMessages(render_report(ins, data = d$responses, output_file = f))
    paste(readLines(f, warn = FALSE), collapse = " ")
  }
  expect_match(page(seal_sframe(d$instrument)), "Sealed as version", fixed = TRUE)
  expect_false(grepl("Sealed as version", page(d$instrument), fixed = TRUE))
})
