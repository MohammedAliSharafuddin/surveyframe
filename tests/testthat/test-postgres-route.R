# tests/testthat/test-postgres-route.R
#
# PostgreSQL as a collection route. These tests need a PostgreSQL server:
# set SURVEYFRAME_TEST_DB_HOST, _PORT, _NAME, _USER, _PASSWORD and
# _SSLMODE. They skip without one. CI runs them against a PostgreSQL
# service on Ubuntu. Invented data only.

pg_settings <- function() {
  host <- Sys.getenv("SURVEYFRAME_TEST_DB_HOST", "")
  if (!nzchar(host)) testthat::skip("No PostgreSQL server for the tests")
  testthat::skip_if_not_installed("DBI")
  testthat::skip_if_not_installed("RPostgres")
  list(host = host, port = Sys.getenv("SURVEYFRAME_TEST_DB_PORT", "5432"),
       dbname = Sys.getenv("SURVEYFRAME_TEST_DB_NAME"), user = Sys.getenv("SURVEYFRAME_TEST_DB_USER"),
       password = Sys.getenv("SURVEYFRAME_TEST_DB_PASSWORD"),
       sslmode = Sys.getenv("SURVEYFRAME_TEST_DB_SSLMODE", "disable"))
}

pg_query <- function(s, sql) {
  con <- surveyframe:::sframe_pg_connect(s)
  on.exit(DBI::dbDisconnect(con))
  DBI::dbGetQuery(con, sql)
}

# Each test makes its own table. The last test drops them all.
pg_made <- new.env()
pg_table <- function(s) {
  tbl <- paste0("sf_test_", tolower(paste(sample(letters, 10, TRUE), collapse = "")))
  pg_made$tables <- c(pg_made$tables, tbl)
  pg_made$settings <- s
  tbl
}

pg_instrument <- function(extra = list()) {
  cs <- sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA"))
  ms <- sframe_choice_set("ms", 1:3, c("X", "Y", "Z"))
  sframe_instrument("Database route", components = c(list(cs, ms,
    sframe_item("q1", "One", "likert", choice_set = "ag5", required = TRUE, page = 1),
    sframe_item("q2", "Text", "text", page = 2),
    sframe_item("mc", "Many", "multiple_choice", choice_set = "ms", page = 2),
    sframe_item("mx", "Matrix", "matrix", choice_set = "ag5", matrix_items = c("a", "b"), page = 3)), extra))
}

test_that("setup creates the table once and adds a column for a new question", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  cols <- sframe_postgres_setup(ins, tbl, s)
  expect_silent(sframe_postgres_setup(ins, tbl, s))
  have <- pg_query(s, paste0("SELECT column_name FROM information_schema.columns WHERE table_name = '", tbl, "'"))$column_name
  expect_setequal(have, cols)
  expect_true(all(sframe_response_template_columns(ins) %in% have))
  rls <- pg_query(s, paste0("SELECT relrowsecurity FROM pg_class WHERE relname = '", tbl, "'"))$relrowsecurity
  expect_true(isTRUE(rls))
  ins2 <- pg_instrument(list(sframe_item("q9", "New", "text", page = 3)))
  sframe_postgres_setup(ins2, tbl, s)
  have2 <- pg_query(s, paste0("SELECT column_name FROM information_schema.columns WHERE table_name = '", tbl, "'"))$column_name
  expect_true("q9" %in% have2)
})

test_that("the test writes, reads and undoes, and says plainly what is wrong", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  expect_error(sframe_postgres_test(ins, tbl, s), "has not been set up for this survey yet")
  sframe_postgres_setup(ins, tbl, s)
  expect_true(sframe_postgres_test(ins, tbl, s))
  expect_equal(as.numeric(pg_query(s, paste0("SELECT count(*) AS n FROM ", tbl))$n), 0)
  bad <- s; bad$password <- "not-the-password"
  e <- tryCatch(sframe_postgres_test(ins, tbl, bad), error = function(e) e)
  expect_match(conditionMessage(e), "refused the login", fixed = TRUE)
  expect_no_match(conditionMessage(e), s$user, fixed = TRUE)
  far <- s; far$port <- "1"
  expect_error(sframe_postgres_test(ins, tbl, far), "could not be reached")
})

