# tests/testthat/test-postgres-separate-studies.R
#
# Each study keeps its own table, functions and rights in PostgreSQL. The
# database tests need the server that test-postgres-route.R describes and
# skip without one. Invented data only.

sep_settings <- function() {
  host <- Sys.getenv("SURVEYFRAME_TEST_DB_HOST", "")
  if (!nzchar(host)) testthat::skip("No PostgreSQL server for the tests")
  testthat::skip_if_not_installed("DBI")
  testthat::skip_if_not_installed("RPostgres")
  list(host = host, port = Sys.getenv("SURVEYFRAME_TEST_DB_PORT", "5432"),
       dbname = Sys.getenv("SURVEYFRAME_TEST_DB_NAME"), user = Sys.getenv("SURVEYFRAME_TEST_DB_USER"),
       password = Sys.getenv("SURVEYFRAME_TEST_DB_PASSWORD"),
       sslmode = Sys.getenv("SURVEYFRAME_TEST_DB_SSLMODE", "disable"))
}

sep_run <- function(s, sql, query = TRUE) {
  con <- sframe_pg_connect(s)
  on.exit(DBI::dbDisconnect(con))
  if (query) DBI::dbGetQuery(con, sql) else DBI::dbExecute(con, sql)
}

sep_name <- function(prefix = "sf_sep_", n = 10) {
  paste0(prefix, paste(sample(letters, n, TRUE), collapse = ""))
}

# Drops a table and the functions that belong to it.
sep_drop <- function(s, table) {
  con <- sframe_pg_connect(s)
  on.exit(DBI::dbDisconnect(con))
  for (f in sframe_pg_function_signatures(con, table)) {
    try(DBI::dbExecute(con, paste("DROP FUNCTION IF EXISTS", f)), silent = TRUE)
  }
  try(DBI::dbExecute(con, paste("DROP TABLE IF EXISTS", sframe_pg_q(con, table))), silent = TRUE)
}

sep_ids <- function(s, table) {
  sep_run(s, paste0('SELECT respondent_id FROM "', table, '" ORDER BY 1'))$respondent_id
}

sep_survey <- function(title, ids) {
  sframe_instrument(title, components = lapply(ids, function(i) sframe_item(i, i, "text")))
}

sep_row <- function(id, complete = "true", key = NA_character_) {
  data.frame(respondent_id = id, submitted_at = "2026-12-24T06:00:00Z", sframe_complete = complete,
             sframe_resume_key = key, stringsAsFactors = FALSE)
}

test_that("2 tables whose names share 50 characters keep their answers apart", {
  s <- sep_settings()
  base <- sep_name("", 50)
  a <- paste0(base, "_2026"); b <- paste0(base, "_2027")
  on.exit({ sep_drop(s, a); sep_drop(s, b) }, add = TRUE)
  sframe_postgres_setup(sep_survey("Study 2026", "q1"), a, s)
  sframe_postgres_setup(sep_survey("Study 2027", "q1"), b, s)
  key_a <- strrep("a", 32); key_b <- strrep("b", 32)
  sframe_postgres_store(a, s)(sep_row("A1"))
  sframe_postgres_store(b, s)(sep_row("B1"))
  sframe_postgres_store(a, s)(sep_row("A2", "false", key_a))
  sframe_postgres_store(b, s)(sep_row("B2", "false", key_b))
  expect_identical(sep_ids(s, a), c("A1", "A2"))
  expect_identical(sep_ids(s, b), c("B1", "B2"))
  expect_identical(sframe_postgres_resume(a, s)(key_a)$respondent_id, "A2")
  expect_null(sframe_postgres_resume(a, s)(key_b))
  expect_equal(sframe_postgres_discard(b, s)(key_a), 0)
  expect_equal(sframe_postgres_discard(b, s)(key_b), 1)
  expect_identical(sep_ids(s, a), c("A1", "A2"))
  expect_identical(sep_ids(s, b), "B1")
  keys <- sep_run(s, paste0("SELECT tablename FROM pg_indexes WHERE indexdef LIKE '%sframe_resume_key%' ",
                            "AND tablename IN ('", a, "', '", b, "')"))$tablename
  expect_setequal(keys, c(a, b))
})

test_that("function and index names stay within PostgreSQL's 63 bytes and differ by table", {
  skip_if_not_installed("DBI")
  long <- paste0(strrep("t", 62), c("a", "b"))
  names_for <- function(t) c(vapply(c("_save", "_resume", "_discard", "_columns", "_resume_key"),
                                    function(x) paste0(sframe_pg_stem(t), x), ""))
  expect_true(all(nchar(c(names_for(long[1]), names_for(long[2])), "bytes") <= 63))
  expect_length(intersect(names_for(long[1]), names_for(long[2])), 0)
  expect_identical(sframe_pg_stem("short_name"), "short_name")
})

test_that("setup refuses a table that belongs to another questionnaire and names it", {
  s <- sep_settings(); tbl <- sep_name()
  on.exit(sep_drop(s, tbl), add = TRUE)
  first <- sep_survey("Visitor \"study\" \\ \u0632\u0648\u0627\u0631", c("q1", "q2"))
  sframe_postgres_setup(first, tbl, s)
  sframe_postgres_store(tbl, s)(sep_row("A1"))
  before <- sep_run(s, paste0("SELECT count(*)::int AS n FROM information_schema.columns WHERE table_name = '", tbl, "'"))$n
  e <- tryCatch(sframe_postgres_setup(sep_survey("Staff study", c("q1", "z9")), tbl, s), error = identity)
  expect_s3_class(e, "sframe_error")
  expect_match(conditionMessage(e), "Visitor \"study\" \\ \u0632\u0648\u0627\u0631", fixed = TRUE)
  expect_match(conditionMessage(e), "another table name")
  # Same title, and no question in common: still another questionnaire.
  expect_error(sframe_postgres_setup(sep_survey("Visitor \"study\" \\ \u0632\u0648\u0627\u0631", c("x1", "x2")), tbl, s),
               "another table name")
  after <- sep_run(s, paste0("SELECT count(*)::int AS n FROM information_schema.columns WHERE table_name = '", tbl, "'"))$n
  expect_identical(after, before)
  # A changed version of the same questionnaire is accepted.
  changed <- sep_survey("Visitor \"study\" \\ \u0632\u0648\u0627\u0631", c("q1", "q3"))
  expect_true("q3" %in% sframe_postgres_setup(changed, tbl, s))
  expect_identical(sep_ids(s, tbl), "A1")
})

