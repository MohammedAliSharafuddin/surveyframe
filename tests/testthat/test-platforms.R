# tests/testthat/test-platforms.R
#
# REDCap and LimeSurvey questionnaire files written and read back, and the
# 3 platforms' response exports read against the instrument. These files
# are checked by surveyframe's own readers. No test imports them into a
# running REDCap, LimeSurvey or Kobo.

platform_instrument <- function() {
  read_sframe(system.file("extdata", "surveyframe_input_types_demo.sframe", package = "surveyframe"))
}

item_sig <- function(ins) {
  vapply(ins$items, function(i) paste(i$id, i$type, i$label, i$choice_set %||% "",
                                      paste(i$matrix_items, collapse = "|"), isTRUE(i$required)), "")
}
set_sig <- function(ins) {
  vapply(ins$choices, function(s) paste(s$id, paste(s$values, collapse = ","),
                                        paste(s$labels, collapse = ",")), "")
}

test_that("an instrument written for REDCap reads back with its items, codes and labels", {
  ins <- platform_instrument()
  f <- tempfile(fileext = ".csv")
  gaps <- suppressMessages(export_redcap(ins, f))
  expect_setequal(gaps$item_id[gaps$item_id != "(instrument)"],
                  c("value_slider", "feature_ranking", "feature_pairs",
                    "feature_points", "feature_influence", "overall_rating"))
  # The instrument's parts no platform file holds are listed too.
  expect_true(all(c("analysis_plan", "models", "checks", "study") %in%
                    gaps$type[gaps$item_id == "(instrument)"]))
  back <- suppressMessages(read_redcap_dictionary(f))
  expect_s3_class(validate_sframe(back), "sframe_validation")
  left_out <- gaps$item_id[gaps$result == "left out"]
  kept <- item_sig(ins)[!vapply(ins$items, function(i) i$id %in% left_out, logical(1))]
  expect_setequal(item_sig(back), kept)
  used <- unique(vapply(back$items, function(i) i$choice_set %||% "", ""))
  expect_true(all(set_sig(back) %in% set_sig(ins)))
  expect_setequal(vapply(back$choices, function(s) s$id, ""), setdiff(used, ""))
  expect_identical(back$meta$title, ins$meta$title)
})

test_that("an instrument written for LimeSurvey reads back with its items, codes and labels", {
  skip_if_not_installed("xml2")
  ins <- platform_instrument()
  f <- tempfile(fileext = ".lss")
  gaps <- suppressMessages(export_limesurvey(ins, f))
  expect_false("feature_ranking" %in% gaps$item_id)
  back <- suppressMessages(read_limesurvey(f))
  expect_s3_class(validate_sframe(back), "sframe_validation")
  left_out <- gaps$item_id[gaps$result == "left out"]
  kept <- item_sig(ins)[!vapply(ins$items, function(i) i$id %in% left_out, logical(1))]
  expect_setequal(item_sig(back), kept)
  expect_setequal(set_sig(back), set_sig(ins))
  # The file is well formed XML with the tables LimeSurvey reads.
  doc <- xml2::read_xml(f)
  for (t in c("questions", "subquestions", "answers", "groups", "question_l10ns", "surveys")) {
    expect_length(xml2::xml_find_all(doc, paste0("/document/", t)), 1L)
  }
})

test_that("codes a platform cannot hold are renamed and named back on reading", {
  ins <- sframe_instrument("Codes", components = list(
    sframe_choice_set("visit", c("first_time", "repeat-visit"), c("First time", "Repeat visit")),
    sframe_item("visit_kind", "Have you visited before?", "single_choice", choice_set = "visit")))
  f1 <- tempfile(fileext = ".csv"); f2 <- tempfile(fileext = ".lss")
  suppressMessages(export_redcap(ins, f1))
  suppressMessages(export_limesurvey(ins, f2))
  dd <- utils::read.csv(f1, check.names = FALSE)
  expect_match(dd[[6]][2], "^1, First time \\| 2, Repeat visit$")
  expect_identical(suppressMessages(read_redcap_dictionary(f1))$choices[[1]]$values, c("first_time", "repeat-visit"))
  skip_if_not_installed("xml2")
  expect_identical(suppressMessages(read_limesurvey(f2))$choices[[1]]$values, c("first_time", "repeat-visit"))
})

test_that("a branching rule reaches both platforms and comes back", {
  ins <- sframe_instrument("Branch", components = list(
    sframe_choice_set("yn", c("yes", "no"), c("Yes", "No")),
    sframe_item("used", "Have you used it?", "single_choice", choice_set = "yn"),
    sframe_item("why", "Why?", "text"),
    sframe_branch("why", "used", "==", "yes")))
  f1 <- tempfile(fileext = ".csv")
  suppressMessages(export_redcap(ins, f1))
  dd <- utils::read.csv(f1, check.names = FALSE)
  expect_identical(dd[[12]][dd[[1]] == "why"], "[used] = 'yes'")
  b <- suppressMessages(read_redcap_dictionary(f1))$branching[[1]]
  expect_identical(c(b$item_id, b$depends_on, b$operator, b$value), c("why", "used", "==", "yes"))
  skip_if_not_installed("xml2")
  f2 <- tempfile(fileext = ".lss")
  suppressMessages(export_limesurvey(ins, f2))
  b2 <- suppressMessages(read_limesurvey(f2))$branching[[1]]
  expect_identical(c(b2$item_id, b2$depends_on, b2$operator, b2$value), c("why", "used", "==", "yes"))
})

