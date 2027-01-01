# tests/testthat/test-access-code.R
# An access code for respondents on the Google Sheet route. The real survey
# page and the real collector run together under V8: the page's fetch() calls
# the collector's doPost() against the stand-in in helper-apps-script.R. The
# check on real Google is done by hand.

the_code <- "TIDE-4821-REEF"

access_study <- function() {
  ins <- sframe_instrument("Tide study", components = list(sframe_item("q1", "Question 1", type = "text")))
  ins$meta$created_at <- "2027-01-01T08:00:00Z"
  ins
}

# The page and the collector in 1 context. `code` is what the researcher put
# in Script Properties. Every fetch() goes to doPost() and its reply is kept
# in __replies. __offline makes the next replies unreadable after they ran.
access_context <- function(code = the_code, access = TRUE, pre = "") {
  gs <- paste(readLines(system.file("static_survey", "collector_template.gs", package = "surveyframe"), warn = FALSE), collapse = "\n")
  gs <- sub("{{EXPECTED_COLUMNS}}", '["respondent_id","started_at","submitted_at","q1","sframe_received_at"]', gs, fixed = TRUE)
  gs <- sub("{{TARGET_SHEET_URL}}", '""', gs, fixed = TRUE)
  bridge <- paste0(apps_script_mock, "\nglobalThis.doPost = (function(){\n", gs, "\nreturn doPost;\n})();\n",
    "var __replies = [], __offline = false;\n",
    "fetch = function(url, o){ __posts.push({ url: url, body: o.body, mode: o.mode || 'cors' });",
    " var r = doPost({ postData: { contents: o.body } }); __replies.push(JSON.parse(r));",
    " if (__offline) return Promise.reject(new Error('network'));",
    " return Promise.resolve({ text: function(){ return Promise.resolve(r); } }); };\n",
    if (nzchar(code)) sprintf("__props.ACCESS_CODE = %s;\n", jsonlite::toJSON(code, auto_unbox = TRUE)), pre)
  ctx <- static_survey_context(access_study(), endpoint_url = "https://script.google.com/macros/s/INVENTED/exec",
                               ask_access_code = access, pre = bridge)
  ctx$eval("renderScreen();")
  ctx
}
type_code <- function(ctx, code) {
  ctx$eval(sprintf("document.getElementById('access-code').value = %s; startSurvey();", jsonlite::toJSON(code, auto_unbox = TRUE)))
  ctx$eval("1")
  invisible(ctx)
}
note_of <- function(ctx) ctx$get("document.getElementById('access-err').textContent")
submit <- function(ctx, answer = "fine") {
  ctx$eval(sprintf("responses.q1 = %s; doSubmit();", jsonlite::toJSON(answer, auto_unbox = TRUE)))
  ctx$eval("1")
  invisible(ctx)
}
stored <- function(ctx) max(0L, ctx$get("(__ss.sheets.Responses || { rows: [] }).rows.length") - 1L)

test_that("a right code opens the survey, and the answer is stored without the code or the pass", {
  skip_if_not_installed("V8")
  ctx <- access_context()
  expect_identical(ctx$get("screen"), "welcome")
  expect_match(ctx$get("document.getElementById('app').innerHTML"), "Access code", fixed = TRUE)
  type_code(ctx, "tide 4821 reef")
  expect_identical(ctx$get("screen"), "survey")
  submit(ctx)
  expect_identical(ctx$get("deliveryState"), "confirmed")
  expect_identical(stored(ctx), 1L)
  sheets <- ctx$get("JSON.stringify(__ss.sheets)")
  pass <- ctx$get("accessPass")
  expect_false(grepl("4821", sheets, fixed = TRUE))
  expect_false(grepl(pass, sheets, fixed = TRUE))
  # The answers go with the pass, never the code, and the copy to download
  # holds neither.
  expect_false(grepl("4821", ctx$get("__posts[1].body"), fixed = TRUE))
  expect_match(ctx$get("__posts[1].body"), pass, fixed = TRUE)
  expect_false(grepl(pass, ctx$get("window._lastCsv.csv"), fixed = TRUE))
})

test_that("a wrong code and no code are refused on the welcome page, before any question", {
  skip_if_not_installed("V8")
  ctx <- access_context()
  type_code(ctx, "")
  expect_match(note_of(ctx), "type the access code", fixed = TRUE)
  type_code(ctx, "REEF-0000-TIDE")
  expect_match(note_of(ctx), "Tries left: 4", fixed = TRUE)
  expect_identical(ctx$get("screen"), "welcome")
  expect_identical(stored(ctx), 0L)
  type_code(ctx, the_code)
  expect_identical(ctx$get("screen"), "survey")
})

