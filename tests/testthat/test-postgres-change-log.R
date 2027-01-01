# tests/testthat/test-postgres-change-log.R
#
# The log of changed answers on the PostgreSQL route: each update and delete
# of a submitted response is recorded with the login that made it, a page save
# is not, and only the table's owner reads or changes the log. These tests
# need the server that test-postgres-route.R describes and skip without one.
# Invented data and throwaway logins only.

log_settings <- function() {
  host <- Sys.getenv("SURVEYFRAME_TEST_DB_HOST", "")
  if (!nzchar(host)) testthat::skip("No PostgreSQL server for the tests")
  testthat::skip_if_not_installed("DBI")
  testthat::skip_if_not_installed("RPostgres")
  list(host = host, port = Sys.getenv("SURVEYFRAME_TEST_DB_PORT", "5432"),
       dbname = Sys.getenv("SURVEYFRAME_TEST_DB_NAME"), user = Sys.getenv("SURVEYFRAME_TEST_DB_USER"),
       password = Sys.getenv("SURVEYFRAME_TEST_DB_PASSWORD"),
       sslmode = Sys.getenv("SURVEYFRAME_TEST_DB_SSLMODE", "disable"))
}
log_sql <- function(s, sql, get = TRUE) {
  con <- sframe_pg_connect(s)
  on.exit(DBI::dbDisconnect(con))
  if (get) DBI::dbGetQuery(con, sql) else DBI::dbExecute(con, sql)
}
log_refused <- function(s, sql) {
  e <- tryCatch(log_sql(s, sql, get = FALSE), error = function(e) e)
  expect_true(inherits(e, "error"), info = sql)
  if (inherits(e, "error")) expect_match(conditionMessage(e), "permission denied|must be owner", info = sql)
}
random_name <- function(prefix, n = 8) paste0(prefix, paste(sample(letters, n, TRUE), collapse = ""))

# A study with 3 logins that are not administrators: the table's owner, such
# as a supervisor, the researcher and the survey app. Each study has a schema
# of its own, dropped with its logins when the test ends.
log_study <- function() {
  s <- log_settings()
  who <- c(owner = random_name("sf_owner_"), researcher = random_name("sf_res_"), survey = random_name("sf_app_"))
  schema <- random_name("sf_log_")
  pw <- paste(sample(c(letters, 0:9), 24, TRUE), collapse = "")
  made <- tryCatch({
    for (w in who) log_sql(s, sprintf("CREATE ROLE %s LOGIN PASSWORD '%s'", w, pw), FALSE)
    log_sql(s, sprintf("CREATE SCHEMA %s AUTHORIZATION %s", schema, who[["owner"]]), FALSE)
    for (w in who) {
      log_sql(s, sprintf("GRANT USAGE ON SCHEMA %s TO %s", schema, w), FALSE)
      log_sql(s, sprintf("ALTER ROLE %s SET search_path = %s", w, schema), FALSE)
    }
    TRUE
  }, error = function(e) FALSE)
  if (!made) testthat::skip("The test login may not create other logins")
  drop <- function() {
    log_sql(s, sprintf("DROP SCHEMA %s CASCADE", schema), FALSE)
    for (w in who) log_sql(s, sprintf("DROP ROLE %s", w), FALSE)
  }
  login <- function(w) { x <- s; x$user <- who[[w]]; x$password <- pw; x }
  ins <- sframe_instrument("Logged study", components = list(
    sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA")),
    sframe_item("q1", "One", "likert", choice_set = "ag5"), sframe_item("q2", "Two", "text")),
    analysis_plan = list(list(id = "RQ1", research_question = "How do answers spread?", family = "descriptive",
                              method = "frequency", roles = list(variables = "q1"))))
  sframe_postgres_setup(ins, "answers", login("owner"), survey_login = who[["survey"]], researcher_login = who[["researcher"]])
  save <- function(id, q1, q2 = "text", complete = "true") {
    row <- sframe_response_row(ins, list(q1 = q1, q2 = q2), list(), Sys.time(), response_id = id)
    row$sframe_complete <- complete
    sframe_postgres_store("answers", login("survey"))(row)
  }
  list(ins = ins, who = who, owner = login("owner"), researcher = login("researcher"), survey = login("survey"),
       save = save, drop = drop)
}

