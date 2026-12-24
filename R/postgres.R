# R/postgres.R
#
# PostgreSQL as a route for collecting responses. A survey app written by
# export_survey_app() runs sframe_survey_server() on a Shiny host and saves
# each response into 1 table of the researcher's own database: after every
# page, so a respondent can stop and come back, and again on Submit.
#
# The database settings come from environment variables only, so they are
# never written into the questionnaire, the app's code, a log or a message.
# Each save opens a connection, writes and closes it, because hosted
# databases drop idle connections. Every name and value is quoted through
# DBI, and no prepared statement is used, since some connection poolers
# refuse them.

.sframe_pg_vars <- c(host = "SURVEYFRAME_DB_HOST", port = "SURVEYFRAME_DB_PORT",
                     dbname = "SURVEYFRAME_DB_NAME", user = "SURVEYFRAME_DB_USER",
                     password = "SURVEYFRAME_DB_PASSWORD", sslmode = "SURVEYFRAME_DB_SSLMODE")

# Columns this route adds to a response, beside the questionnaire's own:
# whether the respondent pressed Submit, the last page they reached, when
# the row was last saved, the key in their resume link, and the answers as
# the survey holds them, which is what a resumed survey is drawn from.
.sframe_pg_internal <- c("sframe_complete", "sframe_page", "sframe_saved_at",
                         "sframe_resume_key", "sframe_answers")

