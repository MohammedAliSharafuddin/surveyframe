# tests/testthat/test-place-markers.R
# A marker for each place the survey link is shared: the link, the page that
# reads it, the collector that stores it, the counts and the burst that names
# its place. A survey with no list of places works as before.

place_study <- function() {
  ins <- sframe_instrument("Place study", components = list(
    sframe_item("q1", "Question 1", type = "text"), sframe_item("q2", "Question 2", type = "numeric")),
    analysis_plan = list(list(id = "RQ1", research_question = "How large are the answers?", family = "descriptive",
                              method = "descriptives", roles = list(variables = "q2"))))
  ins$meta$created_at <- "2027-01-01T08:00:00Z"
  ins
}
# The row the page would send, opened from an address that ends in `search`.
place_row <- function(search, ...) {
  ctx <- static_survey_context(place_study(), ..., pre = sprintf(
    "window.location = { search: %s };", jsonlite::toJSON(search, auto_unbox = TRUE)))
  ctx$eval("doSubmit();")
  ctx$get("window._lastRow")
}

test_that("a marker follows its rules, and a link keeps the address it is added to", {
  expect_null(sframe_place_marker_problem("class-a"))
  for (bad in c("", "1a", "Class", "a b", "a_b", strrep("a", 21), "unknown")) expect_type(sframe_place_marker_problem(bad), "character")
  expect_match(sframe_place_marker_problem("class-a", "class-a"), "already used")
  expect_identical(sframe_place_link("https://example.org/s.html", "class-a"), "https://example.org/s.html?place=class-a")
  expect_identical(sframe_place_link("https://example.org/s?x=1&place=old#top", "b"), "https://example.org/s?x=1&place=b#top")
  expect_error(export_survey(place_study(), tempfile(), open = FALSE, places = "Not good"), class = "sframe_error")
})

test_that("the page sends its marker, and one that is not on the list as unknown", {
  skip_if_not_installed("V8")
  listed <- function(search) place_row(search, places = c("class-a", "newsletter"))$sframe_place
  expect_identical(listed("?place=class-a"), "class-a")
  expect_identical(listed("?x=1&place=NewsLetter"), "newsletter")
  expect_identical(listed("?place=class-b"), "unknown")
  expect_identical(listed("?place=%E0%A4%A"), "unknown")
  expect_identical(listed(""), "")
})

test_that("a survey with no places, and a preview, send no marker", {
  skip_if_not_installed("V8")
  expect_null(place_row("?place=class-a")$sframe_place)
  path <- suppressMessages(export_survey(place_study(), output_path = tempfile(fileext = ".html"), open = FALSE, preview = TRUE, places = "class-a"))
  expect_false(grepl("class-a", paste(readLines(path, warn = FALSE), collapse = "\n"), fixed = TRUE))
})

test_that("a Sheet gains the column at its end with the first answer that carries a marker", {
  ctx <- apps_script_context(c("respondent_id", "q1", "sframe_received_at"))
  apps_script_post(ctx, c(respondent_id = "r1", q1 = "before"))
  expect_identical(unlist(ctx$get("__ss.sheets['Responses'].rows[0]")), c("respondent_id", "q1", "sframe_received_at"))
  apps_script_post(ctx, c(respondent_id = "r2", q1 = "after", sframe_place = "class-a"))
  expect_identical(unlist(ctx$get("__ss.sheets['Responses'].rows[0]")), c("respondent_id", "q1", "sframe_received_at", "sframe_place"))
  expect_identical(apps_script_cell(ctx, 1, "q1"), "before")
  expect_identical(apps_script_cell(ctx, 2, "q1"), "after")
  expect_identical(apps_script_cell(ctx, 2, "sframe_place"), "class-a")
  # A Sheet with no header still refuses, and no header of 1 column appears.
  ctx <- apps_script_context(character())
  apps_script_post(ctx, c(respondent_id = "r1", sframe_place = "class-a"))
  expect_identical(apps_script_reply(ctx)$status, "error")
})

test_that("the Host test adds the column to a Sheet that holds responses", {
  ctx <- apps_script_context(c("respondent_id", "q1"))
  apps_script_post(ctx, c(respondent_id = "r1", q1 = "5"))
  body <- jsonlite::toJSON(list(`__surveyframe_action` = "test", columns = c("respondent_id", "q1", "q9", "sframe_place")), auto_unbox = TRUE)
  ctx$eval(sprintf("__lastReply = doPost({ postData: { contents: %s } });", jsonlite::toJSON(as.character(body), auto_unbox = TRUE)))
  expect_identical(as.character(apps_script_reply(ctx)$missing), "q9")
  expect_identical(unlist(ctx$get("__ss.sheets['Responses'].rows[0]")), c("respondent_id", "q1", "sframe_place"))
})

