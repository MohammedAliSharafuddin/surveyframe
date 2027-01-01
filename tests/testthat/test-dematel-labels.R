# tests/testthat/test-dematel-labels.R
#
# The factor names of a DEMATEL map printed over each other and over the
# arrows where the factors scored close together. Helpers in
# helper-label-boxes.R.

test_that("the factors of a DEMATEL map do not overlap", {
  skip_if_not_installed("ggplot2")
  skip_on_cran()
  for (n in c(4, 10, 15)) {
    r <- label_dematel(n)
    expect_clear_labels(function(palette) sframe_plot_dematel_influence(r, palette), paste(n, "factors"))
  }
  # The key names every factor, and every code stands on the map once.
  p <- sframe_plot_dematel_influence(r)
  key <- gsub("\n", " ", sframe_plot_labs(p)$caption, fixed = TRUE)
  for (i in seq_along(label_factors)) {
    expect_true(grepl(paste0("C", i, " = ", label_factors[i]), key, fixed = TRUE))
  }
  b <- label_boxes(p, 7.2, 5.5)
  expect_true(all(paste0("C", 1:15) %in% b$label))
  expect_false(anyDuplicated(b$label[grepl("^C[0-9]+$", b$label)]) > 0)
})

test_that("a DEMATEL map keeps names that are clear and needs no key", {
  skip_if_not_installed("ggplot2")
  r <- list(test = "dematel", criteria = c("Cost", "Speed", "Trust"), prominence = c(1, 3, 5),
            relation = c(1, -1, 0.5), role = c("cause", "effect", "cause"))
  p <- sframe_plot_dematel_influence(r)
  expect_null(sframe_plot_labs(p)$caption)
  expect_true(all(r$criteria %in% label_boxes(p, 5, 4)$label))
})

test_that("DEMATEL codes come from the names, or are numbered", {
  own <- sframe_dematel_codes(c("C1 Cost", "C2: Speed", "c3. Trust"))
  expect_identical(own$code, c("C1", "C2", "c3"))
  expect_identical(own$name, c("Cost", "Speed", "Trust"))
  expect_identical(sframe_dematel_codes(c("Cost", "Speed"))$code, c("C1", "C2"))
  # A name that holds a code among names without one is never given another's.
  expect_identical(sframe_dematel_codes(c("C2 Cost", "Speed"))$code, c("F1", "F2"))
  # The same code twice tells nothing apart.
  expect_identical(sframe_dematel_codes(c("A1 Cost", "A1 Speed"))$code, c("C1", "C2"))
  # A word that ends in a number is a name.
  expect_identical(sframe_dematel_codes(c("Phase1 cost", "Phase2 cost"))$code, c("C1", "C2"))
})