test_that("an update and a delete are logged with the login, the row and the values", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2"); st$save("R2", "4", "remove me")
  expect_identical(sframe_postgres_changes("answers", st$researcher)[c("changed", "deleted")], list(changed = 0L, deleted = 0L))
  log_sql(st$researcher, "UPDATE answers SET q1 = '5' WHERE respondent_id = 'R1'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET q1 = '5' WHERE respondent_id = 'R1'", FALSE)
  log_sql(st$researcher, "DELETE FROM answers WHERE respondent_id = 'R2'", FALSE)
  log <- sframe_postgres_change_log("answers", st$owner)
  expect_identical(log$action, c("update", "delete"))
  expect_identical(log$respondent_id, c("R1", "R2"))
  expect_identical(unique(log$login), st$who[["researcher"]])
  expect_s3_class(log$changed_at, "POSIXct")
  expect_identical(jsonlite::fromJSON(log$old_values[1]), list(q1 = "2"))
  expect_identical(jsonlite::fromJSON(log$new_values[1]), list(q1 = "5"))
  expect_identical(jsonlite::fromJSON(log$old_values[2])[c("q1", "q2")], list(q1 = "4", q2 = "remove me"))
  expect_identical(sframe_postgres_changes("answers", st$researcher)[c("changed", "deleted")], list(changed = 1L, deleted = 1L))
})

test_that("page saves, Submit and unfinished responses are not logged", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "1", complete = "false"); st$save("R1", "3", complete = "false"); st$save("R1", "4")
  st$save("R2", "1", complete = "false")
  sframe_postgres_delete_unfinished("answers", st$researcher)
  expect_identical(nrow(sframe_postgres_change_log("answers", st$owner)), 0L)
  # A second Submit changes nothing, as before, so there is nothing to log.
  st$save("R1", "5")
  expect_identical(nrow(sframe_postgres_change_log("answers", st$owner)), 0L)
  expect_identical(log_sql(st$owner, "SELECT q1 FROM answers")$q1, "4")
})

test_that("marking a response unfinished does not hide the next change", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2")
  log_sql(st$researcher, "UPDATE answers SET sframe_complete = 'false'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET q1 = '5'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET sframe_complete = 'true'", FALSE)
  log <- sframe_postgres_change_log("answers", st$owner)
  expect_identical(nrow(log), 3L)
  expect_identical(jsonlite::fromJSON(log$old_values[2]), list(q1 = "2"))
})

test_that("a new ID given in the same step does not hide the next change either", {
  # The check for earlier log rows looked for the new ID alone, so an answer
  # changed between these 2 steps went unlogged.
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2")
  log_sql(st$researcher, "UPDATE answers SET sframe_complete = 'false', respondent_id = 'X1' WHERE respondent_id = 'R1'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET respondent_id = 'X2' WHERE respondent_id = 'X1'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET q1 = '5' WHERE respondent_id = 'X2'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET sframe_complete = 'true', respondent_id = 'R1' WHERE respondent_id = 'X2'", FALSE)
  log <- sframe_postgres_change_log("answers", st$owner)
  expect_identical(nrow(log), 4L)
  expect_identical(log$respondent_id, c("R1", "X1", "X2", "X2"))
  expect_identical(jsonlite::fromJSON(log$old_values[3]), list(q1 = "2"))
  # Deleting the response on request still clears every row about it.
  sframe_postgres_delete_response("answers", "R1", st$owner)
  log <- sframe_postgres_change_log("answers", st$owner)
  expect_true(all(is.na(log$old_values)) && all(is.na(log$new_values)))
})

test_that("the researcher and the survey login can neither read nor change the log", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2")
  log_sql(st$researcher, "UPDATE answers SET q1 = '5'", FALSE)
  for (who in list(st$researcher, st$survey)) {
    log_refused(who, "SELECT * FROM answers_changes")
    log_refused(who, "INSERT INTO answers_changes (action) VALUES ('update')")
    log_refused(who, "UPDATE answers_changes SET login = 'someone else'")
    log_refused(who, "DELETE FROM answers_changes")
    log_refused(who, "TRUNCATE answers_changes")
    log_refused(who, "DROP TABLE answers_changes CASCADE")
    log_refused(who, "ALTER TABLE answers DISABLE TRIGGER ALL")
    log_refused(who, "DROP TRIGGER sframe_log_row ON answers")
    log_refused(who, "TRUNCATE answers")
  }
  # The survey's login cannot count the changes either.
  expect_error(sframe_postgres_changes("answers", st$survey), class = "sframe_error")
  expect_error(sframe_postgres_change_log("answers", st$researcher), "no right to do this")
  expect_error(sframe_postgres_delete_response("answers", "R1", st$researcher), "no right to do this")
  expect_identical(nrow(log_sql(st$owner, "SELECT 1 FROM answers")), 1L)
  expect_identical(nrow(sframe_postgres_change_log("answers", st$owner)), 1L)
})