place_answers <- function() {
  t0 <- as.POSIXct("2027-03-03 10:00:00", tz = "UTC")
  n <- 34L
  data.frame(respondent_id = sprintf("r%02d", 1:n), q1 = letters[(1:n - 1) %% 26 + 1], q2 = as.character(1:n),
             sframe_received_at = format(c(t0 + (1:22) * 20, t0 + 86400 * (1:12)), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
             sframe_place = c(rep("class-a", 20), "newsletter", "", rep("newsletter", 8), "unknown", "", "class-a", "class-a"))
}

test_that("a strict read takes the column, and quality counts each place and names a burst's", {
  f <- tempfile(fileext = ".csv")
  utils::write.csv(place_answers(), f, row.names = FALSE, na = "")
  d <- read_responses(f, place_study(), strict = TRUE)
  qr <- sframe_quality_results(d, place_study())
  expect_identical(qr$places$place, c("class-a", "newsletter", "unknown", ""))
  expect_identical(qr$places$n, c(22L, 9L, 1L, 2L))
  expect_identical(sframe_burst_clauses(qr$bursts),
                   "22 responses arrived between 10:00 and 10:07 UTC on 3 March 2027, 20 from class-a, 1 from newsletter and 1 from a link with no marker")
  out <- paste(capture.output(print(qr)), collapse = "\n")
  expect_match(out, "class-a: 22 responses", fixed = TRUE)
  expect_match(out, "newsletter gave fewer than 10 responses", fixed = TRUE)
  expect_match(paste(sframe_place_lines(qr$places, c("class-a" = "Monday class")), collapse = "\n"), "Monday class (class-a): 22 responses", fixed = TRUE)
})

test_that("both report engines print the count for each place", {
  d <- read_responses(place_answers(), place_study())
  extras <- sframe_report_sample_extras(d, place_study())
  expect_identical(extras$place, paste("By the link each respondent opened, 22 responses came from class-a, 9 from newsletter,",
                                       "1 from a link with an unknown marker and 2 from a link with no marker. A forwarded link keeps its marker."))
  html <- tempfile(fileext = ".html")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  suppressWarnings(suppressMessages(render_report(place_study(), d, output_file = html)))
  expect_match(paste(readLines(html, warn = FALSE), collapse = " "), "22 responses came from class-a", fixed = TRUE)
})

test_that("answers with no marker give the results and sentences they gave before", {
  d <- place_answers()
  d$sframe_place <- NULL
  before <- sframe_quality_results(d, place_study())
  expect_false("places" %in% names(before))
  expect_false("places" %in% names(before$bursts))
  d$sframe_place <- ""
  expect_identical(sframe_quality_results(d, place_study())$bursts, before$bursts)
  expect_null(sframe_report_place_sentence(before))
})

test_that("Collect keeps the list outside the file, warns of a small place and embeds the markers", {
  skip_if_not_installed("shiny")
  old_store <- options(surveyframe.interp_store_dir = tempfile("places-"))
  on.exit(options(old_store), add = TRUE)
  app_url <- "https://script.google.com/macros/s/INVENTED/exec"
  pass <- function(session) {
    session$setInputs(host_test_btn = sample.int(1e6, 1))
    session$setInputs(host_test_result = list(url = app_url, ok = TRUE, reply = list(status = "ok", test = TRUE, literal = TRUE, missing = list())))
  }
  add <- function(session, name, marker, people) {
    session$setInputs(place_name = name, place_marker = marker, place_people = people)
    session$setInputs(place_add = sample.int(1e6, 1))
  }
  studio_save_server(instrument = place_study(), {
    session$setInputs(collect_endpoint = app_url, collect_sheet_url = "", collect_survey_link = "https://example.org/s.html")
    session$elapse(900)
    pass(session)
    expect_true(srv$host_passed_state())
    hash <- sframe_content_hash(srv$rv$instrument)
    add(session, "Monday class", "class-a", NA)
    expect_match(output$place_problem$html, "how many people", fixed = TRUE)
    add(session, "Monday class", "Class-A", 40)
    expect_null(output$place_problem)
    # The new column needs 1 more test, which names it.
    expect_false(srv$host_passed_state())
    expect_match(as.character(output$collect_test_why$html), "sframe_place", fixed = TRUE)
    pass(session)
    expect_true("sframe_place" %in% unlist(utils::tail(sent("sf_host_test"), 1)[[1]]$message$columns))
    html <- output$collect_places_list$html
    expect_match(html, "https://example.org/s.html?place=class-a", fixed = TRUE)
    expect_false(grepl("can identify them", html, fixed = TRUE))
    page <- paste(readLines(output$collect_survey_dl, warn = FALSE), collapse = "\n")
    expect_match(page, "data-places=\"class-a\"", fixed = TRUE)
    expect_false(grepl("Monday class", page, fixed = TRUE))
    add(session, "Staff room", "staff", 6)
    html <- output$collect_places_list$html
    expect_match(html, "Fewer than 10 people", fixed = TRUE)
    expect_match(html, "Download it again", fixed = TRUE)
    # Nothing of it is in the questionnaire, and the store holds it.
    expect_identical(sframe_content_hash(srv$rv$instrument), hash)
    expect_false(grepl("class-a", jsonlite::toJSON(unclass(srv$rv$instrument), force = TRUE), fixed = TRUE))
    kept <- sframe_collect_store_read(sframe_collect_key(srv$rv$instrument))
    expect_identical(vapply(kept$places, function(p) p$marker, ""), c("class-a", "staff"))
    session$setInputs(place_remove = "staff")
    expect_length(srv$collect_places(), 1)
  })
})
