# tests/testthat/test-studio-second-round.R
#
# The second round of the 0.4.4 manual check: what belongs to 1 study stays
# with it, a response with no ID is not a repeat, 1 removal leaves out 1
# response, and the words on the screen match what was done.

sr_study <- function(title = "Study A", created = "2026-12-25T08:00:00Z", study = NULL, plan = list(), checks = list()) {
  ins <- sframe_instrument(title, components = c(list(
    sframe_item("q1", "First", type = "numeric"), sframe_item("q2", "Second", type = "numeric")), checks))
  ins$meta$created_at <- created
  ins$meta$authors <- list(list(name = paste("Author of", title)))
  ins$study <- study
  ins$analysis_plan <- plan
  ins
}
sr_data <- function(ids) data.frame(
  respondent_id = ids, started_at = sprintf("2026-12-01 10:%02d:00", seq_along(ids)),
  submitted_at = sprintf("2026-12-01 10:%02d:30", seq_along(ids)),
  q1 = seq_along(ids), q2 = rev(seq_along(ids)), stringsAsFactors = FALSE)
sr_quality <- function(...) list(id = "check", research_question = "Data quality", family = "data_quality",
                                 method = "quality", options = list(respondent_id = "respondent_id", ...))

test_that("another study brings its own Sheet address, report title and authors", {
  skip_if_not_installed("shiny")
  studio_save_server({
    last <- list()
    session$sendInputMessage <- function(inputId, message) last[[inputId]] <<- message$value
    session$setInputs(collect_sheet_url = "https://docs.google.com/spreadsheets/d/INVENTED-A/edit",
                      rpt_title = "Study A", rpt_authors = "Author of Study A")
    session$flushReact()
    expect_match(last$sheet_url, "INVENTED-A", fixed = TRUE)
    session$setInputs(sheet_url = last$sheet_url, rpt_title = "A title typed for A", rpt_authors = "Typed Name")
    # An edit of the same study leaves the typed title alone.
    same <- srv$rv$instrument; same$meta$title <- "Study A, reworded"
    last <- list()
    srv$rv$instrument <- same; session$flushReact()
    expect_null(last$rpt_title)
    b <- sr_study("Study B", "2026-12-26T09:00:00Z")
    srv$rv$builder <- sframe_builder_state_from_instrument(b)
    srv$rv$instrument <- b; session$flushReact()
    expect_identical(last$sheet_url, "")
    expect_identical(last$rpt_title, "Study B")
    expect_identical(last$rpt_authors, "Author of Study B")
  }, instrument = sr_study())
})

test_that("an amended survey is called amended until it is sealed again", {
  sealed <- list(state = "sealed", version = "1.0.0", sealed_at = "2026-12-26T09:00:00Z")
  expect_identical(sframe_studio_plan_state(TRUE, seal = sealed)$id, "sealed")
  s <- sframe_studio_plan_state(TRUE, amended = TRUE, seal = utils::modifyList(sealed, list(state = "amended")))
  expect_identical(s$label, "Amended")
  expect_match(s$text, "Sealed as version 1.0.0 on 26 December 2026, and amended since.", fixed = TRUE)
  s <- sframe_studio_plan_state(TRUE, seal = utils::modifyList(sealed, list(state = "broken")))
  expect_identical(s$id, "changed")
  expect_match(s$text, "with no amendment recorded", fixed = TRUE)
})

test_that("Analyse numbers its questions as Interpret and the report do", {
  txt <- readLines(system.file("shiny", "app.R", package = "surveyframe"), warn = FALSE)
  from <- grep("^studio_rq_heading <- function", txt)[1]
  to <- from + which(txt[from:length(txt)] == "}")[1] - 1L
  env <- new.env(); eval(parse(text = txt[from:to]), env)
  expect_identical(env$studio_rq_heading("Check 1", "alpha"), "Check 1: alpha")
  expect_identical(env$studio_rq_heading("RQ 1", "RQ1"), "RQ 1")
  expect_identical(env$studio_rq_heading("RQ 1", "k3x9q2a"), "RQ 1")
  expect_true(any(grepl("studio_rq_heading(labels[[i]], block$id)", txt, fixed = TRUE)))
})

