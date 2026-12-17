# tests/testthat/test-plan-exclusions-full.R
#
# A plan could not state a preregistration's exclusions in full. Straight-
# lining was checked within each scale only, so "the same answer to every
# item" across the survey could not be declared, no setting excluded by a
# screening answer, and the plan and the registration answers did not say
# which rules exclude. Both are options of the data quality question:
# straightline_scope and exclude_answers. The demos' own responses only.

quality_block <- function(ins) {
  k <- which(vapply(ins$analysis_plan, function(b)
    identical(sframe_analysis_method(b), "quality"), logical(1)))
  k[1]
}

# Every rating answer a respondent gave, by the rule the option states: the
# rating questions, the rows of each grid and the items of each scale.
survey_rating_flags <- function(ins, data, min_answers = 4) {
  cols <- unique(c(
    unlist(lapply(ins$items, function(it) if (it$type %in% c("likert", "matrix"))
      surveyframe:::sframe_item_response_columns(ins, it))),
    unlist(lapply(ins$scales, function(s) s$items))))
  cols <- intersect(cols, names(data))
  m <- sapply(data[cols], function(x) suppressWarnings(as.numeric(as.character(x))))
  v <- apply(m, 1, function(z) if (sum(!is.na(z)) < min_answers) NA else stats::var(z, na.rm = TRUE))
  which(!is.na(v) & v == 0)
}

test_that("straightline_scope = \"survey\" checks every rating answer together", {
  d <- sframe_demo("matrix_likert", preview = FALSE)
  per_grid <- sframe_quality_results(d$responses, d$instrument)
  qr <- sframe_quality_results(d$responses, d$instrument, straightline_scope = "survey")
  expected <- survey_rating_flags(d$instrument, d$responses)
  expect_length(qr$straightline, 1)
  sl <- qr$straightline[[1]]
  expect_identical(sl$scope, "survey")
  expect_true(isTRUE(sl$checked))
  expect_identical(as.integer(sl$flagged_rows), as.integer(expected))
  # The whole survey and the grid are different rules on these data.
  expect_false(identical(sort(sl$flagged_rows),
                         sort(unlist(lapply(per_grid$straightline, function(s) s$flagged_rows)))))
  reasons <- qr$flags$reason[qr$flags$check == "Straight-lining"]
  expect_true(all(reasons == "Gave the same answer to every rating question in the survey"))
})

test_that("straightline_scope = \"both\" keeps the scales and adds the whole survey", {
  d <- sframe_demo("factor_structure", preview = FALSE)
  qr <- sframe_quality_results(d$responses, d$instrument, straightline_scope = "both")
  scopes <- vapply(qr$straightline, function(s) s$scope %||% "scale", character(1))
  expect_identical(sort(unname(scopes)), c("scale", "scale", "survey"))
  survey <- Filter(function(s) identical(s$scope, "survey"), qr$straightline)[[1]]
  expect_identical(as.integer(survey$flagged_rows),
                   as.integer(survey_rating_flags(d$instrument, d$responses)))
  expect_error(sframe_quality_results(d$responses, d$instrument, straightline_scope = "items"),
               "straightline_scope")
})

test_that("the plan's quality question excludes whole-survey straight-liners", {
  d <- sframe_demo("matrix_likert", preview = FALSE)
  ins <- d$instrument
  k <- quality_block(ins)
  ins$analysis_plan[[k]]$options$straightline_scope <- "survey"
  qr <- sframe_plan_quality(d$responses, ins)
  sl_rows <- qr$flags$row[qr$flags$check == "Straight-lining"]
  expect_identical(sort(unique(sl_rows)), as.integer(survey_rating_flags(ins, d$responses)))
  expect_true(all(sl_rows %in% qr$exclusions$row))
  expect_null(surveyframe:::sframe_ignored_options("quality", ins$analysis_plan[[k]]$options))
})

test_that("exclude_answers excludes every respondent who gave a named answer", {
  d <- sframe_demo("first_survey", preview = FALSE)
  ins <- d$instrument
  k <- quality_block(ins)
  ins$analysis_plan[[k]]$options$exclude_answers <- list(attendee_type = "returning")
  qr <- sframe_plan_quality(d$responses, ins)
  returning <- which(d$responses$attendee_type == "returning")
  screened <- qr$flags[qr$flags$check == "Screening answer", , drop = FALSE]
  expect_identical(sort(screened$row), returning)
  expect_true(all(screened$excluded))
  expect_true(all(returning %in% qr$exclusions$row))
  expect_match(screened$reason[1], "“I have attended before”", fixed = TRUE)
  expect_null(surveyframe:::sframe_ignored_options("quality", ins$analysis_plan[[k]]$options))
  # Called directly, the same option.
  direct <- sframe_quality_results(d$responses, d$instrument,
                                   exclude_answers = list(attendee_type = "returning"))
  expect_identical(sort(direct$exclusions$row), returning)
})

test_that("validate_sframe() checks the 2 options", {
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  k <- quality_block(ins)
  ok <- ins
  ok$analysis_plan[[k]]$options$exclude_answers <- list(attendee_type = "returning")
  ok$analysis_plan[[k]]$options$straightline_scope <- "survey"
  expect_no_error(validate_sframe(ok))

  bad_scope <- ins
  bad_scope$analysis_plan[[k]]$options$straightline_scope <- "everything"
  expect_error(validate_sframe(bad_scope), "straightline_scope", fixed = TRUE)

  bad_item <- ins
  bad_item$analysis_plan[[k]]$options$exclude_answers <- list(no_such_item = "x")
  expect_error(validate_sframe(bad_item), "no_such_item", fixed = TRUE)

  bad_value <- ins
  bad_value$analysis_plan[[k]]$options$exclude_answers <- list(attendee_type = "staff")
  expect_error(validate_sframe(bad_value), "staff", fixed = TRUE)
})

