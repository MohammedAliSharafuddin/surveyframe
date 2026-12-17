# tests/testthat/test-studio-amendment-signoff.R
#
# Studio's amendment log had no author or sign-off column, so a second
# reviewer's sign-off typed in the dialog could not be seen in Studio. The
# web verifier shows it under "Signed off by". Studio now shows both.

studio_signoff_amended <- function(author = NULL, signoff = NULL) {
  ins <- read_sframe(sframe_demo("two_group", preview = FALSE)$instrument_path)
  changed <- ins
  changed$items[[2]]$label <- "How many sessions did you attend in total?"
  suppressMessages(amend_sframe(
    ins, changed, reason_code = "instrument_revision",
    reason_text = "Clearer wording.", tier = "design",
    deviation_report = "Wording only.", author = author,
    second_signoff = signoff, version = "1.0.1"))
}

test_that("Studio's amendment log shows the author and who signed off", {
  amended <- studio_signoff_amended(author = "A. Researcher",
                                    signoff = "Prof. Reviewer")
  hist <- sframe_studio_amendment_history(amended)
  expect_true(all(c("Author", "Signed off by") %in% names(hist)))
  expect_identical(hist$Author, "A. Researcher")
  expect_identical(hist$`Signed off by`, "Prof. Reviewer")
  # The columns sit after the deviation report, as in the web verifier.
  expect_identical(match(c("Deviation report", "Author", "Signed off by"), names(hist)),
                   5:7)
})

test_that("an amendment with no author or sign-off reads as the verifier shows it", {
  amended <- studio_signoff_amended()
  hist <- sframe_studio_amendment_history(amended)
  expect_identical(hist$Author, "")
  expect_identical(hist$`Signed off by`, "none")
})

test_that("an older amendment without the fields is blank-safe", {
  amended <- studio_signoff_amended(author = "A. Researcher",
                                    signoff = "Prof. Reviewer")
  amended$amendments[[1]]$author <- NULL
  amended$amendments[[1]]$signoff <- NULL
  hist <- sframe_studio_amendment_history(amended)
  expect_identical(hist$Author, "")
  expect_identical(hist$`Signed off by`, "none")
})

test_that("a sign-off typed in the dialog reaches the log Studio shows", {
  ins <- read_sframe(sframe_demo("two_group", preview = FALSE)$instrument_path)
  changed <- ins
  changed$items[[2]]$label <- "How many sessions did you attend in total?"
  applied <- NULL
  shiny::testServer(sframe_studio_amend_server, args = list(id = "amend"), {
    session$setInputs(reason_code = "instrument_revision",
                      reason_text = "Clearer wording.", tier = "design",
                      deviation_report = "Wording only.",
                      author = "A. Researcher", signoff = "Prof. Reviewer",
                      version = "1.0.1")
    session$returned$open(ins, changed, "Start",
                          on_apply = function(new, how) applied <<- new)
    session$setInputs(action = list(what = "record"))
  })
  expect_false(is.null(applied))
  hist <- sframe_studio_amendment_history(applied)
  expect_identical(hist$Author, "A. Researcher")
  expect_identical(hist$`Signed off by`, "Prof. Reviewer")
})
