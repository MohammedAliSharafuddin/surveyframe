# tests/testthat/test-studio-postgres-route.R
#
# SurveyStudio's PostgreSQL route: Host offers it beside the Google Sheet,
# its test creates the table and writes, reads and undoes a test answer, a
# pass belongs to the settings it was made with, the survey app downloads
# once the test passes, Responses reads the table, and unfinished answers
# go only after a confirmation. The database tests need a PostgreSQL
# server, named by SURVEYFRAME_TEST_DB_HOST and the other
# SURVEYFRAME_TEST_DB_ variables. Invented data only.

skip_if_not_installed("shiny")

studio_pg_env <- function() {
  host <- Sys.getenv("SURVEYFRAME_TEST_DB_HOST", "")
  if (!nzchar(host)) skip("No PostgreSQL server for the tests")
  skip_if_not_installed("DBI")
  skip_if_not_installed("RPostgres")
  list(host = host, port = Sys.getenv("SURVEYFRAME_TEST_DB_PORT", "5432"),
       dbname = Sys.getenv("SURVEYFRAME_TEST_DB_NAME"), user = Sys.getenv("SURVEYFRAME_TEST_DB_USER"),
       password = Sys.getenv("SURVEYFRAME_TEST_DB_PASSWORD"),
       sslmode = Sys.getenv("SURVEYFRAME_TEST_DB_SSLMODE", "disable"))
}

test_that("Host offers both routes, and the Google steps show only for the sheet", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(src, '"Google Sheet" = "sheet", "PostgreSQL database" = "postgres"', fixed = TRUE)
  # Each route's cards carry its class, and the page shows 1 route's at a time.
  expect_match(src, 'tags$div(class = "card sf-route-sheet", id = "host-sheet-card",', fixed = TRUE)
  expect_match(src, 'tags$div(class = "card sf-route-pg", id = "host-pg-card",', fixed = TRUE)
  expect_match(src, "html:not([data-sf-route='postgres']) .sf-route-pg { display: none !important; }", fixed = TRUE)
  expect_match(src, "html[data-sf-route='postgres'] .sf-route-sheet { display: none !important; }", fixed = TRUE)
})

test_that("the PostgreSQL test passes, holds for its settings, and opens the app", {
  s <- studio_pg_env()
  tbl <- paste0("sf_studio_", paste(sample(letters, 8, TRUE), collapse = ""))
  on.exit({
    con <- surveyframe:::sframe_pg_connect(s)
    for (f in surveyframe:::sframe_pg_function_signatures(con, tbl)) DBI::dbExecute(con, paste0("DROP FUNCTION IF EXISTS ", f))
    DBI::dbExecute(con, paste0("DROP TABLE IF EXISTS ", tbl))
    DBI::dbDisconnect(con)
  }, add = TRUE)
  ins <- studio_save_one_question()
  zipped <- NULL
  studio_save_server({
    session$setInputs(host_route = "postgres", pg_host = s$host, pg_port = s$port, pg_dbname = s$dbname,
                      pg_user = s$user, pg_sslmode = s$sslmode, pg_table = tbl)
    session$setInputs(pg_password = s$password)
    expect_identical(srv$pg_password_held(), s$password)
    expect_false(isTRUE(srv$host_passed_state()))
    session$setInputs(host_pg_test_btn = 1)
    expect_true(isTRUE(srv$host_passed_state()))
    expect_match(as.character(output$host_pg_status$html), "was read back and was undone", fixed = TRUE)
    zipped <<- utils::unzip(output$host_pg_app_dl, list = TRUE)$Name
    # A new table name needs a new test.
    session$setInputs(pg_table = paste0(tbl, "x"))
    expect_false(isTRUE(srv$host_passed_state()))
    session$setInputs(pg_table = tbl)
    expect_true(isTRUE(srv$host_passed_state()))
    # A wrong password is refused in plain words, and the pass goes.
    session$setInputs(pg_password = "not-the-password")
    session$setInputs(host_pg_test_btn = 2)
    expect_false(isTRUE(srv$host_passed_state()))
    expect_match(as.character(output$host_pg_status$html), "refused the login", fixed = TRUE)
  }, instrument = ins, screen = "host")
  files <- zipped
  expect_true(any(grepl("_survey_app/app.R$", files)))
  expect_true(any(grepl("_survey_app/survey.sframe$", files)))
  expect_false(any(grepl("\\.Renviron$", files)))
})

test_that("Responses reads the table, and deletes unfinished answers only after a confirmation", {
  s <- studio_pg_env()
  tbl <- paste0("sf_studio_", paste(sample(letters, 8, TRUE), collapse = ""))
  on.exit({
    con <- surveyframe:::sframe_pg_connect(s)
    for (f in surveyframe:::sframe_pg_function_signatures(con, tbl)) DBI::dbExecute(con, paste0("DROP FUNCTION IF EXISTS ", f))
    DBI::dbExecute(con, paste0("DROP TABLE IF EXISTS ", tbl))
    DBI::dbDisconnect(con)
  }, add = TRUE)
  ins <- studio_save_one_question()
  sframe_postgres_setup(ins, tbl, s)
  store <- sframe_postgres_store(tbl, s)
  store(sframe_response_row(ins, list(q1 = "4"), list(), Sys.time()))
  part <- sframe_response_row(ins, list(q1 = "2"), list(), Sys.time())
  part$sframe_complete <- "false"
  store(part)
  count <- function() {
    con <- surveyframe:::sframe_pg_connect(s)
    on.exit(DBI::dbDisconnect(con))
    as.numeric(DBI::dbGetQuery(con, paste0("SELECT count(*) AS n FROM ", tbl))$n)
  }
  studio_save_server({
    session$setInputs(host_route = "postgres", pg_host = s$host, pg_port = s$port, pg_dbname = s$dbname,
                      pg_user = s$user, pg_sslmode = s$sslmode, pg_table = tbl, pg_password = s$password)
    session$setInputs(load_pg_btn = 1)
    expect_identical(nrow(srv$rv$responses), 1L)
    session$setInputs(pg_delete_btn = 1)
    # The button only asks. Both rows are still there.
    expect_identical(count(), 2)
    session$setInputs(pg_delete_confirm = 1)
    expect_identical(count(), 1)
  }, instrument = ins, screen = "responses")
})

