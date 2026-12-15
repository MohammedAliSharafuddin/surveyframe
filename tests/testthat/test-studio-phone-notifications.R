# tests/testthat/test-studio-phone-notifications.R
#
# On a phone a notification sat over the bottom bar and over the screen's
# docked action, so a press on Download in the 10 s after the plan export
# notice landed on the notice. Notifications sit above both.

test_that("notifications sit above the bottom bar and the docked action on a phone", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  tab <- regexpr("@media (max-width: 899px) {", src, fixed = TRUE)
  phone <- regexpr("@media (max-width: 599px) {", src, fixed = TRUE)
  expect_gt(tab, 0)
  expect_gt(phone, 0)
  above_bar <- regexpr("#shiny-notification-panel { bottom: calc(64px + env(safe-area-inset-bottom)) !important; }",
                       src, fixed = TRUE)
  above_dock <- regexpr("#shiny-notification-panel { bottom: calc(132px + env(safe-area-inset-bottom)) !important; }",
                        src, fixed = TRUE)
  expect_gt(above_bar, tab)
  expect_gt(above_dock, phone)
})