#' Store survey responses in a PostgreSQL table
#'
#' These functions make PostgreSQL a route for collecting responses. A
#' survey app written by [export_survey_app()] runs on a Shiny host, such as
#' Posit Connect Cloud or a university's Shiny Server, and saves each
#' response into 1 table of your own database.
#'
#' - `sframe_postgres_setup()` creates the table, or adds the columns a
#'   changed questionnaire needs. Running it again changes nothing.
#' - `sframe_postgres_test()` writes a test response, reads it back and
#'   undoes the write, so it shows that the app can store answers.
#' - `sframe_postgres_store()` returns the function to give to
#'   `on_submit` and `on_page` of [sframe_survey_server()].
#' - `sframe_postgres_resume()` returns the function to give to `resume`,
#'   which opens a respondent's saved answers with their resume key.
#' - `sframe_postgres_discard()` returns the function to give to `discard`,
#'   which deletes a respondent's saved answers when they press Start again.
#' - `sframe_postgres_delete_unfinished()` deletes the responses that were
#'   started and never submitted. Nothing is deleted on its own.
#'
#' The answers are saved after every page and again on Submit. Each
#' respondent's row is keyed on `respondent_id`, so a save that reached the
#' database and then reported an error, and a second press of Submit, leave
#' 1 row. A submitted response is never overwritten.
#'
#' # 2 logins
#'
#' Use 2 database logins. Your own login creates the table and reads the
#' responses. The survey app's login, named in `survey_login`, may only run
#' 4 database functions that setup creates: save a response, open the 1
#' unfinished response whose resume key it is given, delete that response,
#' and list the table's columns. It cannot read the table, so a leaked survey
#' password opens 1 unfinished response at a time, and only with that
#' response's key. The table stores a hash of each key, so reading the table
#' gives no working link either. Create the survey login in your database's
#' dashboard first, then name it here. `sframe_postgres_test()` checks the
#' login it runs as, so run it in the app with the survey login: the app
#' does this each time it starts.
#'
#' # Settings
#'
#' The connection is read from environment variables, which you set on the
#' Shiny host or in a `.Renviron` file that is never shared:
#' `SURVEYFRAME_DB_HOST`, `SURVEYFRAME_DB_PORT` (5432 when unset),
#' `SURVEYFRAME_DB_NAME`, `SURVEYFRAME_DB_USER`, `SURVEYFRAME_DB_PASSWORD` and
#' `SURVEYFRAME_DB_SSLMODE` (`"require"` when unset). They are never written
#' to the questionnaire, the app or a message.
#'
#' # The table
#'
#' 1 column for each column of a response file (as [read_responses()] reads
#' it), all text, with `respondent_id` as the primary key, then
#' `sframe_complete`, `sframe_page`, `sframe_saved_at`, `sframe_resume_key`
#' and `sframe_answers`. Some services, such as Supabase, give their own
#' logins every right on each new table and function. Setup takes those
#' rights away and turns row level security on, so only your login and the
#' survey app's login can use the table's functions. A database
#' administrator can still reach everything in the database.
#'
#' Each questionnaire needs its own table. Setup records the questionnaire's
#' title in the table's comment, and refuses a table that belongs to another
#' questionnaire or that it did not make. A changed version with the same
#' title is accepted, and its new columns are added. PostgreSQL cuts names at 63 bytes, so a
#' questionnaire whose column names are longer is refused with the names to
#' shorten.
#'
#' @param instrument An `sframe` object.
#' @param table The table's name: letters, digits and underscores, starting
#'   with a letter, at most 63 characters.
#' @param settings A named list of connection settings (`host`, `port`,
#'   `dbname`, `user`, `password`, `sslmode`). `NULL` reads them from the
#'   environment variables above.
#' @param survey_login The database login the survey app connects as. Setup
#'   lets it run the 4 functions and takes away any right it had on the
#'   table. `NULL` keeps the login named at an earlier setup, or none, for a
#'   study where 1 login does both.
#' @return `sframe_postgres_setup()` returns the table's columns,
#'   invisibly. `sframe_postgres_test()` returns `TRUE`, or stops with a
#'   plain reason. `sframe_postgres_store()`, `sframe_postgres_resume()` and
#'   `sframe_postgres_discard()` return functions. `sframe_postgres_delete_unfinished()` returns the
#'   number of rows deleted.
#' @export
#' @family Collect functions
#' @seealso [export_survey_app()], [read_postgres_responses()]
#' @examples
#' if (interactive() && nzchar(Sys.getenv("SURVEYFRAME_DB_HOST"))) {
#' instr <- sframe_demo("two_group")$instrument
#' sframe_postgres_setup(instr, "two_group_responses", survey_login = "two_group_survey")
#' sframe_postgres_test(instr, "two_group_responses")
#' }
sframe_postgres_setup <- function(instrument, table, settings = NULL, survey_login = NULL) {
  sframe_check_instrument(instrument)
  sframe_pg_check_table(table)
  if (!is.null(survey_login)) sframe_pg_check_name(survey_login, "survey_login")
  cols <- sframe_pg_columns(instrument)
  con <- sframe_pg_connect(settings)
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  # All of setup or none of it: a failure partway leaves the database as it
  # was.
  sframe_pg_try(con, DBI::dbWithTransaction(con, {
    tbl <- sframe_pg_q(con, table)
    mark <- sframe_pg_check_owner(con, table, instrument)
    # A setup that names no survey login keeps the one named before, so
    # running it again never locks a running survey out.
    login <- survey_login %||% mark$survey_login
    DBI::dbExecute(con, paste0(
      "CREATE TABLE IF NOT EXISTS ", tbl, " (",
      paste0(sframe_pg_q(con, cols), " TEXT", ifelse(cols == "respondent_id", " PRIMARY KEY", ""),
             collapse = ", "), ")"))
    for (cc in cols) {
      DBI::dbExecute(con, paste0("ALTER TABLE ", tbl, " ADD COLUMN IF NOT EXISTS ",
                                 sframe_pg_q(con, cc), " TEXT"))
    }
    DBI::dbExecute(con, paste0("CREATE UNIQUE INDEX IF NOT EXISTS ",
                               sframe_pg_q(con, paste0(sframe_pg_stem(table), "_resume_key")),
                               " ON ", tbl, " (", sframe_pg_q(con, "sframe_resume_key"), ")"))
    DBI::dbExecute(con, paste0("ALTER TABLE ", tbl, " ENABLE ROW LEVEL SECURITY"))
    sframe_pg_create_functions(con, table, cols)
    fns <- sframe_pg_function_signatures(con, table)
    # Some hosts give their own logins every right on each new table and
    # function. Only the owner and the survey login may keep any. A right the
    # researcher gives on the table later, to a colleague who reads it, stays.
    if (is.null(mark)) sframe_pg_revoke_others(con, "TABLE", tbl)
    for (f in fns) sframe_pg_revoke_others(con, "FUNCTION", f)
    if (!is.null(login)) {
      who <- sframe_pg_q(con, login)
      DBI::dbExecute(con, paste0("REVOKE ALL ON TABLE ", tbl, " FROM ", who))
      for (f in fns) DBI::dbExecute(con, paste0("GRANT EXECUTE ON FUNCTION ", f, " TO ", who))
    }
    sframe_pg_write_mark(con, table, instrument, login)
  }))
  invisible(cols)
}

