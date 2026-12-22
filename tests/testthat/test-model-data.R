# tests/testthat/test-model-data.R

# The fitting data contract: every fit reads its data through
# sframe_model_data(), so the indicator columns, their coding, the missing
# data rule and the identification guards are tested here, on their own,
# before any estimator runs. The data are simulated.

md_instrument <- function() {
  ag5 <- sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA"))
  ag5dk <- sframe_choice_set("ag5dk", c(1:5, 99), c("SD", "D", "N", "A", "SA", "Do not know"))
  picks <- sframe_choice_set("picks", c("a", "b", "c"), c("A", "B", "C"))
  sframe_instrument(
    "Model data test (simulated)",
    components = list(
      ag5, ag5dk, picks,
      sframe_item("q1", "Q1", type = "likert", choice_set = "ag5"),
      sframe_item("q2", "Q2", type = "likert", choice_set = "ag5"),
      sframe_item("q3", "Q3", type = "likert", choice_set = "ag5dk"),
      sframe_item("q4r", "Q4 (reversed)", type = "likert", choice_set = "ag5", reverse = TRUE),
      sframe_item("mx", "Matrix", type = "matrix", choice_set = "ag5",
                  matrix_items = c("Row one", "r2", "r3")),
      sframe_item("rk", "Rank", type = "ranking", choice_set = "picks"),
      sframe_item("mc", "Pick", type = "multiple_choice", choice_set = "picks"),
      sframe_item("note", "Note", type = "text"),
      sframe_scale("sc", "Scale", items = c("q1", "q2", "q3"))
    )
  )
}

md_responses <- function(n = 120, seed = 42) {
  set.seed(seed)
  f1 <- stats::rnorm(n)
  f2 <- 0.4 * f1 + stats::rnorm(n, sd = 0.9)
  likert <- function(f) pmin(5, pmax(1, round(3 + f + stats::rnorm(n, sd = 0.7))))
  d <- data.frame(
    respondent_id = sprintf("r%03d", seq_len(n)),
    q1 = likert(f1), q2 = likert(f1), q3 = likert(f1),
    q4r = 6 - likert(f1),
    `mx__Row one` = likert(f2), mx__r2 = likert(f2), mx__r3 = likert(f2),
    rk__a = sample(1:3, n, TRUE), rk__b = sample(1:3, n, TRUE), rk__c = sample(1:3, n, TRUE),
    mc__a = rbinom(n, 1, 0.5), mc__b = rbinom(n, 1, 0.5), mc__c = rbinom(n, 1, 0.5),
    note = "text",
    check.names = FALSE, stringsAsFactors = FALSE
  )
  d
}

md_model <- function(f1 = c("q1", "q2", "q3", "q4r"), f2 = "mx", type = "cfa",
                     mode2 = "reflective") {
  sframe_model_spec("m", type = type,
    constructs = list(sframe_construct("f1", items = f1),
                      sframe_construct("f2", items = f2, mode = mode2)),
    paths = if (type == "cfa") list() else list(sframe_path("f1", "f2")))
}

test_that("a matrix item stands for its rows, under names lavaan accepts", {
  md <- sframe_model_data(md_instrument(), md_responses(), md_model())
  expect_s3_class(md, "sframe_model_data")
  expect_identical(md$columns$column[md$columns$construct == "f2"],
                   c("mx__Row one", "mx__r2", "mx__r3"))
  expect_identical(md$indicators$f2, c("mx__Row_one", "mx__r2", "mx__r3"))
  expect_true(all(grepl("^[A-Za-z][A-Za-z0-9_]*$", names(md$data))))
  # A row column named on its own is an indicator too.
  md2 <- sframe_model_data(md_instrument(), md_responses(),
                           md_model(f2 = c("mx__r2", "mx__r3")))
  expect_identical(md2$indicators$f2, c("mx__r2", "mx__r3"))
})

test_that("ranking, multiple-choice, text and scale indicators are refused with the reason", {
  ins <- md_instrument(); d <- md_responses()
  expect_error(sframe_model_data(ins, d, md_model(f2 = c("rk", "q1"))),
               "ranks", class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, md_model(f2 = c("mc__a", "mc__b"))),
               "0 or 1 choices", class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, md_model(f2 = c("note", "q1"))),
               "1 number on a scale", class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, md_model(f2 = c("sc", "q1"))),
               "which is a scale", class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, md_model(f2 = c("zz", "q1"))),
               "no item", class = "sframe_validation_error")
})

test_that("a reverse-coded item is reversed on its declared bounds", {
  ins <- md_instrument(); d <- md_responses()
  md <- sframe_model_data(ins, d, md_model())
  expect_identical(md$reversed, "q4r")
  expect_equal(md$data$q4r, 6 - d$q4r)
  expect_true(stats::cor(md$data$q4r, md$data$q1) > 0)
  expect_true(stats::cor(d$q4r, d$q1) < 0)
})

test_that("character codes are read as numbers and codes outside the scoring run are missing", {
  ins <- md_instrument(); d <- md_responses()
  d$q1 <- as.character(d$q1)
  d$q3[1:3] <- 99
  expect_message(sframe_model_data(ins, d, md_model(), missing = "fiml"), "Construct 'f1'")
  md <- suppressMessages(sframe_model_data(ins, d, md_model(), missing = "fiml"))
  expect_type(md$data$q1, "double")
  expect_true(all(is.na(md$data$q3[1:3])))
  expect_equal(md$missing_share[["q3"]], 3 / 120)
})

