# tests/testthat/test-label-overlap.R
#
# A single long word has no space to wrap at, so 12 of them printed over each
# other along the x axis of a chart. Labels that do not fit side by side now
# turn to 90 degrees. Helpers in helper-label-boxes.R.

test_that("the words of a co-occurrence heat map do not overlap", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("tidytext")
  skip_on_cran()
  for (n in c(5, 12, 30)) {
    r <- label_cooccurrence(n)
    expect_clear_labels(function(palette) sframe_plot_cooccurrence(r, palette), paste(n, "words"))
    # The chart a user draws directly, at the narrowest size a report uses.
    b <- label_boxes(sframe_plot_cooccurrence(r, "print"), 6.5, 6.5)
    expect_identical(label_overlaps(b), character(0))
    # Every word is there: none is hidden to make room.
    expect_setequal(b$label[b$on_axis & b$turned], label_words[seq_len(n)])
  }
})

test_that("labels that fit side by side stay level", {
  skip_if_not_installed("ggplot2")
  draw <- function(values) sframe_plot_frequency(
    list(variable = "answer", table = data.frame(Value = values, Frequency = seq_along(values))))
  likert <- c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")
  for (values in list(c("Yes", "No"), likert, month.abb[1:8])) {
    for (report in names(label_reports)) {
      fig <- label_report_figure(draw(values), report)
      b <- label_boxes(fig$plot, fig$width, fig$height)
      expect_false(any(b$turned[b$on_axis]))
      expect_identical(label_overlaps(b), character(0))
    }
  }
  # Too wide for a 5 inch figure, the same labels lie level again at 10.
  p <- draw(label_words14[1:6])
  expect_true(sframe_x_turned(p))
  expect_false(sframe_x_turned(sframe_turn_x(p, 10)))
})

test_that("12 long words do not overlap on the other charts with wrapped labels", {
  skip_if_not_installed("ggplot2")
  skip_on_cran()
  w <- label_words14
  set.seed(3)
  d <- as.data.frame(matrix(sample(1:5, 40 * 12, TRUE), 40, 12))
  names(d) <- w
  tab <- as.data.frame(matrix(1:24, 12, 2, dimnames = list(w, c("Yes", "No"))))
  charts <- list(
    # Over 8 categories in 1 panel lie across, so 8 is the most it holds.
    frequency = function(palette) sframe_plot_frequency(
      list(variable = "word", table = data.frame(Value = w[1:8], Frequency = 1:8)), palette),
    `frequency by question` = function(palette) sframe_plot_frequency(list(
      variable = c("a", "b"), table = data.frame(Variable = rep(c("First question", "Second question"), each = 12),
                                                 Value = w, Frequency = rep(1:12, 2))), palette),
    crosstab = function(palette) sframe_plot_crosstab(list(table = tab, vars = c("word", "answer")), palette),
    reliability = function(palette) sframe_plot_reliability(structure(lapply(w, function(i)
      list(scale_id = i, label = i, alpha = 0.8, omega_t = 0.82)), class = "sframe_reliability_report"), palette),
    quality = function(palette) sframe_plot_quality(structure(list(straightline = lapply(1:12, function(i)
      list(scale_id = w[i], flag_rate = i / 50))), class = "sframe_quality_report"), palette),
    validity = function(palette) sframe_plot_validity(structure(list(reliability = data.frame(
      construct = w, composite_reliability = 0.8, AVE = 0.55)), class = "sframe_validity_report"), palette),
    missingness = function(palette) sframe_plot_missingness(structure(list(item_missing = data.frame(
      variable = w, missing_prop = (1:12) / 50)), class = "sframe_missing_data_report"), palette),
    `item chart` = function(palette) sframe_plot_item_chart(
      list(id = "word", type = "single_choice", label = "Which word?"), rep(w[1:8], 1:8), NULL, palette),
    descriptives = function(palette) sframe_plot_descriptives(sframe_descriptives_results(d, variables = w), d, palette)
  )
  # The palette changes colours alone, so both are drawn at 1 size.
  for (nm in names(charts)) {
    expect_clear_labels(charts[[nm]], nm, palettes = "web")
    expect_clear_labels(charts[[nm]], nm, "word", palettes = "print")
  }
})

test_that("a Word report gives a 30 word heat map the room it needs", {
  skip_if_not_slow()
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("tidytext")
  skip_if(!nzchar(Sys.which("quarto")), "Quarto is not installed")
  skip_on_cran()
  set.seed(1)
  d <- data.frame(respondent_id = 1:40, Q1 = vapply(1:40, function(i)
    paste(sample(label_words, 12), collapse = " "), ""),
    Q2 = rep(c("sun sea sand", "sea sun", "sand sun sea", "sea sand"), 10))
  plan <- function(id, item, n) list(id = id, research_question = paste("Which of", n, "words occur together?"),
                               family = "text", method = "co_occurrence", roles = list(item = item),
                               options = list(top_n = n))
  s <- sframe_instrument("Invented words", version = "1.0.0", components = list(
    sframe_item("Q1", "Which words matter?", type = "textarea"),
    sframe_item("Q2", "What do you like about the beach?", type = "textarea")),
    analysis_plan = list(plan("RQ1", "Q1", 30), plan("RQ2", "Q2", 3)))
  out <- tempfile(fileext = ".docx")
  suppressMessages(render_report(s, data = d, output_file = out, format = "docx", open = FALSE))
  dir <- tempfile("docx"); on.exit(unlink(c(out, dir), recursive = TRUE))
  utils::unzip(out, files = "word/document.xml", exdir = dir)
  xml <- paste(readLines(file.path(dir, "word", "document.xml"), warn = FALSE), collapse = "")
  size <- regmatches(xml, gregexpr('<wp:extent cx="[0-9]+" cy="[0-9]+"', xml))[[1]]
  inches <- t(vapply(regmatches(size, gregexpr("[0-9]+", size)), as.numeric, numeric(2))) / 914400
  # In plan order: the map of 30 words grows, the map of 3 keeps Word's figure
  # of 5 by 4. On a Mac that figure stands in the Word file at 6.3 by 5, since
  # the PNG gives its size differently there, so the test reads its shape.
  expect_equal(nrow(inches), 2)
  expect_equal(inches[1, 1], 6.2, tolerance = 0.02)
  expect_gt(inches[1, 2], 6)
  expect_equal(inches[2, 2] / inches[2, 1], 4 / 5, tolerance = 0.02)
  expect_lt(inches[2, 2], inches[1, 2] - 1)
})

test_that("12 long words do not overlap on a correlation, interaction or repeated measures chart", {
  skip_if_not_installed("ggplot2")
  skip_on_cran()
  w <- label_words14
  set.seed(3)
  d <- as.data.frame(matrix(sample(1:5, 40 * 12, TRUE), 40, 12))
  names(d) <- w
  cells <- data.frame(word = rep(w, each = 8), group = rep(c("Guest", "Staff"), 48),
                      score = rep(1:4, 24) + rep(1:12, each = 8) / 6)
  charts <- list(
    `correlation matrix` = function(palette) sframe_plot_correlation_matrix(d, w, palette = palette),
    `repeated measures` = function(palette) sframe_plot_repeated_measures(
      list(test = "repeated_anova", vars = w), d, palette),
    interaction = function(palette) sframe_plot_interaction(
      list(test = "anova_two", vars = c("word", "group", "score")), cells, palette)
  )
  for (nm in names(charts)) {
    expect_clear_labels(charts[[nm]], nm, palettes = "web")
    expect_clear_labels(charts[[nm]], nm, "word", palettes = "print")
  }
})