test_that("a long column name is refused with the names to shorten", {
  ins <- pg_instrument(list(sframe_item(paste0(strrep("a", 60), "x1"), "Long", "matrix", choice_set = "ag5",
                                        matrix_items = c("long_row_1", "long_row_2"))))
  expect_error(surveyframe:::sframe_pg_columns(ins), "63 bytes")
})

test_that("a save that landed and then failed, and a retry, leave 1 row", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  sframe_postgres_setup(ins, tbl, s)
  store <- sframe_postgres_store(tbl, s)
  first <- TRUE
  flaky <- function(r) { store(r); if (first) { first <<- FALSE; stop("connection reset after the write") } }
  shiny::testServer(sframe_survey_server, args = list(instrument = ins, on_submit = flaky), {
    session$setInputs(sf_start = 1)
    session$setInputs(sf1_q1 = "4"); session$setInputs(sf_next = 1)
    session$setInputs(sf1_q2 = "it's; \"fine\" \u00e9'); DROP TABLE x; --"); session$setInputs(sf_next = 2)
    suppressWarnings(session$setInputs(sf_next = 3))
    session$setInputs(sf_next = 4)
  })
  got <- pg_query(s, paste0("SELECT * FROM ", tbl))
  expect_identical(nrow(got), 1L)
  expect_identical(got$q2, "it's; \"fine\" \u00e9'); DROP TABLE x; --")
  expect_identical(got$sframe_complete, "true")
})

test_that("the survey saves after every page and a resume link opens the answers again", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  sframe_postgres_setup(ins, tbl, s)
  store <- sframe_postgres_store(tbl, s)
  key <- NULL
  shiny::testServer(sframe_survey_server, args = list(instrument = ins, on_submit = store, on_page = store,
                                                      resume = sframe_postgres_resume(tbl, s)), {
    session$setInputs(sf_start = 1)
    session$setInputs(sf1_q1 = "4"); session$setInputs(sf_next = 1)
    session$setInputs(sf1_q2 = "half way"); session$setInputs(sf1_mc = c("1", "3")); session$setInputs(sf_next = 2)
    key <<- state$resume_key
  })
  part <- pg_query(s, paste0("SELECT * FROM ", tbl))
  expect_identical(nrow(part), 1L)
  expect_identical(part$sframe_complete, "false")
  expect_identical(part$sframe_page, "3")
  expect_identical(part$q2, "half way")
  expect_match(key, "^[A-Za-z0-9]{32}$")
  # Unfinished answers stay out of the responses unless asked for.
  expect_identical(nrow(read_postgres_responses(ins, tbl, settings = s)), 0L)
  expect_identical(nrow(suppressWarnings(read_postgres_responses(ins, tbl, include_unfinished = TRUE, settings = s))), 1L)

  # The respondent comes back through the link, on another visit.
  testthat::local_mocked_bindings(sframe_module_resume_key = function(session) key)
  shiny::testServer(sframe_survey_server, args = list(instrument = ins, on_submit = store, on_page = store,
                                                      resume = sframe_postgres_resume(tbl, s)), {
    session$flushReact()
    expect_identical(state$screen, "survey")
    expect_identical(state$page, 3L)
    expect_identical(state$response_id, part$respondent_id)
    expect_identical(values_rx()$q2, "half way")
    expect_identical(as.character(values_rx()$mc), c("1", "3"))
    session$setInputs(sf1_mx__1 = "5"); session$setInputs(sf1_mx__2 = "2")
    session$setInputs(sf_next = 1)
    expect_identical(state$screen, "thankyou")
  })
  done <- pg_query(s, paste0("SELECT * FROM ", tbl))
  expect_identical(nrow(done), 1L)
  expect_identical(done$sframe_complete, "true")
  expect_identical(done$q1, "4")
  expect_identical(done$q2, "half way")
  expect_true(is.na(done$sframe_resume_key))
  expect_true(is.na(done$sframe_answers))
  r <- read_postgres_responses(ins, tbl, settings = s)
  expect_identical(nrow(r), 1L)
  expect_false(any(c("sframe_resume_key", "sframe_answers", "sframe_page") %in% names(r)))

  # The link no longer opens anything once the response is submitted.
  expect_null(sframe_postgres_resume(tbl, s)(key))
})

