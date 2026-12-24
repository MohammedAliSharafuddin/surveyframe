# tests/testthat/test-survey-module-saving.R
#
# How the survey module hands a response to on_submit. 3 faults, found while
# reviewing a self-hosted database route:
# 1. on_submit got a named list, so DBI::dbAppendTable(), which takes a data
#    frame and which our own page suggests, refused it. run_survey() passes
#    a data frame.
# 2. Each press of Submit made new identifiers, so a save that reached the
#    database and then reported an error was stored twice when the
#    respondent pressed Submit again.
# 3. The respondent saw the database's own error message, which can name a
#    host, a table or a user.
# Invented data only.

skip_if_not_installed("shiny")

save_instrument <- function() {
  sframe_instrument(title = "Saving", components = list(
    sframe_item("t1", "Comment", "text")))
}

submit_twice <- function(on_submit) {
  shiny::testServer(sframe_survey_server,
                    args = list(instrument = save_instrument(), on_submit = on_submit), {
    session$setInputs(sf_start = 1)
    session$setInputs(sf1_t1 = "fine")
    suppressWarnings(session$setInputs(sf_next = 1))
    suppressWarnings(session$setInputs(sf_next = 2))
  })
}

test_that("on_submit gets a 1-row data frame, as a table writer takes it", {
  got <- NULL
  submit_twice(function(r) { got <<- r; invisible(NULL) })
  expect_s3_class(got, "data.frame")
  expect_identical(nrow(got), 1L)
  expect_identical(names(got)[1:2], c("response_id", "respondent_id"))
  expect_identical(got$t1, "fine")
  # Every column is a plain vector, so a table writer stores 1 value a cell.
  expect_false(any(vapply(got, is.list, logical(1))))
  expect_true(all(lengths(got) == 1L))
})

test_that("a second press of Submit after a failed save carries the same identifiers", {
  calls <- list()
  submit_twice(function(r) {
    calls[[length(calls) + 1]] <<- r
    # The row reached the store, and then the store reported an error.
    if (length(calls) == 1) stop("connection reset after the write")
    invisible(NULL)
  })
  expect_length(calls, 2)
  expect_identical(calls[[1]]$response_id, calls[[2]]$response_id)
  expect_identical(calls[[1]]$respondent_id, calls[[2]]$respondent_id)
  expect_identical(calls[[1]]$response_id, calls[[1]]$respondent_id)
  # A store keyed on the identifier keeps 1 row.
  kept <- unique(vapply(calls, function(r) r$respondent_id, ""))
  expect_length(kept, 1)
})

test_that("2 respondents get different identifiers", {
  ids <- character(0)
  for (k in 1:2) submit_twice(function(r) { ids <<- c(ids, r$respondent_id); invisible(NULL) })
  expect_length(unique(ids), 2)
})

test_that("the respondent never sees the database's own message", {
  shown <- character(0)
  warned <- character(0)
  testthat::local_mocked_bindings(
    showNotification = function(ui, ...) { shown <<- c(shown, as.character(ui)); invisible(NULL) },
    .package = "shiny")
  withCallingHandlers(
    shiny::testServer(sframe_survey_server,
                      args = list(instrument = save_instrument(),
                                  on_submit = function(r) stop("FATAL: password authentication failed for user \"survey_admin\" on db.example.internal")), {
      session$setInputs(sf_start = 1)
      session$setInputs(sf1_t1 = "fine")
      session$setInputs(sf_next = 1)
    }),
    warning = function(w) { warned <<- c(warned, conditionMessage(w)); invokeRestart("muffleWarning") })
  expect_length(shown, 1)
  expect_match(shown, "could not be saved", fixed = TRUE)
  expect_no_match(shown, "survey_admin", fixed = TRUE)
  expect_no_match(shown, "example.internal", fixed = TRUE)
  # The researcher still finds the reason in the R console.
  expect_true(any(grepl("survey_admin", warned, fixed = TRUE)))
})

test_that("run_survey()'s messages to the participant hold no error text", {
  row <- data.frame(t1 = "a")
  dir <- tempfile(); dir.create(dir)
  res <- suppressWarnings(sframe_persist_response(row, dir, NULL, NULL))
  expect_identical(res$message, sframe_ui_text("en", "save_failed"))
  res2 <- suppressWarnings(sframe_persist_response(row, tempfile(fileext = ".csv"),
                                                   function(r) stop("FATAL: role survey_admin"), NULL))
  expect_identical(res2$message, sframe_ui_text("en", "step_failed"))
  expect_warning(sframe_persist_response(row, tempfile(fileext = ".csv"),
                                         function(r) stop("FATAL: role survey_admin"), NULL),
                 "survey_admin")
})

test_that("on_submit's row has no list columns for a choose-any and a matrix question", {
  ins <- sframe_instrument(title = "Saving", components = list(
    sframe_choice_set("yn", values = c("a", "b", "c"), labels = c("Apples", "Bananas", "Cherries")),
    sframe_choice_set("agree3", values = 1:3, labels = c("Disagree", "Neutral", "Agree")),
    sframe_item("fruit", "Which do you eat?", "multiple_choice", choice_set = "yn"),
    sframe_item("grid", "How far do you agree?", "matrix", choice_set = "agree3",
                matrix_items = c("taste", "price"))))
  got <- NULL
  shiny::testServer(sframe_survey_server,
                    args = list(instrument = ins, on_submit = function(r) { got <<- r; invisible(NULL) }), {
    session$setInputs(sf_start = 1)
    session$setInputs(sf1_fruit = c("a", "c"), sf1_grid__1 = "3", sf1_grid__2 = "2")
    suppressWarnings(session$setInputs(sf_next = 1))
    suppressWarnings(session$setInputs(sf_next = 2))
  })
  expect_s3_class(got, "data.frame")
  expect_identical(nrow(got), 1L)
  expect_false(any(vapply(got, is.list, logical(1))))
  expect_true(all(lengths(got) == 1L))
  expect_identical(c(got$fruit__a, got$fruit__c, got$grid__taste, got$grid__price), c("1", "1", "3", "2"))
})
