# tests/testthat/test-platform-rules.R

# Each check reads the exported file's own text, since a read-back test
# passes when the writer and the reader share a mistake. The instrument is
# made up for the test.

rules_instrument <- function(extra = list()) {
  sframe_instrument("Rules test", components = c(list(
    sframe_choice_set("visit", c("first_time", "repeat-visit"), c("First time", "Repeat visit")),
    sframe_choice_set("feat", c("a", "b", "c"), c("A", "B", "C")),
    sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA")),
    sframe_item("visit_type", "Visit?", "single_choice", choice_set = "visit"),
    sframe_item("why_back", "Why come back?", "text"),
    sframe_item("src", "Features used", "multiple_choice", choice_set = "feat"),
    sframe_item("about_b", "About B", "text"),
    sframe_item("not_b", "Without B", "text"),
    sframe_item("spend", "Amount spent", "numeric"),
    sframe_item("nights", "Nights", "numeric", slider_step = 1, slider_min = 0),
    sframe_item("sec2", "Part 2", "section_break"),
    sframe_item("note2", "A note", "text_block"),
    sframe_item("svc", "Service", "matrix", choice_set = "ag5", matrix_items = c("Food", "Rooms")),
    sframe_item("svc_food", "Food overall", "likert", choice_set = "ag5"),
    sframe_item("low_svc", "What went wrong?", "text"),
    sframe_item("both", "Both rules", "text"),
    sframe_item("q1", "Q1", "likert", choice_set = "ag5", scale_id = "sat"),
    sframe_item("q2", "Q2", "likert", choice_set = "ag5", scale_id = "sat"),
    sframe_scale("sat", "Satisfaction total", c("q1", "q2"), method = "sum", min_valid = 2),
    sframe_branch("why_back", "visit_type", "==", "repeat-visit"),
    sframe_branch("about_b", "src", "==", "b"),
    sframe_branch("not_b", "src", "!=", "b"),
    sframe_branch("sec2", "visit_type", "==", "first_time"),
    sframe_branch("note2", "visit_type", "==", "first_time"),
    sframe_branch("low_svc", "svc", "<=", "2"),
    sframe_branch("both", "q1", "==", "2"),
    sframe_branch("both", "q2", "==", "2")), extra))
}

rc_export <- function(ins) {
  f <- tempfile(fileext = ".csv")
  gaps <- suppressMessages(export_redcap(ins, f))
  dd <- utils::read.csv(f, colClasses = "character", check.names = FALSE)
  list(path = f, gaps = gaps, dd = dd,
       logic = stats::setNames(dd[[12]], dd[[1]]),
       valid = stats::setNames(dd[[8]], dd[[1]]))
}

ls_export <- function(ins) {
  skip_if_not_installed("xml2")
  g <- tempfile(fileext = ".lss")
  gaps <- suppressMessages(export_limesurvey(ins, g))
  x <- xml2::read_xml(g)
  q <- xml2::xml_find_all(x, "/document/questions/rows/row")
  val <- function(r, f) xml2::xml_text(xml2::xml_find_first(r, f))
  list(path = g, gaps = gaps, xml = x,
       relevance = stats::setNames(vapply(q, val, "", f = "relevance"), vapply(q, val, "", f = "title")))
}

rule_key <- function(b) sort(unname(vapply(b, function(r) paste(r$item_id, r$depends_on, r$operator,
  paste(sframe_branch_in_values(r$value), collapse = ","), r$action), "")))

test_that("1. a rule on a renamed choice uses the platform's code, and reads back as the value", {
  ins <- rules_instrument()
  rc <- rc_export(ins)
  expect_identical(rc$logic[["why_back"]], "[visit_type] = 2")
  ls <- ls_export(ins)
  expect_identical(ls$relevance[["whyback"]], "visittype == \"A2\"")
  back_rc <- suppressMessages(read_redcap_dictionary(rc$path))
  back_ls <- suppressMessages(read_limesurvey(ls$path))
  for (b in list(back_rc$branching, back_ls$branching)) {
    r <- Filter(function(x) x$item_id == "why_back", b)[[1]]
    expect_identical(as.character(r$value), "repeat-visit")
  }
})

