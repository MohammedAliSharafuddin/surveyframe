# tests/testthat/test-studio-seal-browser.R
#
# Sealing by clicking, in a real browser: the dialog, the badge beside the
# title, the line on Host, and the dating card that opens after it.

test_that("a draft is sealed from Host and reads Sealed", {
  b <- ui1_studio("instrument:two_group")
  badge <- "$('#studio_plan_state').text()"
  expect_true(ui2_wait(b, paste0(badge, " === 'Draft'"), 30))
  expect_true(ui1_screen(b, "host"))
  expect_true(ui2_wait(b, "$('#plan_date_seal_first').length === 1", 20))
  # Opening Host shows the card alone. The dialog waits for a press.
  Sys.sleep(1.5)
  expect_false(ui2_js(b, "$('#shiny-modal').is(':visible')"))
  ui2_js(b, "$('#seal_btn').click(); true")
  # A Google Sheet, a PostgreSQL database, a file and another service.
  expect_true(ui2_wait(b, "$('input[name=seal_storage]').length === 4", 20))
  # Nothing chosen: the dialog says what is missing and stays open.
  ui2_js(b, "$('#seal_confirm').click(); true")
  expect_true(ui2_wait(b, "$('#seal_problem').text().indexOf('Choose where') === 0", 20))
  ui2_js(b, "$('input[name=seal_storage][value=own_file]').click(); true")
  Sys.sleep(0.5)
  ui2_js(b, "$('#seal_confirm').click(); true")
  expect_true(ui2_wait(b, paste0(badge, " === 'Sealed'"), 30))
  expect_true(ui2_wait(b, "$('#seal_line').text().indexOf('Sealed as version') === 0", 20))
  expect_true(ui2_wait(b, "$('#plan_date_btn').length === 1", 20))
  expect_true(ui2_wait(b, "$('#seal_sframe_dl').is(':visible')", 20))
})