test_that("5 wrong tries stop 1 visit for 10 minutes and leave the rest of the class alone", {
  skip_if_not_installed("V8")
  ctx <- access_context()
  for (k in 1:5) type_code(ctx, paste0("WRONG-", k))
  expect_match(note_of(ctx), "wait 10 minutes", fixed = TRUE)
  type_code(ctx, the_code)
  expect_identical(ctx$get("screen"), "welcome")
  expect_identical(ctx$get("__cache['tries_' + respId].seconds"), 600L)
  ctx$eval("__other = JSON.parse(doPost({ postData: { contents: JSON.stringify({ __surveyframe_action: 'access', respondent_id: 'ROTHER', code: 'tide-4821-reef' }) } }));")
  expect_identical(ctx$get("__other.status"), "ok")
  ctx$eval("__cache = {};")
  type_code(ctx, the_code)
  expect_identical(ctx$get("screen"), "survey")
})

test_that("an answer sent with no pass, or another visit's, is not stored", {
  ctx <- access_context()
  type_code(ctx, the_code)
  ctx$eval("__a = JSON.parse(doPost({ postData: { contents: JSON.stringify({ respondent_id: 'R1', q1: 'x' }) } }));
            __b = JSON.parse(doPost({ postData: { contents: JSON.stringify({ respondent_id: 'R1', q1: 'x', __surveyframe_access: accessPass }) } }));")
  expect_identical(ctx$get("__a.status"), "access")
  expect_identical(ctx$get("__b.status"), "access")
  expect_identical(stored(ctx), 0L)
})

test_that("a send whose reply was lost is offered again and stored once", {
  skip_if_not_installed("V8")
  ctx <- access_context(pre = "window.localStorage = { s: {}, getItem: function(k){ return this.s[k] === undefined ? null : this.s[k]; }, setItem: function(k, v){ this.s[k] = String(v); }, removeItem: function(k){ delete this.s[k]; } };")
  type_code(ctx, the_code)
  ctx$eval("__offline = true;")
  submit(ctx)
  expect_identical(ctx$get("deliveryState"), "failed")
  expect_identical(stored(ctx), 1L)
  expect_false(grepl("4821", ctx$get("JSON.stringify(window.localStorage.s)"), fixed = TRUE))
  ctx$eval("__offline = false; outboxRetry();")
  ctx$eval("retrySubmission();")
  ctx$eval("1")
  expect_identical(ctx$get("deliveryState"), "confirmed")
  expect_identical(stored(ctx), 1L)
})

test_that("a code changed or removed during collection lets people who are answering finish", {
  skip_if_not_installed("V8")
  ctx <- access_context()
  type_code(ctx, the_code)
  ctx$eval("__props.ACCESS_CODE = 'PALM-7730-KITE';")
  submit(ctx)
  expect_identical(stored(ctx), 1L)
  ctx$eval("__old = JSON.parse(doPost({ postData: { contents: JSON.stringify({ __surveyframe_action: 'access', respondent_id: 'RNEW', code: 'TIDE-4821-REEF' }) } }));")
  expect_identical(ctx$get("__old.status"), "wrong")
  # With the code gone from the script, the page that asks for one lets
  # everyone in, whatever they type.
  open <- access_context(code = "")
  type_code(open, "")
  expect_identical(open$get("screen"), "survey")
  submit(open)
  expect_identical(stored(open), 1L)
})

test_that("an unreadable reply and a host that sends the answers itself let no one in", {
  skip_if_not_installed("V8")
  ctx <- access_context(pre = "__offline = true;")
  type_code(ctx, the_code)
  expect_match(note_of(ctx), "could not be checked", fixed = TRUE)
  expect_identical(ctx$get("screen"), "welcome")
  host <- access_context(pre = "window.sframeSendResponse = function(){ return Promise.resolve(true); };")
  type_code(host, the_code)
  expect_match(note_of(host), "cannot be checked on this page", fixed = TRUE)
  expect_identical(host$get("screen"), "welcome")
})

test_that("with no code the page and the collector work as before", {
  skip_if_not_installed("V8")
  ctx <- access_context(code = "", access = FALSE)
  expect_identical(ctx$get("screen"), "survey")
  submit(ctx)
  expect_identical(ctx$get("__posts.length"), 1L)
  expect_identical(ctx$get("__posts[0].mode"), "no-cors")
  expect_false(grepl("__surveyframe", ctx$get("__posts[0].body"), fixed = TRUE))
  expect_identical(ctx$get("deliveryState"), "sent")
  expect_identical(stored(ctx), 1L)
  expect_identical(ctx$get("Object.keys(__props).length"), 0L)
  # A second send of 1 answer is stored again, as it was.
  ctx$eval("sendResponse(window._lastRow);")
  expect_identical(stored(ctx), 2L)
})

test_that("the export asks only where a web app can check, and a preview never asks", {
  expect_error(export_survey(access_study(), tempfile(), open = FALSE, ask_access_code = TRUE), class = "sframe_error")
  page <- function(...) {
    f <- tempfile(fileext = ".html")
    suppressMessages(export_survey(access_study(), f, open = FALSE, ...))
    paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  }
  url <- "https://script.google.com/macros/s/INVENTED/exec"
  expect_match(page(endpoint_url = url, ask_access_code = TRUE), 'data-access="on"', fixed = TRUE)
  expect_match(page(endpoint_url = url), 'data-access=""', fixed = TRUE)
  expect_match(page(preview = TRUE, ask_access_code = TRUE), 'data-access=""', fixed = TRUE)
})

test_that("the Host test says whether a code is set and long enough, and never the code", {
  state <- function(code) {
    ctx <- access_context(code = code)
    ctx$eval("__t = doPost({ postData: { contents: JSON.stringify({ __surveyframe_action: 'test', columns: ['respondent_id', 'q1'] }) } });")
    reply <- ctx$get("__t")
    if (nzchar(code)) expect_false(grepl(code, reply, fixed = TRUE))
    jsonlite::fromJSON(reply)$access
  }
  skip_if_not_installed("V8")
  expect_identical(state(""), "off")
  expect_identical(state("CLASS"), "short")
  expect_identical(state("ABCDEFGHIJ"), "short")
  expect_identical(state(the_code), "on")
})

access_url <- "https://script.google.com/macros/s/INVENTED/exec"
access_reply <- function(session, state = NULL) {
  session$setInputs(host_test_btn = sample.int(1e6, 1))
  reply <- list(status = "ok", test = TRUE, literal = TRUE, missing = list())
  if (!is.null(state)) reply$access <- state
  session$setInputs(host_test_result = list(url = access_url, ok = TRUE, reply = reply))
}

test_that("Host keeps the code in the page, dates the switch and needs a script that can check a code", {
  skip_if_not_installed("shiny")
  old_store <- options(surveyframe.interp_store_dir = tempfile("access-"))
  on.exit(options(old_store), add = TRUE)
  studio_save_server(instrument = access_study(), {
    session$setInputs(collect_endpoint = access_url, collect_sheet_url = "", collect_survey_link = "", access_on = FALSE)
    session$elapse(900)
    access_reply(session, "off")
    expect_true(srv$host_passed_state())
    hash <- sframe_content_hash(srv$rv$instrument)
    session$setInputs(access_on = TRUE)
    expect_false(srv$host_passed_state())
    expect_match(as.character(output$collect_test_why$html), "access code was switched on", fixed = TRUE)
    access_reply(session)
    expect_false(srv$host_passed_state())
    expect_match(output$host_test_status$html, "an older one", fixed = TRUE)
    access_reply(session, "off")
    expect_true(srv$host_passed_state())
    expect_match(output$host_test_status$html, "no access code yet", fixed = TRUE)
    page <- paste(readLines(output$collect_survey_dl, warn = FALSE), collapse = "\n")
    expect_match(page, 'data-access="on"', fixed = TRUE)
    expect_match(output$collect_file_access$html, "anyone with the link can answer", fixed = TRUE)
    access_reply(session, "short")
    expect_match(output$host_test_status$html, "short enough to guess", fixed = TRUE)
    access_reply(session, "on")
    expect_match(output$host_test_status$html, "asks for the access code.", fixed = TRUE)
    session$setInputs(access_changed = 1)
    expect_match(output$access_log$html, "Code changed: ", fixed = TRUE)
    # Off while the script still asks would refuse every answer.
    session$setInputs(access_on = FALSE)
    expect_match(output$access_log$html, "Delete the script property", fixed = TRUE)
    access_reply(session, "on")
    expect_false(srv$host_passed_state())
    expect_match(output$host_test_status$html, "every answer would be refused", fixed = TRUE)
    # The file and its hash hold nothing of it. The days are in the store.
    expect_identical(sframe_content_hash(srv$rv$instrument), hash)
    f <- tempfile(fileext = ".sframe")
    write_sframe(srv$rv$instrument, f)
    expect_false(grepl("access", paste(readLines(f, warn = FALSE), collapse = ""), ignore.case = TRUE))
    kept <- sframe_collect_store_read(sframe_collect_key(srv$rv$instrument))
    expect_identical(vapply(kept$access$changes, function(e) e$what, ""), c("on", "changed", "off"))
    expect_match(kept$access$changes[[1]]$at, "^20[0-9]{2}-[0-9]{2}-[0-9]{2}T")
  })
})

test_that("the box for the code has no id, so the page never sends the code to R", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("xml2")
  env <- new.env(parent = asNamespace("surveyframe"))
  sys.source(system.file("shiny", "app.R", package = "surveyframe"), envir = env)
  page <- xml2::read_html(as.character(htmltools::renderTags(env$ui)$html))
  box <- xml2::xml_find_all(page, "//div[contains(@class,'sf-access-code')]//input")
  expect_length(box, 1)
  expect_true(is.na(xml2::xml_attr(box, "id")))
  expect_true(is.na(xml2::xml_attr(box, "name")))
  expect_false(inherits(xml2::xml_find_first(page, "//input[@id='access_on' and @type='checkbox' and not(@checked)]"), "xml_missing"))
})