#' @rdname sframe_postgres_setup
#' @export
sframe_postgres_test <- function(instrument, table, settings = NULL) {
  sframe_check_instrument(instrument)
  sframe_pg_check_table(table)
  cols <- sframe_pg_columns(instrument)
  con <- sframe_pg_connect(settings)
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  f <- sframe_pg_function_names(con, table)
  sframe_pg_try(con, {
    have <- DBI::dbGetQuery(con, paste0("SELECT unnest(", f$columns, "()) AS name"))$name
    short <- setdiff(cols, have)
    if (length(short)) {
      stop("sframe_pg_plain: The table ", table, " has no column for ", paste(short, collapse = ", "),
           ". Create the table again to add them.")
    }
    id <- paste0("SF_TEST_", sframe_new_response_id())
    key <- sframe_new_resume_key()
    row <- stats::setNames(as.list(rep("test", length(cols))), cols)
    row$respondent_id <- id
    row$sframe_complete <- "false"
    row$sframe_resume_key <- key
    DBI::dbExecute(con, "BEGIN")
    done <- FALSE
    on.exit(if (!done) try(DBI::dbExecute(con, "ROLLBACK"), silent = TRUE), add = TRUE, after = FALSE)
    DBI::dbGetQuery(con, paste0("SELECT ", f$save, "(", sframe_pg_json(con, row), ")"))
    back <- DBI::dbGetQuery(con, paste0("SELECT ", sframe_pg_q(con, "respondent_id"), " FROM ", f$resume, "(",
                                        DBI::dbQuoteString(con, key), ")"))
    DBI::dbExecute(con, "ROLLBACK")
    done <- TRUE
    if (nrow(back) != 1L || !identical(back$respondent_id[1], id)) {
      stop("sframe_pg_plain: The test answer was written but could not be read back.")
    }
  })
  TRUE
}

#' @rdname sframe_postgres_setup
#' @export
sframe_postgres_store <- function(table, settings = NULL) {
  sframe_pg_check_table(table)
  force(settings)
  function(response) {
    row <- as.list(as.data.frame(response, stringsAsFactors = FALSE, check.names = FALSE)[1, , drop = FALSE])
    row$response_id <- NULL
    if (is.null(row$sframe_complete)) row$sframe_complete <- "true"
    row$sframe_saved_at <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
    con <- sframe_pg_connect(settings)
    on.exit(DBI::dbDisconnect(con), add = TRUE)
    f <- sframe_pg_function_names(con, table)
    sframe_pg_try(con, DBI::dbGetQuery(con, paste0("SELECT ", f$save, "(", sframe_pg_json(con, row), ")")))
    invisible(TRUE)
  }
}

#' @rdname sframe_postgres_setup
#' @export
sframe_postgres_resume <- function(table, settings = NULL) {
  sframe_pg_check_table(table)
  force(settings)
  function(key) {
    if (!sframe_pg_key_ok(key)) return(NULL)
    con <- sframe_pg_connect(settings)
    on.exit(DBI::dbDisconnect(con), add = TRUE)
    f <- sframe_pg_function_names(con, table)
    got <- sframe_pg_try(con, DBI::dbGetQuery(con, paste0("SELECT * FROM ", f$resume, "(",
                                                          DBI::dbQuoteString(con, key), ")")))
    if (!nrow(got) || identical(got$sframe_complete[1], "true")) return(NULL)
    got
  }
}

#' @rdname sframe_postgres_setup
#' @export
sframe_postgres_discard <- function(table, settings = NULL) {
  sframe_pg_check_table(table)
  force(settings)
  function(key) {
    if (!sframe_pg_key_ok(key)) return(invisible(0))
    con <- sframe_pg_connect(settings)
    on.exit(DBI::dbDisconnect(con), add = TRUE)
    f <- sframe_pg_function_names(con, table)
    n <- sframe_pg_try(con, DBI::dbGetQuery(con, paste0("SELECT ", f$discard, "(",
                                                        DBI::dbQuoteString(con, key), ") AS n"))$n)
    invisible(as.numeric(n))
  }
}

#' @rdname sframe_postgres_setup
#' @export
sframe_postgres_delete_unfinished <- function(table, settings = NULL) {
  sframe_pg_check_table(table)
  con <- sframe_pg_connect(settings)
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  sframe_pg_try(con, {
    DBI::dbExecute(con, paste0("DELETE FROM ", sframe_pg_q(con, table), " WHERE ",
                               sframe_pg_q(con, "sframe_complete"), " = 'false'"))
  })
}

