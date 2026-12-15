# tests/testthat/test-collector-host-test.R
#
# The collector bound to a copied template Sheet. It holds no column list
# of its own, so SurveyStudio's Host stage sends 1 test answer with the
# survey's columns. The collector writes the header only while the Sheet
# holds no responses, files the test answer on a Test tab and replies with
# what it found. Runs the real doPost() under V8 against the mock in
# helper-apps-script.R.

host_test_body <- function(columns, answer = list(id = "test")) {
  c(list(`__surveyframe_action` = "test", columns = I(columns)), answer = list(answer))
}

host_post <- function(ctx, body) {
  json <- jsonlite::toJSON(body, auto_unbox = TRUE)
  ctx$eval(sprintf("__lastReply = doPost({ postData: { contents: %s } });",
                   jsonlite::toJSON(as.character(json), auto_unbox = TRUE)))
  jsonlite::fromJSON(ctx$get("__lastReply"))
}

test_that("a Host test on an empty Sheet writes the header and files the answer on the Test tab", {
  ctx <- apps_script_context(character())
  reply <- host_post(ctx, host_test_body(c("id", "q1", "q2"), list(id = "t1", q1 = "3")))
  expect_identical(reply$status, "ok")
  expect_true(isTRUE(reply$test))
  expect_true(isTRUE(reply$literal))
  expect_length(reply$missing, 0)
  expect_identical(as.character(ctx$get("__ss.sheets['Responses'].rows")), c("id", "q1", "q2"))
  test_rows <- ctx$get("__ss.sheets['Test'].rows")
  expect_identical(NROW(test_rows), 1L)
  expect_match(paste(unlist(test_rows), collapse = " "), "t1")
})

test_that("a Host test leaves the header of a Sheet that holds responses and names the missing columns", {
  ctx <- apps_script_context(character())
  host_post(ctx, host_test_body(c("id", "q1")))
  apps_script_post(ctx, c(id = "r1", q1 = "5"))
  expect_identical(apps_script_reply(ctx)$status, "ok")
  reply <- host_post(ctx, host_test_body(c("id", "q1", "q9")))
  expect_identical(reply$status, "ok")
  expect_identical(as.character(reply$missing), "q9")
  expect_identical(unlist(ctx$get("__ss.sheets['Responses'].rows[0]")), c("id", "q1"))
  expect_identical(ctx$get("__ss.sheets['Responses'].rows.length"), 2L)
})

test_that("a response to a template Sheet with no header yet is refused and nothing is written", {
  ctx <- apps_script_context(character())
  apps_script_post(ctx, c(id = "r1", q1 = "5"))
  reply <- apps_script_reply(ctx)
  expect_identical(reply$status, "error")
  expect_match(reply$message, "Host")
  expect_true(ctx$get("!__ss.sheets['Responses'] || __ss.sheets['Responses'].rows.length === 0"))
})

test_that("a Host test reports a Sheet whose Sheets service is missing", {
  ctx <- apps_script_context(character())
  ctx$eval("__sheetsEnabled = false; Sheets = undefined;")
  reply <- host_post(ctx, host_test_body(c("id", "q1")))
  expect_identical(reply$status, "ok")
  expect_false(isTRUE(reply$literal))
})

test_that("a Host test with a column list that is not a list of names is refused", {
  ctx <- apps_script_context(character())
  reply <- host_post(ctx, list(`__surveyframe_action` = "test", columns = "id"))
  expect_identical(reply$status, "error")
})
