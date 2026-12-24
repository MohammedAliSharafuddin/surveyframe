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
  expect_match(src, 'shiny::conditionalPanel("input.host_route !== \'postgres\'",\n        tags$div(class = "card",\n          tags$div(class = "card-title", "The Google Sheet that receives the answers")',
               fixed = TRUE)
})

test_that("the PostgreSQL test passes, holds for its settings, and opens the app", {
  s <- studio_pg_env()
  tbl <- paste0("sf_studio_", paste(sample(letters, 8, TRUE), collapse = ""))
  on.exit({
    con <- surveyframe:::sframe_pg_connect(s)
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