#' Read survey responses from a PostgreSQL table
#'
#' Reads the responses a survey app saved with [sframe_postgres_store()] and
#' checks them against the questionnaire through [read_responses()], as
#' [read_sheet_responses()] does for a Google Sheet. Responses that were
#' started and never submitted are left out unless you ask for them. The
#' resume keys and the stored page state stay in the database.
#'
#' @inheritParams sframe_postgres_setup
#' @param include_unfinished `TRUE` to read the responses that were never
#'   submitted too. Their `sframe_complete` column reads `"false"`.
#' @return A data frame checked against the instrument.
#' @export
#' @family Collect functions
#' @seealso [sframe_postgres_setup()], [read_responses()]
#' @examples
#' if (interactive() && nzchar(Sys.getenv("SURVEYFRAME_DB_HOST"))) {
#' instr <- sframe_demo("two_group")$instrument
#' responses <- read_postgres_responses(instr, "two_group_responses")
#' }
read_postgres_responses <- function(instrument, table, include_unfinished = FALSE, settings = NULL) {
  sframe_check_instrument(instrument)
  sframe_pg_check_table(table)
  con <- sframe_pg_connect(settings)
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  raw <- sframe_pg_try(con, DBI::dbGetQuery(con, paste0("SELECT * FROM ", sframe_pg_q(con, table))))
  if (!isTRUE(include_unfinished) && "sframe_complete" %in% names(raw)) {
    raw <- raw[is.na(raw$sframe_complete) | raw$sframe_complete != "false", , drop = FALSE]
  }
  if ("sframe_saved_at" %in% names(raw) && "submitted_at" %in% names(raw)) {
    raw <- raw[order(raw$submitted_at, raw$sframe_saved_at, na.last = TRUE), , drop = FALSE]
  }
  raw <- raw[, setdiff(names(raw), c("sframe_page", "sframe_saved_at", "sframe_resume_key", "sframe_answers",
                                     if (!isTRUE(include_unfinished)) "sframe_complete")), drop = FALSE]
  rownames(raw) <- NULL
  read_responses(raw, instrument, respondent_id = "respondent_id", submitted_at = "submitted_at",
                 meta_cols = c("started_at", if (isTRUE(include_unfinished)) "sframe_complete"),
                 strict = FALSE)
}

# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------

sframe_pg_settings <- function(settings = NULL) {
  if (is.null(settings)) {
    settings <- lapply(.sframe_pg_vars, function(v) Sys.getenv(v, ""))
  }
  settings <- lapply(settings, function(x) if (is.null(x)) "" else as.character(x)[1])
  if (!nzchar(settings$port %||% "")) settings$port <- "5432"
  if (!nzchar(settings$sslmode %||% "")) settings$sslmode <- "require"
  settings
}

sframe_pg_connect <- function(settings = NULL) {
  rlang::check_installed(c("DBI", "RPostgres"), reason = "to store responses in PostgreSQL.")
  s <- sframe_pg_settings(settings)
  need <- c("host", "dbname", "user")
  missing <- need[!nzchar(unlist(s[need]))]
  if (length(missing)) {
    rlang::abort(paste0("The database settings are not complete. Set ",
                        paste(.sframe_pg_vars[missing], collapse = ", "), "."),
                 class = "sframe_error")
  }
  tryCatch({
    con <- DBI::dbConnect(RPostgres::Postgres(), host = s$host, port = as.integer(s$port), dbname = s$dbname,
                          user = s$user, password = s$password, sslmode = s$sslmode)
    # The server's notices, such as a column that already exists, are not
    # news to the researcher.
    DBI::dbExecute(con, "SET client_min_messages = warning")
    con
  },
    error = function(e) {
      rlang::abort(sframe_pg_plain(conditionMessage(e)), class = c("sframe_postgres_error", "sframe_error"),
                   database_message = conditionMessage(e))
    })
}

# A plain sentence for the usual failures. The database's own message names
# a host, a user or a table, so it is kept in the condition, for the R
# console, and left out of the sentence.
sframe_pg_plain <- function(msg) {
  if (startsWith(msg, "sframe_pg_plain: ")) return(sub("^sframe_pg_plain: ", "", msg))
  if (grepl("password authentication failed|no password supplied|role .* does not exist", msg)) {
    return("The database refused the login. Check the user name and password.")
  }
  if (grepl("could not connect|Connection refused|could not translate host|timeout expired|No route to host|Name or service not known", msg, ignore.case = TRUE)) {
    return("The database server could not be reached. Check the host and port, and that the server accepts connections from here.")
  }
  if (grepl("database .* does not exist", msg)) {
    return("The database named in the settings does not exist on that server.")
  }
  if (grepl("function .* does not exist", msg)) {
    return("The table has not been set up for this survey yet. Create the table first.")
  }
  if (grepl("permission denied for function", msg)) {
    return("This database login may not save answers to the table. Run the table's setup again and name this login as the survey login.")
  }
  if (grepl("permission denied|must be owner", msg)) {
    return("The database login has no right to do this. Use a login that can create and change the table.")
  }
  if (grepl("SSL|sslmode", msg)) {
    return("The secure connection to the database failed. Check SURVEYFRAME_DB_SSLMODE.")
  }
  "The database did not accept the request."
}