test_that("a REDCap dictionary made in REDCap reads, and its unsupported fields are listed", {
  f <- tempfile(fileext = ".csv")
  heads <- c("Variable / Field Name", "Form Name", "Section Header", "Field Type", "Field Label",
             "Choices, Calculations, OR Slider Labels", "Field Note",
             "Text Validation Type OR Show Slider Number", "Text Validation Min",
             "Text Validation Max", "Identifier?", "Branching Logic (Show field only if...)",
             "Required Field?", "Custom Alignment", "Question Number (surveys only)",
             "Matrix Group Name", "Matrix Ranking?", "Field Annotation")
  dd <- rbind(
    c("record_id", "intake", "", "text", "Record ID", rep("", 13)),
    c("age", "intake", "About you", "text", "Age", "", "", "integer", "18", "99", "", "", "y", "", "", "", "", ""),
    c("smoker", "intake", "", "yesno", "Do you smoke?", rep("", 13)),
    c("q1", "intake", "", "radio", "Service was good", "1, Disagree | 2, Agree", rep("", 9), "svc", "", ""),
    c("q2", "intake", "", "radio", "Staff were kind", "1, Disagree | 2, Agree", rep("", 9), "svc", "", ""),
    c("bmi", "intake", "", "calc", "BMI", "[weight]/[height]^2", rep("", 12)))
  utils::write.csv(stats::setNames(as.data.frame(dd), heads), f, row.names = FALSE)
  ins <- suppressMessages(read_redcap_dictionary(f))
  types <- vapply(ins$items, function(i) i$type, "")
  expect_identical(unname(types), c("section_break", "numeric", "single_choice", "matrix"))
  expect_identical(ins$items[[4]]$matrix_items, c("Service was good", "Staff were kind"))
  rep <- attr(ins, "sframe_platform_report")
  expect_identical(rep$item_id, "bmi")
  expect_message(read_redcap_dictionary(f), "BMI|bmi")
})

platform_answers <- function() {
  data.frame(visit_type = c("first", "repeat"), digital_ease = c(4L, 2L),
             stringsAsFactors = FALSE)
}

test_that("REDCap, LimeSurvey and Kobo exports read to the instrument's columns", {
  ins <- sframe_instrument("Small", components = list(
    sframe_choice_set("kind", c("first_time", "again"), c("First time", "Again")),
    sframe_choice_set("ch", c(1L, 2L, 3L), c("Web", "Friend", "Ad")),
    sframe_choice_set("agree", 1:3, c("Low", "Mid", "High")),
    sframe_item("visit_kind", "Visited before?", "single_choice", choice_set = "kind"),
    sframe_item("channels", "Where did you hear?", "multiple_choice", choice_set = "ch"),
    sframe_item("service", "Rate", "matrix", choice_set = "agree", matrix_items = c("Food", "Staff")),
    sframe_item("nights", "Nights", "numeric")))
  want <- function(r) {
    expect_identical(as.character(r$visit_kind), c("first_time", "again"))
    expect_identical(as.numeric(r$channels__1), c(1, 0))
    expect_identical(as.numeric(r$channels__3), c(1, 1))
    expect_identical(as.numeric(r$service__Food), c(3, 1))
    expect_identical(as.numeric(r$service__Staff), c(2, 2))
    expect_identical(as.numeric(r$nights), c(2, 7))
  }
  rc <- data.frame(record_id = c("1", "2"), visit_kind = c("first_time", "again"),
                   channels___1 = c("1", "0"), channels___2 = c("0", "0"), channels___3 = c("1", "1"),
                   service_food = c("3", "1"), service_staff = c("2", "2"), nights = c("2", "7"),
                   my_first_instrument_complete = c("2", "2"), check.names = FALSE)
  want(suppressWarnings(read_platform_responses(rc, ins, "redcap")))
  ls <- data.frame(id = c("1", "2"), submitdate = c("2027-01-01 10:00:00", "2027-01-02 11:00:00"),
                   visitkind = c("A1", "A2"), `channels[SQ1]` = c("Y", ""), `channels[SQ2]` = c("", ""),
                   `channels[SQ3]` = c("Y", "Y"), `service[SQ001]` = c("3", "1"), `service[SQ002]` = c("2", "2"),
                   nights = c("2", "7"), check.names = FALSE)
  want(suppressWarnings(read_platform_responses(ls, ins, "limesurvey")))
  kb <- data.frame(start = c("2027-01-01T10:00", "2027-01-02T11:00"), `_uuid` = c("a", "b"),
                   `grp/visit_kind` = c("first_time", "again"), `grp/channels` = c("1 3", "3"),
                   `service__Food` = c("3", "1"), `service__Staff` = c("2", "2"), `grp/nights` = c("2", "7"),
                   check.names = FALSE)
  want(suppressWarnings(read_platform_responses(kb, ins, "kobo")))
})

test_that("a LimeSurvey ranking becomes the rank of each option", {
  ins <- sframe_instrument("Rank", components = list(
    sframe_choice_set("f", c("price", "place", "staff"), c("Price", "Place", "Staff")),
    sframe_item("prio", "Rank these", "ranking", choice_set = "f")))
  ls <- data.frame(id = "1", `prio[1]` = "staff", `prio[2]` = "price", `prio[3]` = "place", check.names = FALSE)
  r <- suppressWarnings(read_platform_responses(ls, ins, "limesurvey"))
  expect_identical(as.numeric(c(r$prio__price, r$prio__place, r$prio__staff)), c(2, 3, 1))
})