test_that("in the browser, naming a PostgreSQL table opens Collect without a test", {
  local_mocked_bindings(sframe_in_webr = function() TRUE)
  src <- sframe_installed_text("inst", "shiny", "app.R")
  # Date your plan shows on either route, before any test.
  expect_match(src, 'shiny::conditionalPanel("output.plan_date_open",\n          tags$div(class = "card", id = "plan-date-card"', fixed = TRUE)
  ins <- studio_save_one_question()
  studio_save_server({
    expect_false(isTRUE(srv$host_ready_state()))
    session$setInputs(host_route = "postgres", pg_table = "wellbeing_2027")
    # Nothing was tested, so no test passed, but Host is done.
    expect_false(isTRUE(srv$host_passed_state()))
    expect_true(isTRUE(srv$host_ready_state()))
    session$setInputs(pg_table = "2027 wellbeing")
    expect_false(isTRUE(srv$host_ready_state()))
    # The Google Sheet route still needs its test in the browser.
    session$setInputs(host_route = "sheet", collect_endpoint = "https://script.google.com/macros/s/X/exec")
    expect_false(isTRUE(srv$host_ready_state()))
  }, instrument = ins, screen = "host")
})

test_that("each questionnaire is offered its own table, and a typed name stays", {
  first <- studio_save_one_question()
  first$meta$title <- "Wellbeing at work 2027"
  studio_save_server({
    sent <- list()
    session$sendInputMessage <- function(inputId, message) {
      if (identical(inputId, "pg_table")) sent[[length(sent) + 1L]] <<- message$value
    }
    session$flushReact()
    expect_identical(srv$pg_suggested()$name, sframe_pg_table_name("Wellbeing at work 2027"))
    session$setInputs(pg_table = srv$pg_suggested()$name)
    # A new title moves the suggestion while the box still holds the last one.
    ins <- srv$rv$instrument; ins$meta$title <- "Sleep diary"
    srv$rv$builder <- sframe_builder_state_from_instrument(ins); srv$rv$instrument <- ins
    session$flushReact()
    expect_identical(sent[[length(sent)]], "sleep_diary")
    # A name the researcher typed stays.
    session$setInputs(pg_table = "my_own_table")
    n <- length(sent)
    ins$meta$title <- "Sleep diary, wave 2"
    srv$rv$builder <- sframe_builder_state_from_instrument(ins); srv$rv$instrument <- ins
    session$flushReact()
    expect_identical(length(sent), n)
  }, instrument = first, screen = "host")
})

test_that("the database settings are remembered for the study, and the password never is", {
  skip_if_not_installed("shiny")
  old_store <- options(surveyframe.interp_store_dir = tempfile("collect-"))
  on.exit(options(old_store), add = TRUE)
  ins <- sframe_instrument("Kept database", components = list(sframe_item("q1", "Q?", type = "text")))
  ins$meta$created_at <- "2026-12-25T08:00:00Z"
  ins <- seal_sframe(ins, storage = "own_file")
  studio_save_server({
    session$setInputs(collect_endpoint = "", host_route = "postgres", pg_host = "db.example.org", pg_port = "5432",
                      pg_dbname = "study", pg_user = "owner", pg_sslmode = "require", pg_table = "kept",
                      pg_survey_login = "survey_app", collect_app_link = "")
    session$setInputs(pg_password = "INVENTED-PW")
    kept <- srv$collect_now()$pg
    expect_identical(kept$route, "postgres")
    expect_identical(kept$pg_host, "db.example.org")
    expect_false(any(grepl("INVENTED-PW", unlist(kept), fixed = TRUE)))
    # Sealed for a file on the computer, so the database is an amendment.
    expect_match(as.character(output$host_storage_note$html), "A PostgreSQL database", fixed = TRUE)
    expect_false(srv$host_passed_state())
  }, instrument = ins)
  files <- list.files(getOption("surveyframe.interp_store_dir"), full.names = TRUE, recursive = TRUE)
  expect_false(any(grepl("INVENTED-PW", unlist(lapply(files, readLines, warn = FALSE)), fixed = TRUE)))
  # The next session fills the boxes again.
  studio_save_server({
    boxes <- list()
    session$sendInputMessage <- function(inputId, message) boxes[[inputId]] <<- message$value
    srv$pg_filled(NULL)
    srv$rv$store_pending <- TRUE
    session$flushReact()
    expect_identical(boxes$host_route, "postgres")
    expect_identical(boxes$pg_host, "db.example.org")
    expect_identical(boxes$pg_table, "kept")
  }, instrument = ins)
})