test_that("every list of the plan numbers it alike", {
  plan <- list(
    list(id = "a1", research_question = "Measurement check: missing answers", family = "data_quality", method = "missing_data", variables = "q1"),
    list(id = "b1", research_question = "RQ1: How large is q1?", objective = "o1", family = "descriptive", method = "descriptives", variables = "q1"),
    list(id = "00iknzg", research_question = "Does it fail?", objective = "o1", family = "comparison", method = "no_such_method", variables = "q2"))
  ins <- sr_study(study = list(objectives = list(list(id = "o1", text = "Describe q1."))), plan = plan)
  expect_identical(sframe_plan_labels(plan), c("Check 1", "RQ 1", "RQ 2"))
  expect_identical(sframe_studio_declared_plan(ins)[["Research question"]],
                   c("Check 1: missing answers", "RQ 1: How large is q1?", "RQ 2: Does it fail?"))
  r <- suppressWarnings(run_analysis_plan(sr_data(c("a", "b", "c")), ins))
  expect_output(print(r), "Check 1: missing answers\n", fixed = TRUE)
  expect_output(print(r), "RQ 1: How large is q1?\n", fixed = TRUE)
  expect_match(r[[3]]$error, "^RQ 2 ")
  expect_match(sframe_descriptives_not_repeated(ins, list(q1 = 2:3)), "(RQ 1, 2)", fixed = TRUE)
})

test_that("Design labels the plan as R does", {
  skip_if_not_installed("V8")
  ctx <- builder_context()
  q <- function(id, ...) utils::modifyList(list(id = id, research_question = "Q", family = "descriptive", method = "descriptives", variables = "q1"), list(...))
  plans <- list(
    list(q("a"), q("b", method = "reliability_alpha")),
    list(q("a", method = "reliability_alpha"), q("b", objective = "o1"), q("c", family = "data_quality"), q("d")),
    list(q("a", research_question = " measurement check: x"), q("b", objective = "__none"), q("c", objective = "o1")))
  for (p in plans) {
    ctx$assign("__plan", p)
    js <- ctx$get("(function(){S.analysis_plan=__plan;return __plan.map(function(b,i){return planLabel(i);});})()")
    expect_identical(js, sframe_plan_labels(p))
  }
})

test_that("responses with no ID are named and stay in the analysis", {
  d <- sr_data(c("", NA, " ", "a", "b", "b"))
  q <- sframe_quality_results(d, sr_study(), respondent_id = "respondent_id", exclude = "duplicate")
  expect_identical(q$duplicates$blank_rows, 1:3)
  expect_identical(q$duplicates$n_duplicates, 1L)
  expect_identical(q$duplicates$flagged_rows, 5:6)
  expect_identical(q$exclusions$row, 6L)
  expect_false(any(grepl("ID NA", q$flags$reason)))
  expect_output(print(q), "3 responses have no respondent ID: rows 1, 2 and 3.", fixed = TRUE)
  expect_match(sframe_blank_id_sentence(4L), "^1 response has no respondent ID: row 4\\.")
  expect_match(sframe_blank_id_sentence(1:12), "10 and 2 more", fixed = TRUE)
})

test_that("removing a response is refused when its ID is on 2 rows", {
  skip_if_not_installed("shiny")
  studio_save_server({
    said <- character(0)
    session$sendNotification <- function(type, message) said <<- c(said, paste(unlist(message), collapse = " "))
    session$setInputs(remove_response_id = "b", remove_response_btn = 1)
    expect_match(paste(said, collapse = " "), "Respondent ID b is on rows 2 and 3, so removing it would leave out 2 responses. Nothing was removed.", fixed = TRUE)
    expect_length(sframe_removed_respondents(srv$rv$instrument), 0L)
  }, instrument = sr_study(plan = list(sr_quality())), responses = sr_data(c("a", "b", "b")))
})

test_that("the data quality sentence follows the exclusions switch", {
  ins <- sr_study(plan = list(sr_quality(exclude = "duplicate")))
  d <- sr_data(c("a", "b", "b", "c"))
  say <- function(x) x[[1]]$apa
  expect_match(say(run_analysis_plan(d, ins)), "The plan excludes 1 of them, so the other analyses use 3.", fixed = TRUE)
  off <- run_analysis_plan(d, ins, exclusions = FALSE)
  expect_match(say(off), "Data quality checks flagged 2 of 4 respondents", fixed = TRUE)
  expect_no_match(say(off), "other analyses use", fixed = TRUE)
  expect_no_match(say(sframe_with_exclusions(FALSE, run_analysis_plan(d, ins))), "other analyses use", fixed = TRUE)
})

test_that("the reader is told what a removal and a screening answer left out", {
  ins <- sr_study(plan = list(sr_quality(exclude = "duplicate", exclude_respondents = "b")))
  s <- sframe_report_sample_sentence(sframe_screen_data(sr_data(c("a", "b", "b", "c")), ins), ins)
  expect_match(s, "the plan excludes 2 (", fixed = TRUE)
  expect_match(s, "2 removed by an amendment", fixed = TRUE)
  expect_match(s, "1 met more than 1 of these", fixed = TRUE)
})