test_that("setup run twice keeps the log, its start and the logins", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2")
  log_sql(st$researcher, "UPDATE answers SET q1 = '5'", FALSE)
  before <- sframe_postgres_changes("answers", st$researcher)
  expect_silent(sframe_postgres_setup(st$ins, "answers", st$owner))
  expect_identical(sframe_postgres_changes("answers", st$researcher), before)
  log_sql(st$researcher, "UPDATE answers SET q1 = '1'", FALSE)
  expect_identical(nrow(sframe_postgres_change_log("answers", st$owner)), 2L)
  log_refused(st$researcher, "SELECT * FROM answers_changes")
  expect_error(sframe_postgres_setup(st$ins, "answers", st$owner, researcher_login = st$who[["owner"]]), "cannot be the researcher's login")
  expect_error(sframe_postgres_setup(st$ins, "answers", st$owner, researcher_login = st$who[["survey"]]), "2 different logins")
})

test_that("a deletion on request clears the values and keeps the time, the login and the fact", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2", "my private words"); st$save("R2", "3")
  log_sql(st$researcher, "UPDATE answers SET q2 = 'my private words, corrected' WHERE respondent_id = 'R1'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET respondent_id = 'R1b' WHERE respondent_id = 'R1'", FALSE)
  log_sql(st$researcher, "UPDATE answers SET q1 = '4' WHERE respondent_id = 'R2'", FALSE)
  expect_identical(sframe_postgres_delete_response("answers", "R1b", st$owner), 1)
  log <- sframe_postgres_change_log("answers", st$owner)
  mine <- log$respondent_id %in% c("R1", "R1b")
  expect_identical(log$action[mine], c("update", "update", "delete"))
  expect_true(all(is.na(log$old_values[mine]) & is.na(log$new_values[mine]) & !is.na(log$cleared_at[mine])))
  expect_identical(log$login[mine], unname(st$who[c("researcher", "researcher", "owner")]))
  expect_false(anyNA(log$changed_at))
  # Another response's entries keep their values.
  expect_identical(jsonlite::fromJSON(log$old_values[!mine]), list(q1 = "3"))
  expect_false(grepl("private", paste(unlist(log_sql(st$owner, "SELECT l::text FROM answers_changes l")), collapse = " "), fixed = TRUE))
})

test_that("the owner emptying the table is logged, row by row", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2"); st$save("R2", "3", complete = "false")
  log_sql(st$owner, "TRUNCATE answers", FALSE)
  log <- sframe_postgres_change_log("answers", st$owner)
  expect_identical(log$respondent_id, "R1")
  expect_identical(jsonlite::fromJSON(log$old_values)$q1, "2")
})

test_that("the count comes with the responses, and the report says it", {
  st <- log_study()
  on.exit(st$drop(), add = TRUE)
  st$save("R1", "2"); st$save("R2", "3"); st$save("R3", "3")
  log_sql(st$researcher, "UPDATE answers SET q1 = '5' WHERE respondent_id = 'R1'", FALSE)
  log_sql(st$researcher, "DELETE FROM answers WHERE respondent_id = 'R2'", FALSE)
  d <- read_postgres_responses(st$ins, "answers", settings = st$researcher)
  expect_identical(nrow(d), 2L)
  says <- "1 submitted response was changed and 1 was deleted in the database since"
  expect_match(sframe_changes_sentence(attr(d, "sframe_changes")), says, fixed = TRUE)
  out <- tempfile(fileext = ".html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressWarnings(suppressMessages(render_report(st$ins, d, output_file = out)))
  expect_match(paste(readLines(out, warn = FALSE), collapse = " "), says, fixed = TRUE)
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(host_route = "postgres", pg_host = st$owner$host, pg_port = st$owner$port, pg_dbname = st$owner$dbname,
                      pg_user = st$researcher$user, pg_sslmode = st$owner$sslmode, pg_table = "answers", pg_password = st$researcher$password)
    session$setInputs(load_pg_btn = 1)
    expect_match(output$pg_counts$html, says, fixed = TRUE)
    expect_match(output$quality_output$html, says, fixed = TRUE)
  }, instrument = st$ins, screen = "responses")
})

test_that("the sentence reads for no change, and responses from elsewhere have none", {
  since <- as.POSIXct("2027-03-03 08:00:00", tz = "UTC")
  say <- function(changed, deleted) sframe_changes_sentence(list(changed = changed, deleted = deleted, since = since))
  end <- " in the database since 3 March 2027, when its log of changes began."
  expect_identical(say(0L, 0L), paste0("No submitted response was changed or deleted", end))
  expect_identical(say(2L, 0L), paste0("2 submitted responses were changed", end))
  expect_identical(say(0L, 1L), paste0("1 submitted response was deleted", end))
  expect_null(sframe_changes_sentence(NULL))
})