test_that("listwise reports rows used and notes a large drop", {
  ins <- md_instrument(); d <- md_responses()
  d$q1[1:20] <- NA
  md <- sframe_model_data(ins, d, md_model())
  expect_identical(md$n_total, 120L)
  expect_identical(md$n_used, 100L)
  expect_true(any(grepl("dropped 20 of 120 rows", md$notes)))
  fi <- sframe_model_data(ins, d, md_model(), missing = "fiml")
  expect_identical(fi$n_used, 120L)
  expect_true(anyNA(fi$data$q1))
})

test_that("ordered indicators come back as ordered factors, and ordered with FIML is refused", {
  ins <- md_instrument(); d <- md_responses()
  md <- sframe_model_data(ins, d, md_model(), ordered = TRUE)
  expect_true(all(vapply(md$data, is.ordered, logical(1))))
  expect_true(md$ordered)
  expect_error(sframe_model_data(ins, d, md_model(), ordered = TRUE, missing = "fiml"),
               "WLSMV", class = "sframe_validation_error")
})

test_that("PLS-SEM defaults to mean replacement and refuses ordered and FIML", {
  ins <- md_instrument(); d <- md_responses()
  d$q2[1:5] <- NA
  m <- md_model(type = "pls_sem")
  md <- sframe_model_data(ins, d, m)
  expect_identical(md$missing, "mean_replacement")
  expect_identical(md$n_used, 120L)
  expect_true(any(grepl("mean", md$notes)))
  expect_error(sframe_model_data(ins, d, m, ordered = TRUE), "metric",
               class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, m, missing = "fiml"), "covariance-based",
               class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, md_model(), missing = "mean_replacement"),
               "seminr", class = "sframe_validation_error")
})

test_that("a formative or composite construct is refused for a covariance-based model", {
  ins <- md_instrument(); d <- md_responses()
  expect_error(sframe_model_data(ins, d, md_model(mode2 = "formative", type = "cb_sem")),
               "PLS-SEM model", class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, md_model(mode2 = "composite")),
               "PLS-SEM model", class = "sframe_validation_error")
  md <- sframe_model_data(ins, d, md_model(mode2 = "formative", type = "pls_sem"))
  expect_identical(unique(md$columns$mode[md$columns$construct == "f2"]), "formative")
})

test_that("identification guards: 1 indicator, 2 indicators and rows against free parameters", {
  ins <- md_instrument(); d <- md_responses()
  expect_error(sframe_model_data(ins, d, md_model(f2 = "q1")), "single_item",
               class = "sframe_validation_error")
  single <- sframe_model_data(ins, d, md_model(f1 = c("q2", "q3", "q4r"), f2 = "q1",
                                               mode2 = "single_item"))
  expect_identical(single$indicators$f2, "q1")
  two <- sframe_model_data(ins, d, md_model(f2 = c("mx__r2", "mx__r3")))
  expect_true(any(grepl("has 2 indicators", two$notes)))
  # 4 + 3 indicators, std.lv: 7 loadings, 7 residuals, 1 covariance.
  md <- sframe_model_data(ins, d, md_model())
  expect_identical(md$free_parameters, 15L)
  expect_error(sframe_model_data(ins, d[1:12, ], md_model()), "15 free parameters",
               class = "sframe_validation_error")
  small <- sframe_model_data(ins, d[1:40, ], md_model())
  expect_true(any(grepl("per parameter", small$notes)))
})

test_that("a missing column, a shared indicator or a constant indicator is refused", {
  ins <- md_instrument(); d <- md_responses()
  expect_error(sframe_model_data(ins, d[, setdiff(names(d), "q2")], md_model()),
               "no column for indicator 'q2'", class = "sframe_validation_error")
  expect_error(sframe_model_data(ins, d, md_model(f2 = c("q1", "mx__r2"))),
               "more than 1 construct", class = "sframe_validation_error")
  d$q2 <- 3
  expect_error(sframe_model_data(ins, d, md_model()), "fewer than 2 distinct",
               class = "sframe_validation_error")
})

test_that("a model can be named by its id on the instrument", {
  ins <- sframe_add_model(md_instrument(), md_model())
  md <- sframe_model_data(ins, md_responses(), "m")
  expect_identical(md$model_id, "m")
  expect_error(sframe_model_data(ins, md_responses(), "nope"), "no model 'nope'",
               class = "sframe_validation_error")
})

test_that("model validation reads matrix rows and refuses unscaled items and scales", {
  ins <- md_instrument()
  ok <- sframe_validate_model(md_model(f2 = "mx"), instrument = ins, strict = FALSE)
  expect_true(ok$valid)
  rows <- sframe_validate_model(md_model(f2 = c("mx__r2", "mx__r3")), instrument = ins,
                                strict = FALSE)
  expect_true(rows$valid)
  bad <- sframe_validate_model(md_model(f2 = c("rk", "sc")), instrument = ins, strict = FALSE)
  expect_false(bad$valid)
  expect_true(any(grepl("ranks or 0 or 1 choices", bad$problems)))
  expect_true(any(grepl("as indicators", bad$problems)))
})