test_that("written exclusion rules that the plan does not set bring a warning", {
  words <- list(preregistration = list(exclusion_rules = "Leave out anyone under 60 seconds."))
  expect_true(sframe_exclusions_unapplied(sr_study(study = words)))
  # A data quality question that sets no rule applies none. 1 removed by hand is no rule.
  expect_true(sframe_exclusions_unapplied(sr_study(study = words, plan = list(sr_quality()))))
  expect_true(sframe_exclusions_unapplied(sr_study(study = words, plan = list(sr_quality(exclude_respondents = "a")))))
  expect_false(sframe_exclusions_unapplied(sr_study(study = words, plan = list(sr_quality(exclude = "speed")))))
  for (none in c("None", "none.", "No exclusions", "Not applicable", " ")) {
    expect_false(sframe_exclusions_unapplied(sr_study(study = list(preregistration = list(exclusion_rules = none)))), info = none)
  }
  expect_false(sframe_exclusions_unapplied(sr_study()))
  d <- sr_data(c("a", "b", "c"))
  expect_match(sframe_report_sample_sentence(d, sr_study(study = words)),
               "The analyses use all 3 responses. This study states exclusion rules in words, and its plan sets none of them", fixed = TRUE)
  expect_identical(sframe_report_sample_sentence(d, sr_study()), "The analyses use all 3 responses.")
})

test_that("a draft read from a file is edited and written freely, a sealed one is not", {
  f <- tempfile(fileext = ".sframe"); write_sframe(sr_study(), f)
  draft <- read_sframe(f)
  draft$items[[1]]$label <- "Reworded"
  g <- tempfile(fileext = ".sframe")
  expect_no_error(write_sframe(draft, g))
  expect_identical(read_sframe(g)$items[[1]]$label, "Reworded")
  sealed <- seal_sframe(read_sframe(g), storage = "own_file")
  h <- tempfile(fileext = ".sframe"); write_sframe(sealed, h)
  back <- read_sframe(h)
  back$items[[1]]$label <- "Reworded again"
  expect_error(write_sframe(back, tempfile(fileext = ".sframe")), "amend_sframe", class = "sframe_error")
})

test_that("Interpret says Written once the text is saved", {
  skip_if_not_installed("shiny")
  studio_save_server({
    ins <- srv$rv$instrument
    id <- paste0("rpt_interp_1_check_", substr(sframe_interp_store_key(ins), 1L, 8L))
    do.call(session$setInputs, stats::setNames(list("Clean data."), id))
    session$elapse(2000)
    kept <- sent("studio-interp-kept")
    expect_gt(length(kept), 0L)
    m <- kept[[length(kept)]]$message
    expect_true(m$ok)
    expect_identical(m$text[[id]], "Clean data.")
    expect_identical(sframe_interp_store_read(ins)$check, "Clean data.")
  }, instrument = sr_study(plan = list(sr_quality())), responses = sr_data(c("a", "b", "c")))
})

test_that("the amendment dialog takes a version number, not words", {
  bad <- sframe_studio_version_problem
  for (v in c("1.1.0", "2", "1.4", "")) expect_null(bad(v, "1.0.0"), info = v)
  for (v in c("A clearer wording", "v2", "1.0.0-beta", "1.", "1.2.3.4")) expect_match(bad(v, "1.0.0"), "such as 1.1.0", info = v)
  # A study already on its own scheme keeps it.
  expect_null(bad("2026-autumn", "2026-spring"))
  before <- sr_study()
  after <- before
  after$meta$description <- "Changed"
  applied <- NULL
  shiny::testServer(sframe_studio_amend_server, args = list(id = "amend"), {
    session$setInputs(reason_code = "instrument_revision", reason_text = "Clearer wording.", tier = "design",
                      deviation_report = "Wording only.", author = "", signoff = "", version = "A clearer wording")
    session$returned$open(before, after, "Start", on_apply = function(new, how) applied <<- new)
    session$setInputs(action = list(what = "record", n = 1))
    expect_null(applied)
    session$setInputs(version = "1.1.0")
    session$setInputs(action = list(what = "record", n = 2))
  })
  expect_identical(applied$meta$version, "1.1.0")
})

test_that("Quality warns about written rules that the plan does not set", {
  words <- list(preregistration = list(exclusion_rules = "Leave out anyone under 60 seconds."))
  skip_if_not_installed("shiny")
  d <- sr_data(c("a", "b", "c"))
  studio_save_server(expect_match(as.character(output$quality_output$html), "exclusions_unapplied_quality", fixed = TRUE),
                     instrument = sr_study(study = words), responses = d)
  studio_save_server(expect_no_match(as.character(output$quality_output$html), "exclusions_unapplied_quality", fixed = TRUE),
                     instrument = sr_study(study = words, plan = list(sr_quality(exclude = "speed"))), responses = d)
})
