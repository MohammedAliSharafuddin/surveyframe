# tests/testthat/test-collector-standalone.R
#
# A collector script made outside its Sheet is standalone: Apps Script gives
# it no active spreadsheet. The collector then opens the Sheet named in
# TARGET_SHEET_URL. Before 0.4.4 it called getActiveSpreadsheet() alone, so
# doPost() threw, the page (posting no-cors) still thanked the respondent,
# and every response was lost. Runs the real doPost() under V8 against the
# mock in helper-apps-script.R.
#
# Checked once by hand against a real standalone Apps Script deployment,
# since CI cannot reach Google: see the note at the end of this file.

sheet <- "https://docs.google.com/spreadsheets/d/1AbC_def-123/edit#gid=0"

test_that("a standalone collector writes to the Sheet in TARGET_SHEET_URL", {
  ctx <- apps_script_context(c("id", "q1"), sheet_url = sheet)
  ctx$eval("__standalone = true;")
  apps_script_post(ctx, c(id = "r1", q1 = "4"))
  expect_identical(apps_script_reply(ctx)$status, "ok")
  expect_identical(ctx$get("__openedId"), "1AbC_def-123")
  expect_identical(ctx$get("__ss.sheets['Responses'].rows.length"), 2L)
})

test_that("a bound collector keeps writing to its own Sheet", {
  ctx <- apps_script_context(c("id", "q1"), sheet_url = sheet)
  apps_script_post(ctx, c(id = "r1", q1 = "4"))
  expect_identical(apps_script_reply(ctx)$status, "ok")
  expect_null(ctx$get("__openedId"))
  expect_identical(ctx$get("__ss.sheets['Responses'].rows.length"), 2L)
})

test_that("a standalone collector with no Sheet URL says so", {
  ctx <- apps_script_context(c("id", "q1"))
  ctx$eval("__standalone = true;")
  apps_script_post(ctx, c(id = "r1", q1 = "4"))
  reply <- apps_script_reply(ctx)
  expect_identical(reply$status, "error")
  expect_match(reply$message, "TARGET_SHEET_URL")
})

test_that("export_google_sheet() fills TARGET_SHEET_URL", {
  inst <- sframe_demo("first_survey")$instrument
  out <- tempfile("gs_")
  dir.create(out)
  on.exit(unlink(out, recursive = TRUE), add = TRUE)
  path <- export_google_sheet(inst, sheet_url = sheet, output_dir = out)
  gs <- readLines(path, warn = FALSE)
  expect_true(any(grepl(paste0("const TARGET_SHEET_URL = \"", sheet, "\";"), gs, fixed = TRUE)))
})

test_that("export_google_sheet() makes an output folder that does not exist yet", {
  out <- file.path(tempfile("gs_"), "collector")
  on.exit(unlink(dirname(out), recursive = TRUE), add = TRUE)
  path <- export_google_sheet(sframe_demo("first_survey")$instrument,
                              sheet_url = sheet, output_dir = out)
  expect_true(file.exists(path))
})

# Live check (MAS, by hand): a standalone script made at script.google.com
# from this template with TARGET_SHEET_URL filled, deployed as a web app,
# took 1 test response into the named Sheet. Date and result to be added.