sframe_pg_try <- function(con, expr) {
  tryCatch(expr, error = function(e) {
    if (inherits(e, "sframe_error")) stop(e)
    rlang::abort(sframe_pg_plain(conditionMessage(e)), class = c("sframe_postgres_error", "sframe_error"),
                 database_message = conditionMessage(e))
  })
}

sframe_pg_check_table <- function(table) {
  if (!is.character(table) || length(table) != 1L || !grepl("^[A-Za-z][A-Za-z0-9_]{0,62}$", table)) {
    rlang::abort(paste0("`table` must be a name of letters, digits and underscores, starting with a letter, ",
                        "at most 63 characters."), class = "sframe_error")
  }
  invisible(table)
}

sframe_pg_columns <- function(instrument) {
  cols <- unique(c(sframe_response_template_columns(instrument), "sframe_plan_fingerprint",
                   "sframe_received_at", .sframe_pg_internal))
  long <- cols[nchar(cols, type = "bytes") > 63L]
  if (length(long)) {
    rlang::abort(paste0("PostgreSQL cuts column names at 63 bytes, so these would clash. Shorten the ids of ",
                        "these questions or their rows: ", paste(long, collapse = ", "), "."),
                 class = "sframe_error")
  }
  if (length(cols) > 1600L) {
    rlang::abort("A PostgreSQL table holds at most 1,600 columns, and this questionnaire needs more.",
                 class = "sframe_error")
  }
  cols
}

sframe_pg_q <- function(con, x) as.character(DBI::dbQuoteIdentifier(con, x))

sframe_pg_check_name <- function(x, what) {
  if (!is.character(x) || length(x) != 1L || !grepl("^[A-Za-z_][A-Za-z0-9_]{0,62}$", x)) {
    rlang::abort(paste0("`", what, "` must be a name of letters, digits and underscores, at most 63 characters."),
                 class = "sframe_error")
  }
  invisible(x)
}

sframe_pg_key_ok <- function(key) {
  is.character(key) && length(key) == 1L && !is.na(key) && grepl("^[A-Za-z0-9]{16,64}$", key)
}

sframe_pg_json <- function(con, row) {
  row <- lapply(row, function(v) if (length(v) == 0L || is.na(v[1])) NA_character_ else enc2utf8(as.character(v[1])))
  json <- as.character(jsonlite::toJSON(row, auto_unbox = TRUE, na = "null", null = "null", digits = NA))
  paste0(DBI::dbQuoteString(con, json), "::jsonb")
}

# The 4 database functions the survey app calls. The survey's own login
# needs only the right to run them, and none on the table, so a leaked survey
# password opens 1 unfinished response at a time, and only to someone who
# holds that response's resume key. The table stores a hash of each key, so
# reading the table gives no working link either.
# Names are cut at 63 bytes by PostgreSQL, so a long table name is shortened
# here with a hash of the whole name. 2 tables never share a function.
sframe_pg_stem <- function(table) {
  if (nchar(table) <= 50L) return(table)
  paste0(substr(table, 1, 37), "_", substr(sframe_sha256_text(table), 1, 12))
}

# The questionnaire a table belongs to, kept in the table's comment.
sframe_pg_read_mark <- function(con, table) {
  got <- DBI::dbGetQuery(con, paste0(
    "SELECT obj_description(c.oid, 'pg_class') AS mark FROM pg_class c WHERE c.relname = ",
    DBI::dbQuoteString(con, table), " AND c.relnamespace = (SELECT oid FROM pg_namespace WHERE nspname = current_schema())"))
  if (!nrow(got)) return(NULL)
  mark <- tryCatch(jsonlite::fromJSON(got$mark[1]), error = function(e) NULL)
  if (!is.list(mark) || !is.character(mark$surveyframe_title)) mark <- list()
  mark$exists <- TRUE
  mark
}

sframe_pg_write_mark <- function(con, table, instrument, login) {
  mark <- list(surveyframe_title = sframe_pg_title(instrument))
  if (!is.null(login)) mark$survey_login <- login
  DBI::dbExecute(con, paste0("COMMENT ON TABLE ", sframe_pg_q(con, table), " IS ",
                             DBI::dbQuoteString(con, as.character(jsonlite::toJSON(mark, auto_unbox = TRUE)))))
}

