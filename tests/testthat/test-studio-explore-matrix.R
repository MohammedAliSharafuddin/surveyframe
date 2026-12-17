# tests/testthat/test-studio-explore-matrix.R
#
# Finding 86. Explore's Items view looked for a column named after the
# question, and a matrix question has none: its rows answer in
# <id>__<row> columns. So every matrix question showed "No data for this
# item", however many answers it had. A DEMATEL panel is a matrix survey, so
# its data could not be looked at in Explore.

test_that("the matrix counts read every row's column on the choice set", {
  demo <- sframe_demo("matrix_likert")
  item <- Filter(function(i) identical(i$type, "matrix"), demo$instrument$items)[[1]]
  cs <- Filter(function(c) identical(c$id, item$choice_set),
               demo$instrument$choices)[[1]]
  counts <- sframe_studio_matrix_counts(item, demo$responses, cs)
  expect_identical(unique(counts$row), as.character(item$matrix_items))
  expect_identical(nrow(counts), length(item$matrix_items) * length(cs$values))
  for (row in item$matrix_items) {
    col <- demo$responses[[paste0("session__", row)]]
    got <- counts$count[counts$row == row]
    expect_identical(sum(got), sum(as.character(col) %in% as.character(cs$values)),
                     info = row)
    expect_equal(sum(counts$percent[counts$row == row]), 100, info = row)
  }
  # No row column in the data: an empty table, not an error.
  expect_identical(nrow(sframe_studio_matrix_counts(item, data.frame(x = 1), cs)), 0L)
})

test_that("Explore's Items view shows a matrix question's answers", {
  demo <- sframe_demo("matrix_likert")
  studio_save_server(instrument = demo$instrument, responses = demo$responses,
                     screen = "explore", {
    session$setInputs(dashboard_view = "Items", dash_item_sel = "session")
    html <- as.character(output$studio_item_table$html %||% output$studio_item_table)
    expect_match(html, "Frequency counts by row", fixed = TRUE)
    expect_match(html, "Reading materials", fixed = TRUE)
    expect_false(grepl("No data for this item", html, fixed = TRUE))
    chart <- output$studio_item_chart
    expect_true(is.list(chart) && nzchar(chart$src %||% ""))
  })
})