test_that("2. a rule on a multiple-choice item reads 1 option", {
  ins <- rules_instrument()
  rc <- rc_export(ins)
  expect_identical(rc$logic[["about_b"]], "[src(b)] = '1'")
  expect_identical(rc$logic[["not_b"]], "([src(b)] = '0' and ([src(a)] = '1' or [src(b)] = '1' or [src(c)] = '1'))")
  ls <- ls_export(ins)
  expect_identical(ls$relevance[["aboutb"]], "src_SQb == \"Y\"")
  expect_identical(ls$relevance[["notb"]], "(src_SQb == \"\" and (src_SQa == \"Y\" or src_SQb == \"Y\" or src_SQc == \"Y\"))")
  want <- c("about_b src == b show", "not_b src != b show")
  expect_true(all(want %in% rule_key(suppressMessages(read_redcap_dictionary(rc$path))$branching)))
  expect_true(all(want %in% rule_key(suppressMessages(read_limesurvey(ls$path))$branching)))
})

test_that("3. a numeric item takes decimals in REDCap unless it declares whole numbers", {
  rc <- rc_export(rules_instrument())
  expect_identical(rc$valid[["spend"]], "number")
  expect_identical(rc$valid[["nights"]], "integer")
  ls <- ls_export(rules_instrument())
  attrs <- xml2::xml_text(xml2::xml_find_all(ls$xml, "/document/question_attributes/rows/row/attribute"))
  expect_identical(sum(attrs == "num_value_int_only"), 1L)
})

test_that("4. a rule on a section break is listed, on a text block carried, on a matrix read per row", {
  ins <- rules_instrument()
  rc <- rc_export(ins)
  expect_true(any(rc$gaps$item_id == "sec2" & rc$gaps$type == "branching"))
  expect_identical(rc$logic[["note2"]], "[visit_type] = 1")
  expect_identical(rc$logic[["low_svc"]], "(([svc_food] <= 2 and [svc_food] <> '') or ([svc_rooms] <= 2 and [svc_rooms] <> ''))")
  ls <- ls_export(ins)
  expect_true(any(ls$gaps$item_id == "sec2" & ls$gaps$type == "branching"))
  expect_identical(ls$relevance[["note2"]], "visittype == \"A1\"")
  expect_identical(ls$relevance[["lowsvc"]], "((svc_SQ001 <= 2 and !is_empty(svc_SQ001)) or (svc_SQ002 <= 2 and !is_empty(svc_SQ002)))")
  expect_true("low_svc svc <= 2 show" %in% rule_key(suppressMessages(read_redcap_dictionary(rc$path))$branching))
  expect_true("low_svc svc <= 2 show" %in% rule_key(suppressMessages(read_limesurvey(ls$path))$branching))
})

test_that("5. REDCap names are unique across the file, and responses read with the same names", {
  ins <- rules_instrument()
  rc <- rc_export(ins)
  expect_false(anyDuplicated(rc$dd[[1]]) > 0)
  expect_identical(rc$dd[[1]][rc$dd[[16]] == "svc"], c("svc_food", "svc_rooms"))
  expect_true("svc_food_2" %in% rc$dd[[1]])
  resp <- data.frame(record_id = c("1", "2"), svc_food = c("4", "5"), svc_rooms = c("3", "2"),
                     svc_food_2 = c("1", "2"), stringsAsFactors = FALSE)
  got <- suppressMessages(suppressWarnings(read_platform_responses(resp, ins, "redcap")))
  expect_identical(as.character(got[["svc__Food"]]), c("4", "5"))
  expect_identical(as.character(got[["svc_food"]]), c("1", "2"))
})

test_that("6. 2 rules on 1 item are written joined by and, and read back as 2 rules", {
  ins <- rules_instrument()
  rc <- rc_export(ins)
  expect_identical(rc$logic[["both"]], "[q1] = 2 and [q2] = 2")
  ls <- ls_export(ins)
  expect_identical(ls$relevance[["both"]], "q1 == 2 and q2 == 2")
  want <- c("both q1 == 2 show", "both q2 == 2 show")
  expect_true(all(want %in% rule_key(suppressMessages(read_redcap_dictionary(rc$path))$branching)))
  expect_true(all(want %in% rule_key(suppressMessages(read_limesurvey(ls$path))$branching)))
  # A condition the reader cannot read is reported, never merged into another.
  f <- rc$path
  dd <- rc$dd
  dd[[12]][dd[[1]] == "both"] <- "[q1] = 2 and datediff([q2], 'today', 'd') > 3"
  utils::write.csv(dd, f, row.names = FALSE, na = "")
  back <- suppressMessages(read_redcap_dictionary(f))
  expect_true("both q1 == 2 show" %in% rule_key(back$branching))
  rep <- attr(back, "sframe_platform_report")
  expect_true(any(rep$item_id == "both" & grepl("datediff", rep$reason)))
})