sframe_pg_title <- function(instrument) {
  enc2utf8(trimws(gsub("[[:space:]]+", " ", as.character(instrument$meta$title %||% "")[1])))
}

# Stops unless the table is new or belongs to this questionnaire: the same
# title, and at least 1 question in common. Returns the table's mark, or NULL
# for a new table.
sframe_pg_check_owner <- function(con, table, instrument) {
  mark <- sframe_pg_read_mark(con, table)
  if (is.null(mark)) return(NULL)
  if (is.null(mark$surveyframe_title)) {
    stop("sframe_pg_plain: The database already holds a table named ", table,
         " that surveyframe did not make. Choose another table name.")
  }
  base <- c("respondent_id", "started_at", "submitted_at", "sframe_plan_fingerprint", "sframe_received_at",
            .sframe_pg_internal)
  have <- setdiff(DBI::dbGetQuery(con, paste0(
    "SELECT column_name FROM information_schema.columns WHERE table_schema = current_schema() AND table_name = ",
    DBI::dbQuoteString(con, table)))$column_name, base)
  ours <- setdiff(sframe_pg_columns(instrument), base)
  same <- identical(tolower(mark$surveyframe_title), tolower(sframe_pg_title(instrument))) &&
    (!length(have) || length(intersect(have, ours)) > 0L)
  if (!same) {
    stop("sframe_pg_plain: The table ", table, " belongs to another questionnaire, \"", mark$surveyframe_title,
         "\". Choose another table name. If this is the same questionnaire under a new title, ",
         "give it the earlier title again to keep using this table.")
  }
  mark
}

# Takes every right on a table or function from everyone but its owner.
sframe_pg_revoke_others <- function(con, kind, what) {
  acl <- function() {
    cat <- if (identical(kind, "TABLE")) c("pg_class", "relacl", "relowner", "regclass")
           else c("pg_proc", "proacl", "proowner", "regprocedure")
    DBI::dbGetQuery(con, paste0(
      "SELECT DISTINCT CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(a.grantee)) END AS who ",
      "FROM ", cat[1], " o, aclexplode(o.", cat[2], ") a WHERE o.oid = ", DBI::dbQuoteString(con, what), "::", cat[4],
      " AND a.grantee <> o.", cat[3]))$who
  }
  # A function with no list of rights yet is open to PUBLIC.
  for (who in union("PUBLIC", acl())) {
    DBI::dbExecute(con, paste("REVOKE ALL ON", kind, what, "FROM", who, "CASCADE"))
  }
  left <- acl()
  if (length(left)) {
    stop("sframe_pg_plain: Another database login keeps a right on the survey's table or functions: ",
         paste(left, collapse = ", "), ". Ask the database's administrator to remove it, then create the table again.")
  }
  invisible(TRUE)
}

# A table name made from the questionnaire's title, for Studio to suggest. A
# title that is long, or that Latin letters cannot hold, adds a hash, so 2
# titles never suggest the same name.
sframe_pg_table_name <- function(title) {
  title <- enc2utf8(trimws(as.character(title %||% "")[1]))
  if (is.na(title) || !nzchar(title)) return("survey_responses")
  stem <- gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(title)))
  if (!grepl("^[a-z]", stem)) stem <- sub("_$", "", paste0("survey_", stem))
  if (nchar(stem) > 40L || grepl("[^\x01-\x7F]", title, perl = TRUE) || identical(stem, "survey")) {
    stem <- paste0(sub("_+$", "", substr(stem, 1, 31)), "_", substr(sframe_sha256_text(title), 1, 8))
  }
  stem
}

sframe_pg_function_names <- function(con, table) {
  stem <- sframe_pg_stem(table)
  lapply(c(save = "_save", resume = "_resume", discard = "_discard", columns = "_columns"),
         function(x) sframe_pg_q(con, paste0(stem, x)))
}

sframe_pg_function_signatures <- function(con, table) {
  f <- sframe_pg_function_names(con, table)
  c(paste0(f$save, "(jsonb)"), paste0(f$resume, "(text)"), paste0(f$discard, "(text)"),
    paste0(f$columns, "()"))
}

