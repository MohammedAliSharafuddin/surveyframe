# tests/testthat/test-read-responses-qualtrics.R
#
# A Qualtrics CSV export puts 2 rows under the column names: the question
# text, then an ImportId code for each column. read_responses() read both
# as respondents, and its standard columns such as StartDate and
# ResponseId failed the strict column check.

qualtrics_instrument <- function() {
  sframe_instrument(
    "Qualtrics",
    components = list(
      sframe_choice_set("agree", 1:5, c("SD", "D", "N", "A", "SA")),
      sframe_item("q1", "I like it", type = "likert", choice_set = "agree"),
      sframe_item("age", "Age", type = "numeric")
    )
  )
}

qualtrics_csv <- function(rows = list(c("4", "31"), c("5", "42"))) {
  path <- tempfile(fileext = ".csv")
  lines <- c(
    "StartDate,EndDate,Status,Progress,Duration (in seconds),Finished,RecordedDate,ResponseId,DistributionChannel,UserLanguage,q1,age",
    "Start Date,End Date,Response Type,Progress,Duration (in seconds),Finished,Recorded Date,Response ID,Distribution Channel,User Language,I like it,Age",
    paste0('"{""ImportId"":""startDate"",""timeZone"":""America/Denver""}","{""ImportId"":""endDate"",""timeZone"":""America/Denver""}",',
           '"{""ImportId"":""status""}","{""ImportId"":""progress""}","{""ImportId"":""duration""}","{""ImportId"":""finished""}",',
           '"{""ImportId"":""recordedDate"",""timeZone"":""America/Denver""}","{""ImportId"":""_recordId""}",',
           '"{""ImportId"":""distributionChannel""}","{""ImportId"":""userLanguage""}","{""ImportId"":""QID1""}","{""ImportId"":""QID2_TEXT""}"'),
    vapply(seq_along(rows), function(k) paste0(
      "2026-12-01 10:0", k, ":00,2026-12-01 10:1", k, ":00,IP Address,100,600,1,2026-12-01 10:1", k,
      ":00,R_", k, ",anonymous,EN,", paste(rows[[k]], collapse = ",")), "")
  )
  writeLines(lines, path)
  path
}

test_that("a Qualtrics CSV reads its respondents and drops the 2 header rows", {
  i <- qualtrics_instrument()
  expect_message(d <- read_responses(qualtrics_csv(), i, respondent_id = "ResponseId"),
                 "Qualtrics")
  expect_equal(nrow(d), 2L)
  expect_equal(d$ResponseId, c("R_1", "R_2"))
  expect_equal(d$q1, c(4, 5))
  expect_equal(d$age, c(31, 42))
  expect_equal(NROW(attr(d, "sframe_problems")), 0L)
})

test_that("Qualtrics's own columns count as declared in a strict read", {
  i <- qualtrics_instrument()
  d <- suppressMessages(read_responses(qualtrics_csv(), i, strict = TRUE))
  expect_true(all(c("StartDate", "Duration (in seconds)", "UserLanguage") %in% names(d)))
})

test_that("a Qualtrics export read by another package first is handled too", {
  i <- qualtrics_instrument()
  raw <- utils::read.csv(qualtrics_csv(), check.names = FALSE, colClasses = "character")
  d <- suppressMessages(read_responses(raw, i, respondent_id = "ResponseId"))
  expect_equal(nrow(d), 2L)
  expect_equal(d$q1, c(4, 5))
})

test_that("a file whose second row only mentions ImportId keeps every row", {
  i <- qualtrics_instrument()
  d <- read_responses(data.frame(q1 = c("4", "5", "3"), age = c("30", "31", "32")), i)
  expect_equal(nrow(d), 3L)
})