test_that("unfinished answers are deleted only when asked, and submitted ones stay", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  sframe_postgres_setup(ins, tbl, s)
  store <- sframe_postgres_store(tbl, s)
  for (finish in c(TRUE, FALSE, FALSE)) {
    shiny::testServer(sframe_survey_server, args = list(instrument = ins, on_submit = store, on_page = store), {
      session$setInputs(sf_start = 1)
      session$setInputs(sf1_q1 = "3"); session$setInputs(sf_next = 1)
      if (finish) { session$setInputs(sf_next = 2); session$setInputs(sf_next = 3) }
    })
  }
  expect_equal(as.numeric(pg_query(s, paste0("SELECT count(*) AS n FROM ", tbl))$n), 3)
  expect_equal(as.numeric(sframe_postgres_delete_unfinished(tbl, s)), 2)
  left <- pg_query(s, paste0("SELECT sframe_complete FROM ", tbl))
  expect_identical(left$sframe_complete, "true")
})

test_that("run_survey() rows go into the same table", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  sframe_postgres_setup(ins, tbl, s)
  row <- sframe_response_row(ins, list(q1 = "2", q2 = "from run_survey"), list(), Sys.time())
  sframe_postgres_store(tbl, s)(row)
  got <- pg_query(s, paste0("SELECT q2, sframe_complete FROM ", tbl))
  expect_identical(got$q2, "from run_survey")
  expect_identical(got$sframe_complete, "true")
})

test_that("the written app holds no settings and names the database packages", {
  ins <- pg_instrument()
  dir <- export_survey_app(ins, file.path(tempfile("app")), "survey_responses")
  expect_setequal(list.files(dir, all.files = TRUE, no.. = TRUE),
                  c("app.R", "survey.sframe", ".Renviron.example", ".gitignore", "README.md"))
  app <- readLines(file.path(dir, "app.R"))
  expect_true(any(grepl('requireNamespace("DBI")', app, fixed = TRUE)))
  expect_true(any(grepl('requireNamespace("RPostgres")', app, fixed = TRUE)))
  expect_true(any(grepl("on_page = store", app, fixed = TRUE)))
  expect_false(any(grepl("SURVEYFRAME_DB_PASSWORD=.", readLines(file.path(dir, ".Renviron.example")))))
  expect_true(".Renviron" %in% readLines(file.path(dir, ".gitignore")))
  # The route writes nothing into the questionnaire: the file is the one
  # write_sframe() writes anywhere else.
  plain <- tempfile(fileext = ".sframe")
  write_sframe(ins, plain)
  expect_identical(sframe_content_hash(read_sframe(file.path(dir, "survey.sframe"))),
                   sframe_content_hash(read_sframe(plain)))
  expect_no_error(parse(file.path(dir, "app.R")))
  off <- export_survey_app(ins, file.path(tempfile("app")), "survey_responses", save_pages = FALSE)
  expect_false(any(grepl("on_page", readLines(file.path(off, "app.R")), fixed = TRUE)))
  expect_error(export_survey_app(ins, tempfile(), "1bad name"), "letters, digits and underscores")
})

test_that("settings left out are named by their variable, never their value", {
  testthat::skip_if_not_installed("DBI")
  testthat::skip_if_not_installed("RPostgres")
  e <- tryCatch(surveyframe:::sframe_pg_connect(list(host = "", dbname = "", user = "", password = "secret-xyz")),
                error = function(e) e)
  expect_match(conditionMessage(e), "SURVEYFRAME_DB_HOST", fixed = TRUE)
  expect_no_match(conditionMessage(e), "secret-xyz", fixed = TRUE)
})

