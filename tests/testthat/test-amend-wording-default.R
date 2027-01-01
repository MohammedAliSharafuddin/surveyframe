# tests/testthat/test-amend-wording-default.R
#
# An edit to wording only, such as the thank-you message, opened Studio's
# amendment dialog on "Design amendment: what is measured or analysed". The
# welcome, consent and thank-you wording lives in `render`, and a wording
# change is a correction, as amend_sframe()'s own example records it. The
# dialog now starts on Correction for a wording-only change, and still starts
# on Design amendment for a change to what is measured. Only the starting
# choice moves: nothing recorded and no hash changes.

wd_before <- function() {
  ins <- sframe_demo("likert_scale")$instrument
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins, path)
  read_sframe(path)
}

test_that("a thank-you message edit is a wording-only change", {
  before <- wd_before()
  after <- before
  after$render$thankyou$message <- "Thank you for your time."
  p <- sframe_amendment_preview(before, after)
  expect_identical(p$changed_fields, "render")
  expect_true(p$wording_only)
  expect_false(p$design_forced)
})

test_that("the dialog starts on Correction for a wording-only change", {
  before <- wd_before()
  after <- before
  after$render$welcome$intro_text <- "A shorter welcome."
  p <- sframe_amendment_preview(before, after)
  html <- as.character(sframe_studio_amend_modal(shiny::NS("a"), p, "Start"))
  expect_match(html, '<option value="pipeline" selected>', fixed = TRUE)
  expect_true(sframe_studio_amend_info(p, "Start")$wording_only)
})

test_that("a change to what is measured still starts on Design amendment", {
  before <- wd_before()
  after <- before
  after$render$thankyou$show_download <- !isTRUE(after$render$thankyou$show_download)
  p <- sframe_amendment_preview(before, after)
  expect_false(p$wording_only)
  after2 <- before
  after2$items[[1]]$required <- !isTRUE(after2$items[[1]]$required)
  p2 <- sframe_amendment_preview(before, after2)
  expect_false(p2$wording_only)
  html <- as.character(sframe_studio_amend_modal(shiny::NS("a"), p2, "Start"))
  expect_match(html, '<option value="design" selected>', fixed = TRUE)
})

test_that("a data correction keeps its own starting choice", {
  before <- wd_before()
  p <- sframe_amendment_preview(before, before)
  expect_false(p$wording_only)
  html <- as.character(sframe_studio_amend_modal(shiny::NS("a"), p, "Start",
                                                 defaults = list(reason_code = "bot_removal")))
  expect_match(html, '<option value="pipeline" selected>', fixed = TRUE)
})

test_that("the builder counts the thank-you wording as wording too", {
  ctx <- builder_context()
  ins <- wd_before()
  builder_open(ctx, ins)
  ctx$eval("var o={fields:{render:sframeCanonStr(S.render)}};
            var p={render:JSON.parse(JSON.stringify(S.render))};
            p.render.thankyou=p.render.thankyou||{}; p.render.thankyou.message='Thanks.';")
  expect_true(ctx$get("sframeWordingOnly(o,p,['render'])"))
  ctx$eval("p.render.thankyou.redirect_url='https://example.org/';")
  expect_false(ctx$get("sframeWordingOnly(o,p,['render'])"))
})