sframe_pg_create_functions <- function(con, table, cols) {
  f <- sframe_pg_function_names(con, table)
  tbl <- sframe_pg_q(con, table)
  schema <- DBI::dbGetQuery(con, "SELECT current_schema() AS s")$s
  qtbl <- paste0(sframe_pg_q(con, schema), ".", tbl)
  path <- paste0("SET search_path = pg_catalog, ", sframe_pg_q(con, schema), ", pg_temp")
  hash <- function(x) paste0("encode(sha256(convert_to(", x, ", 'UTF8')), 'hex')")
  key <- sframe_pg_q(con, "sframe_resume_key")
  done <- sframe_pg_q(con, "sframe_complete")
  set <- setdiff(cols, "respondent_id")
  DBI::dbExecute(con, paste0(
    "CREATE OR REPLACE FUNCTION ", f$save, "(response jsonb) RETURNS void LANGUAGE plpgsql ",
    "SECURITY DEFINER ", path, " AS $sframe$\nDECLARE r ", qtbl, ";\nBEGIN\n",
    "  r := jsonb_populate_record(NULL::", qtbl, ", response);\n",
    "  IF r.", key, " IS NOT NULL THEN r.", key, " := ", hash(paste0("r.", key)), "; END IF;\n",
    "  INSERT INTO ", qtbl, " SELECT (r).* ON CONFLICT (", sframe_pg_q(con, "respondent_id"), ") DO UPDATE SET ",
    paste0(sframe_pg_q(con, set), " = EXCLUDED.", sframe_pg_q(con, set), collapse = ", "),
    " WHERE ", qtbl, ".", done, " IS DISTINCT FROM 'true';\nEND\n$sframe$"))
  DBI::dbExecute(con, paste0(
    "CREATE OR REPLACE FUNCTION ", f$resume, "(resume_key text) RETURNS SETOF ", qtbl,
    " LANGUAGE sql STABLE SECURITY DEFINER ", path, " AS $sframe$ SELECT * FROM ", qtbl,
    " WHERE ", key, " = ", hash("resume_key"), " AND ", done, " = 'false' LIMIT 1 $sframe$"))
  DBI::dbExecute(con, paste0(
    "CREATE OR REPLACE FUNCTION ", f$discard, "(resume_key text) RETURNS integer",
    " LANGUAGE sql VOLATILE SECURITY DEFINER ", path, " AS $sframe$ WITH d AS (DELETE FROM ", qtbl,
    " WHERE ", key, " = ", hash("resume_key"), " AND ", done, " = 'false' RETURNING 1)",
    " SELECT count(*)::integer FROM d $sframe$"))
  DBI::dbExecute(con, paste0(
    "CREATE OR REPLACE FUNCTION ", f$columns, "() RETURNS text[]",
    " LANGUAGE sql STABLE SECURITY DEFINER ", path, " AS $sframe$ SELECT array_agg(column_name::text)",
    " FROM information_schema.columns WHERE table_schema = ", DBI::dbQuoteString(con, schema),
    " AND table_name = ", DBI::dbQuoteString(con, table), " $sframe$"))
  invisible(TRUE)
}