test_that("7. a scale keeps its scoring method, minimum valid count and label", {
  ins <- rules_instrument()
  rc <- rc_export(ins)
  expect_match(rc$dd[[18]][1], "sf:scale_1=sat%09Satisfaction%20total%09sum%092%09q1%2Cq2")
  ls <- ls_export(ins)
  desc <- xml2::xml_text(xml2::xml_find_first(ls$xml, "//surveyls_description"))
  expect_match(desc, "sf:scale_1=sat%09Satisfaction%20total%09sum%092", fixed = TRUE)
  for (back in list(suppressMessages(read_redcap_dictionary(rc$path)),
                    suppressMessages(read_limesurvey(ls$path)))) {
    sc <- back$scales[[1]]
    expect_identical(sc$method, "sum")
    expect_equal(sc$min_valid, 2)
    expect_identical(sc$label, "Satisfaction total")
  }
  # A dictionary made without those tokens says the scale was rebuilt.
  dd <- rc$dd
  dd[[18]][1] <- ""
  f <- tempfile(fileext = ".csv")
  utils::write.csv(dd, f, row.names = FALSE, na = "")
  back <- suppressMessages(read_redcap_dictionary(f))
  rep <- attr(back, "sframe_platform_report")
  expect_true(any(rep$item_id == "sat" & rep$type == "scale"))
})

test_that("the gap report names every rule and part the file leaves out", {
  ins <- rules_instrument()
  rc <- rc_export(ins)
  expect_identical(sum(rc$gaps$type == "branching"), 1L)
  expect_false(any(rc$gaps$item_id == "(instrument)" & rc$gaps$type == "models"))
})

test_that("8. a show rule needs an answer, as on the survey page", {
  # On the page a show rule is false while its source is unanswered, so the
  # follow-up stays hidden. Written as "[one] <> 2", "[num] <= 5" or "option
  # not ticked", the platform rule was true on a blank answer.
  ins <- rules_instrument(list(
    sframe_item("other_visit", "Other visit", "text"),
    sframe_item("low_spend", "Low spend", "text"),
    sframe_item("arr", "Arrival", "date"),
    sframe_item("early", "Early arrival", "text"),
    sframe_branch("other_visit", "visit_type", "!=", "first_time"),
    sframe_branch("low_spend", "spend", "<", "50"),
    sframe_branch("early", "arr", "<", "2026-06-01")))
  rc <- rc_export(ins)
  expect_identical(rc$logic[["other_visit"]], "([visit_type] <> 1 and [visit_type] <> '')")
  expect_identical(rc$logic[["low_spend"]], "([spend] < 50 and [spend] <> '')")
  expect_identical(rc$logic[["early"]], "([arr] < '2026-06-01' and [arr] <> '')")
  # A show rule with == or > is false on a blank answer already.
  expect_identical(rc$logic[["why_back"]], "[visit_type] = 2")
  ls <- ls_export(ins)
  expect_identical(ls$relevance[["othervisit"]], "(visittype != \"A1\" and !is_empty(visittype))")
  expect_identical(ls$relevance[["lowspend"]], "(spend < 50 and !is_empty(spend))")
  expect_identical(ls$relevance[["early"]], "(arr < \"2026-06-01\" and !is_empty(arr))")
  # Both readers give back the rules as declared.
  want <- rule_key(ins$branching)
  expect_identical(rule_key(Filter(function(r) r$item_id != "sec2", suppressMessages(read_redcap_dictionary(rc$path))$branching)),
                   want[!grepl("^sec2 ", want)])
  expect_identical(rule_key(Filter(function(r) r$item_id != "sec2", suppressMessages(read_limesurvey(ls$path))$branching)),
                   want[!grepl("^sec2 ", want)])
  # A hide rule is unchanged: it hides only once the source is answered.
  ins2 <- rules_instrument(list(sframe_item("h", "H", "text"),
                                sframe_branch("h", "spend", "<", "50", action = "hide")))
  expect_identical(rc_export(ins2)$logic[["h"]], "([spend] >= 50 or [spend] = '')")
})