test_that("the survey login saves and resumes 1 response by key, and cannot read the table", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  role <- paste0("sf_survey_", tolower(paste(sample(letters, 8, TRUE), collapse = "")))
  pw <- paste(sample(c(letters, 0:9), 24, TRUE), collapse = "")
  made <- tryCatch({
    pg_query(s, paste0("CREATE ROLE ", role, " LOGIN PASSWORD '", pw, "'")); TRUE
  }, error = function(e) FALSE)
  if (!made) skip("The test login may not create a second login")
  pg_made$roles <- c(pg_made$roles, role)
  sframe_postgres_setup(ins, tbl, s, survey_login = role)
  survey <- s; survey$user <- role; survey$password <- pw
  # The app's start check passes with the survey login.
  expect_true(sframe_postgres_test(ins, tbl, survey))
  store <- sframe_postgres_store(tbl, survey)
  key_a <- sframe_new_resume_key(); key_b <- sframe_new_resume_key()
  for (k in c(key_a, key_b)) {
    row <- sframe_response_row(ins, list(q1 = "4"), list(), Sys.time(), response_id = paste0("R_", k))
    row$sframe_complete <- "false"; row$sframe_page <- "2"; row$sframe_resume_key <- k
    store(row)
  }
  # The survey login reads no row of the table.
  e <- tryCatch(pg_query(survey, paste0("SELECT * FROM ", tbl)), error = function(e) e)
  expect_true(inherits(e, "error"))
  expect_match(conditionMessage(e), "permission denied", fixed = TRUE)
  # It opens 1 unfinished response, only with its key.
  got <- sframe_postgres_resume(tbl, survey)(key_a)
  expect_identical(nrow(got), 1L)
  expect_identical(got$respondent_id, paste0("R_", key_a))
  expect_null(sframe_postgres_resume(tbl, survey)(sframe_new_resume_key()))
  # The table holds a hash of each key, never the key.
  keys <- pg_query(s, paste0("SELECT sframe_resume_key FROM ", tbl))$sframe_resume_key
  expect_false(any(keys %in% c(key_a, key_b)))
  expect_true(all(grepl("^[0-9a-f]{64}$", keys)))
  # Start again deletes that respondent's row, and only that one.
  expect_identical(sframe_postgres_discard(tbl, survey)(key_a), 1)
  expect_null(sframe_postgres_resume(tbl, survey)(key_a))
  expect_equal(as.numeric(pg_query(s, paste0("SELECT count(*) AS n FROM ", tbl))$n), 1)
  # The researcher's login still reads the table.
  expect_identical(nrow(read_postgres_responses(ins, tbl, include_unfinished = TRUE, settings = s)), 1L)
})

test_that("a survey login not named in setup is refused in plain words", {
  s <- pg_settings(); tbl <- pg_table(s); ins <- pg_instrument()
  role <- paste0("sf_other_", tolower(paste(sample(letters, 8, TRUE), collapse = "")))
  pw <- paste(sample(c(letters, 0:9), 24, TRUE), collapse = "")
  made <- tryCatch({
    pg_query(s, paste0("CREATE ROLE ", role, " LOGIN PASSWORD '", pw, "'")); TRUE
  }, error = function(e) FALSE)
  if (!made) skip("The test login may not create a second login")
  pg_made$roles <- c(pg_made$roles, role)
  sframe_postgres_setup(ins, tbl, s)
  other <- s; other$user <- role; other$password <- pw
  e <- tryCatch(sframe_postgres_test(ins, tbl, other), error = function(e) e)
  expect_match(conditionMessage(e), "may not save answers", fixed = TRUE)
})

test_that("the test tables are dropped", {
  if (is.null(pg_made$settings)) skip("No tables were made")
  con <- surveyframe:::sframe_pg_connect(pg_made$settings)
  # The table's 4 functions go first, since a function body that names the
  # table does not hold it, and the table's own row type does.
  for (tbl in pg_made$tables) {
    for (f in surveyframe:::sframe_pg_function_signatures(con, tbl)) DBI::dbExecute(con, paste0("DROP FUNCTION IF EXISTS ", f))
    DBI::dbExecute(con, paste0("DROP TABLE IF EXISTS ", tbl))
  }
  for (role in pg_made$roles) DBI::dbExecute(con, paste0("DROP ROLE IF EXISTS ", role))
  DBI::dbDisconnect(con)
  left <- pg_query(pg_made$settings, "SELECT tablename FROM pg_tables WHERE tablename LIKE 'sf_test_%'")
  expect_false(any(left$tablename %in% pg_made$tables))
})