#' Write a survey app that saves to PostgreSQL
#'
#' Writes a folder you can deploy to a Shiny host, such as Posit Connect
#' Cloud, shinyapps.io or a university's Shiny Server. The app shows the
#' survey with [sframe_survey_server()] and saves each response into a
#' table of your PostgreSQL database with [sframe_postgres_store()]. It saves
#' after every page, so a respondent can stop and come back in the same
#' browser, or on another device through a private link they copy, unless
#' `save_pages = FALSE`.
#'
#' The folder holds `app.R`, `survey.sframe`, `.Renviron.example`,
#' `.gitignore` and `README.md`. The database settings are not written
#' anywhere in it: you enter the 6 settings named in
#' [sframe_postgres_setup()] on the host. When the app starts it writes a
#' test response and undoes it. If that fails, respondents read that the
#' survey is not open yet, and the reason goes to the host's log, so nobody
#' answers a survey that stores nothing.
#'
#' Nothing is written into the questionnaire for this route, so choosing it
#' leaves the questionnaire's hash, and any dated plan, as they were.
#'
#' @inheritParams sframe_postgres_setup
#' @param output_dir The folder to write. It is created if it does not
#'   exist, and the 5 files in it are replaced.
#' @param save_pages `TRUE` to save after every page and let respondents
#'   resume, `FALSE` to save on Submit only.
#' @return The folder's path, invisibly.
#' @export
#' @family Collect functions
#' @seealso [sframe_postgres_setup()], [read_postgres_responses()]
#' @examples
#' instr <- sframe_demo("two_group")$instrument
#' dir <- export_survey_app(instr, file.path(tempdir(), "two_group_app"), "two_group_responses")
#' list.files(dir, all.files = TRUE, no.. = TRUE)
export_survey_app <- function(instrument, output_dir, table, save_pages = TRUE) {
  sframe_check_instrument(instrument)
  sframe_pg_check_table(table)
  sframe_pg_columns(instrument)
  if (missing(output_dir) || !is.character(output_dir) || length(output_dir) != 1L || !nzchar(output_dir)) {
    rlang::abort("`output_dir` must name the folder to write.", class = "sframe_error")
  }
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  write_sframe(instrument, file.path(output_dir, "survey.sframe"))
  title <- gsub("[\r\n]+", " ", instrument$meta$title %||% "survey")
  pages <- isTRUE(save_pages)
  app <- c(
    "# app.R",
    paste0("# The survey app surveyframe ", utils::packageVersion("surveyframe"),
           " wrote for \"", title, "\"."),
    "# It saves each response into the PostgreSQL table named below. The",
    "# database settings are read from the host's environment variables,",
    "# listed in .Renviron.example, and are never written in this folder.",
    "library(shiny)",
    "library(surveyframe)",
    "# Named here so the host installs the database driver with the app.",
    "requireNamespace(\"DBI\")",
    "requireNamespace(\"RPostgres\")",
    "",
    "instrument <- read_sframe(\"survey.sframe\")",
    paste0("table <- \"", table, "\""),
    "",
    "# A test response, written and undone with the survey's own login, before",
    "# anyone answers.",
    "ready <- tryCatch(sframe_postgres_test(instrument, table), error = function(e) {",
    "  message(\"The survey is closed because its database check failed: \", conditionMessage(e),",
    "          \" \", if (is.null(e$database_message)) \"\" else e$database_message)",
    "  FALSE",
    "})",
    "store <- sframe_postgres_store(table)",
    "",
    "ui <- fluidPage(",
    "  if (isTRUE(ready)) sframe_survey_ui(\"survey\") else",
    "    tags$p(style = \"max-width:40em;margin:3em auto;font-size:1.1em\",",
    "           \"This survey is not open yet. Please try again later.\")",
    ")",
    "",
    "server <- function(input, output, session) {",
    "  if (!isTRUE(ready)) return(invisible(NULL))",
    if (pages) "  sframe_survey_server(\"survey\", instrument, on_submit = store, on_page = store," else
      "  sframe_survey_server(\"survey\", instrument, on_submit = store)",
    if (pages) "                       resume = sframe_postgres_resume(table), discard = sframe_postgres_discard(table))",
    "}",
    "",
    "shinyApp(ui, server)")
  writeLines(app, file.path(output_dir, "app.R"), useBytes = TRUE)
  writeLines(c("# .Renviron.example",
               "# Copy to .Renviron for a run on your own computer, or enter each line",
               "# as an environment variable on the Shiny host. Never share the real file.",
               "SURVEYFRAME_DB_HOST=",
               "SURVEYFRAME_DB_PORT=5432",
               "SURVEYFRAME_DB_NAME=",
               "SURVEYFRAME_DB_USER=",
               "SURVEYFRAME_DB_PASSWORD=",
               "SURVEYFRAME_DB_SSLMODE=require"), file.path(output_dir, ".Renviron.example"))
  writeLines(c(".Renviron", ".Rhistory", "rsconnect/"), file.path(output_dir, ".gitignore"))
  writeLines(c(
    paste0("# ", title, ": survey app"),
    "",
    paste0("This folder was written by surveyframe's `export_survey_app()`. It shows the survey and saves each response into the PostgreSQL table `", table, "`."),
    "",
    "## Before you deploy",
    "",
    "1. In your database's dashboard, create a second login for the survey app.",
    paste0("2. In R, connected with your own login, run `sframe_postgres_setup(read_sframe(\"survey.sframe\"), \"", table, "\", survey_login = \"NAME\")` once, with the survey login's name. It creates the table and lets the survey login save answers, with no right to read the table."),
    "3. Deploy this folder to your Shiny host, and enter the 6 settings there as environment variables, with the survey login and its password.",
    "4. Open the app. It writes a test answer with the survey login and undoes it, and stays closed if that fails, with the reason in the host's log. A test from your own login does not show that the survey login can save.",
    "5. Answer the survey once yourself, and read the answer back with `read_postgres_responses()`, or with Check that it arrived on SurveyStudio's Collect screen.",
    "",
    if (pages) "The survey saves after every page. A respondent who stops can open it again in the same browser and carry on, copy a private link to change device, or press Start again, which deletes what they saved. Responses that were started and never submitted stay in the table until you delete them with `sframe_postgres_delete_unfinished()`, and `read_postgres_responses()` leaves them out." else
      "The survey saves on Submit only.",
    "",
    "Keep `.Renviron` out of any repository. This folder's `.gitignore` already does."),
    file.path(output_dir, "README.md"))
  invisible(output_dir)
}