test_that("setup refuses a table it did not make and leaves it as it was", {
  s <- sep_settings(); tbl <- sep_name()
  on.exit(sep_drop(s, tbl), add = TRUE)
  sep_run(s, paste0("CREATE TABLE ", tbl, " (id int)"), FALSE)
  expect_error(sframe_postgres_setup(sep_survey("Mine", "q1"), tbl, s), "another table name")
  cols <- sep_run(s, paste0("SELECT column_name FROM information_schema.columns WHERE table_name = '", tbl, "'"))$column_name
  expect_identical(cols, "id")
})

test_that("a setup that fails partway leaves nothing behind", {
  s <- sep_settings(); tbl <- sep_name()
  on.exit(sep_drop(s, tbl), add = TRUE)
  local_mocked_bindings(sframe_pg_create_functions = function(...) stop("stopped partway"))
  expect_error(sframe_postgres_setup(sep_survey("Partway", "q1"), tbl, s))
  expect_equal(sep_run(s, paste0("SELECT count(*)::int AS n FROM pg_class WHERE relname = '", tbl, "'"))$n, 0L)
})

test_that("a login the host adds by default can neither run the functions nor use the table", {
  s <- sep_settings(); tbl <- sep_name()
  other <- sep_name("sf_other_"); app <- sep_name("sf_app_")
  pw <- paste(sample(c(letters, 0:9), 20, TRUE), collapse = "")
  for (r in c(other, app)) sep_run(s, paste0("CREATE ROLE ", r, " LOGIN PASSWORD '", pw, "'"), FALSE)
  for (what in c("TABLES", "FUNCTIONS")) {
    sep_run(s, paste0("ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON ", what, " TO ", other), FALSE)
  }
  on.exit({
    sep_drop(s, tbl)
    for (r in c(other, app)) {
      try(sep_run(s, paste0("DROP OWNED BY ", r), FALSE), silent = TRUE)
      for (what in c("TABLES", "FUNCTIONS")) {
        try(sep_run(s, paste0("ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON ", what, " FROM ", r), FALSE), silent = TRUE)
      }
      try(sep_run(s, paste0("DROP ROLE ", r), FALSE), silent = TRUE)
    }
  }, add = TRUE)
  ins <- sep_survey("Rights", "q1")
  sframe_postgres_setup(ins, tbl, s, survey_login = app)
  o <- utils::modifyList(s, list(user = other, password = pw))
  a <- utils::modifyList(s, list(user = app, password = pw))
  key <- strrep("k", 32)
  expect_error(sframe_postgres_store(tbl, o)(sep_row("FAKE")), "may not save")
  expect_error(sframe_postgres_resume(tbl, o)(key), class = "sframe_postgres_error")
  expect_error(sframe_postgres_discard(tbl, o)(key), class = "sframe_postgres_error")
  expect_error(sframe_postgres_test(ins, tbl, o), class = "sframe_postgres_error")
  can <- sep_run(s, paste0("SELECT has_table_privilege('", other, "', '", tbl, "', 'SELECT, TRUNCATE, INSERT') AS t"))$t
  expect_false(can)
  expect_true(sframe_postgres_test(ins, tbl, a))
  sframe_postgres_store(tbl, a)(sep_row("REAL"))
  expect_identical(sep_ids(s, tbl), "REAL")
  # A later setup that names no login keeps the one already in use.
  sframe_postgres_setup(ins, tbl, s)
  expect_true(sframe_postgres_test(ins, tbl, a))
  expect_error(sframe_postgres_store(tbl, o)(sep_row("FAKE")), "may not save")
})

test_that("the suggested table name comes from the title and is always valid", {
  ok <- "^[A-Za-z][A-Za-z0-9_]{0,62}$"
  titles <- c("In person or online?", "2026 visitors", "\u0631\u0636\u0627 \u0627\u0644\u0632\u0648\u0627\u0631",
              strrep("A very long title ", 20), "", "   ", "___", "Caf\u00e9 visits")
  got <- vapply(titles, sframe_pg_table_name, "", USE.NAMES = FALSE)
  expect_true(all(grepl(ok, got)))
  expect_identical(got[1], "in_person_or_online")
  expect_identical(got[5], "survey_responses")
  expect_false(identical(sframe_pg_table_name("\u0631\u0636\u0627"), sframe_pg_table_name("\u0633\u0641\u0631")))
  expect_false(identical(sframe_pg_table_name(paste0(strrep("same ", 30), "one")),
                         sframe_pg_table_name(paste0(strrep("same ", 30), "two"))))
  expect_identical(sframe_pg_table_name(NULL), "survey_responses")
})

test_that("resume keys do not follow R's random seed", {
  set.seed(1); a <- sframe_new_resume_key()
  set.seed(1); b <- sframe_new_resume_key()
  expect_false(identical(a, b))
  expect_true(sframe_pg_key_ok(a))
})