test_that("the options survive a save and a read", {
  d <- sframe_demo("first_survey", preview = FALSE)
  ins <- d$instrument
  k <- quality_block(ins)
  ins$analysis_plan[[k]]$options$exclude_answers <- list(attendee_type = "returning")
  ins$analysis_plan[[k]]$options$straightline_scope <- "both"
  ins$meta$title <- "Screened by attendance"
  path <- tempfile(fileext = ".sframe")
  write_sframe(ins, path, new_instrument = TRUE)
  back <- read_sframe(path)
  expect_no_error(validate_sframe(back))
  qr <- sframe_plan_quality(d$responses, back)
  expect_identical(sort(qr$flags$row[qr$flags$check == "Screening answer"]),
                   which(d$responses$attendee_type == "returning"))
})

test_that("the plan and the registration answers state the screening rules", {
  d <- sframe_demo("matrix_likert", preview = FALSE)
  ins <- d$instrument
  k <- quality_block(ins)
  ins$analysis_plan[[k]]$options$straightline_scope <- "survey"
  ins$analysis_plan[[k]]$options$exclude_answers <- list(format = "online")
  md <- paste(sframe_plan_md(sframe_plan_blocks(ins)), collapse = "\n")
  expect_match(md, "**Screening rules:**", fixed = TRUE)
  expect_match(md, "the same answer to every rating question in the survey is excluded", fixed = TRUE)
  expect_match(md, "less than a third of the median completion time is excluded", fixed = TRUE)
  expect_match(md, "\u201cOnline\u201d to \u201cHow did you take the course?\u201d is excluded", fixed = TRUE)

  ans <- sframe_registration_answers(ins, "aspredicted")
  excl <- ans$answer[ans$question == "6) Outliers and Exclusions"]
  expect_match(excl, "the same answer to every rating question in the survey is excluded", fixed = TRUE)
  expect_match(excl, "\u201cOnline\u201d to \u201cHow did you take the course?\u201d is excluded", fixed = TRUE)
  expect_match(excl, "Attention check read_check", fixed = TRUE)
})

test_that("the plan and the registration answers state the fewer than 30 rule with a fallback", {
  ins <- sframe_demo("multi_group", preview = FALSE)$instrument
  k <- which(vapply(ins$analysis_plan, function(b) sframe_analysis_method(b) == "anova_one", logical(1)))[1]
  skip_if(is.na(k), "multi_group plans no one-way ANOVA")
  ins$analysis_plan[[k]]$options$if_assumptions_fail <- "kruskal_wallis"
  md <- paste(sframe_plan_md(sframe_plan_blocks(ins)), collapse = "\n")
  expect_match(md, "or a group has fewer than 30 respondents", fixed = TRUE)
  ans <- sframe_registration_answers(ins, "osf")
  expect_match(paste(ans$answer, collapse = "\n"), "or a group has fewer than 30 respondents", fixed = TRUE)
})

test_that("the printed report and the checks table name the screening question", {
  d <- sframe_demo("first_survey", preview = FALSE)
  ins <- d$instrument
  k <- quality_block(ins)
  ins$analysis_plan[[k]]$options$exclude_answers <- list(attendee_type = "returning")
  qr <- sframe_plan_quality(d$responses, ins)
  n <- sum(d$responses$attendee_type == "returning")
  out <- paste(utils::capture.output(print(qr)), collapse = "\n")
  expect_match(out, "Screening answers:", fixed = TRUE)
  expect_match(out, sprintf("attendee_type        excluded %d", n), fixed = TRUE)
  tab <- surveyframe:::sframe_quality_checks_table(qr)
  row <- tab[tab$Type == "Screening answer", , drop = FALSE]
  expect_identical(nrow(row), 1L)
  expect_identical(row$Result, sprintf("%d excluded", n))
})

test_that("SurveyBuilder's quality options offer the straight-lining scope", {
  skip_if_not_installed("V8")
  ctx <- builder_context()
  keys <- ctx$eval("PLAN_OPTS.quality.map(function(f){return f.k;}).join(',')")
  expect_match(keys, "straightline_scope", fixed = TRUE)
  expect_identical(ctx$eval(paste0(
    "PLAN_OPTS.quality.filter(function(f){return f.k==='straightline_scope';})[0]",
    ".opts.map(function(o){return o[0];}).join(',')")), "scale,survey,both")
})

test_that("Drop from scale says the data are in and the drop is a deviation", {
  skip_if_not_installed("psych")
  d <- sframe_demo("likert_scale")
  res <- suppressWarnings(run_analysis_plan(d$responses, d$instrument))
  hit <- Filter(function(r) identical(r$block_id, "RQ2"), res)[[1]]
  flags <- surveyframe:::sframe_studio_result_flags(hit)
  p <- surveyframe:::sframe_studio_drop_proposal(d$instrument, flags)
  expect_match(p$start_label, surveyframe:::sframe_studio_drop_note, fixed = TRUE)
  expect_match(surveyframe:::sframe_studio_drop_note, "after the data", fixed = TRUE)
  expect_match(p$defaults$deviation_report, "after the responses were collected", fixed = TRUE)
  app <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(app, "sframe_studio_drop_note", fixed = TRUE)
})
