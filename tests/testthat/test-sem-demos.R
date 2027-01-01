# tests/testthat/test-sem-demos.R
# The cb_sem and pls_sem demos: made-up answers labelled as made up, results
# that need a judgement, and estimates that match lavaan and seminr called
# directly with model code written here by hand.

demo_result <- function(name, block) {
  d <- suppressMessages(sframe_demo(name, preview = FALSE))
  ins <- d$instrument
  ins$analysis_plan <- Filter(function(b) identical(b$id, block), ins$analysis_plan)
  list(data = d$responses, instrument = d$instrument,
       result = suppressWarnings(run_analysis_plan(d$responses, ins))[[block]])
}

test_that("both demos say that their answers are made up", {
  for (name in c("cb_sem", "pls_sem")) {
    d <- suppressMessages(sframe_demo(name, preview = FALSE))
    expect_match(d$instrument$meta$description, "answers are made up", fixed = TRUE)
    expect_match(unique(d$responses$data_status), "not collected from participants")
  }
})

test_that("the CB-SEM demo fits imperfectly and matches lavaan called directly", {
  skip_if_not_installed("lavaan")
  got <- demo_result("cb_sem", "RQ2")
  r <- got$result
  expect_identical(r$status, "ok")

  measurement <- "pq =~ pq_1 + pq_2 + pq_3 + pq_4
    ss =~ ss_1 + ss_2 + ss_3
    tr =~ tr_1 + tr_2 + tr_3 + tr_4
    re =~ re_1 + re_2 + re_3"
  data <- as.data.frame(lapply(got$data[grep("^(pq|ss|tr|re)_", names(got$data))], as.numeric))
  fit <- lavaan::sem(paste0(measurement, "\n tr ~ pq + ss\n re ~ tr + pq + ss"), data = data, estimator = "MLR")
  m <- lavaan::fitMeasures(fit, c("chisq.scaled", "df.scaled", "cfi.robust", "tli.robust", "rmsea.robust", "srmr"))
  structural <- r$tables[[which(vapply(r$tables, function(t) "CFI" %in% names(t$table), NA))[1]]]$table
  expect_equal(structural$chi2, unname(m[["chisq.scaled"]]), tolerance = 1e-4)
  expect_equal(structural$CFI, unname(m[["cfi.robust"]]), tolerance = 1e-4)
  expect_equal(structural$TLI, unname(m[["tli.robust"]]), tolerance = 1e-4)
  expect_equal(structural$RMSEA, unname(m[["rmsea.robust"]]), tolerance = 1e-3)
  expect_equal(structural$SRMR, unname(m[["srmr"]]), tolerance = 1e-4)

  std <- lavaan::standardizedSolution(fit)
  paths <- std[std$op == "~", ]
  ids <- c("Programme quality" = "pq", "Staff support" = "ss", "Trust in the organiser" = "tr", "Recommendation" = "re")
  key <- match(paste(ids[r$table$From], ids[r$table$To]), paste(paths$rhs, paths$lhs))
  expect_false(anyNA(key))
  expect_equal(r$table$Beta, paths$est.std[key], tolerance = 1e-4, ignore_attr = TRUE)

  # A perfect fit would teach nothing about judging one.
  expect_lt(m[["cfi.robust"]], .995)
  expect_gt(m[["rmsea.robust"]], .01)
  expect_gt(m[["cfi.robust"]], .95)
  missed <- r$checks$target[r$checks$status == "missed"]
  expect_true("re: re_3" %in% missed)
  staff <- r$table[r$table$From == "Staff support" & r$table$To == "Recommendation", ]
  expect_true(staff$ci_low < 0 && staff$ci_high > 0)
})

test_that("the PLS-SEM demo needs a judgement and matches seminr called directly", {
  skip_if_not_installed("seminr")
  got <- demo_result("pls_sem", "RQ1")
  r <- got$result
  expect_identical(r$status, "ok")

  data <- as.data.frame(lapply(got$data[grep("^(og|co|va|it)_", names(got$data))], as.numeric))
  mm <- seminr::constructs(
    seminr::composite("og", seminr::multi_items("og_", 1:4), weights = seminr::mode_B),
    seminr::composite("co", seminr::multi_items("co_", 1:3)),
    seminr::composite("va", seminr::multi_items("va_", 1:3)),
    seminr::composite("it", seminr::multi_items("it_", 1:3)))
  sm <- seminr::relationships(seminr::paths(from = c("og", "co"), to = "va"),
                              seminr::paths(from = c("va", "og", "co"), to = "it"))
  fit <- suppressMessages(seminr::estimate_pls(data, mm, sm))
  ids <- c("Event organisation" = "og", "Content" = "co", "Perceived value" = "va", "Intention to return" = "it")
  expect_equal(r$table$Beta, fit$path_coef[cbind(ids[r$table$From], ids[r$table$To])],
               tolerance = 1e-4, ignore_attr = TRUE)
  outer <- r$tables[[which(vapply(r$tables, function(t) "Loading" %in% names(t$table), NA))[1]]]$table
  items <- c(paste0("og_", 1:4), paste0("co_", 1:3), paste0("va_", 1:3), paste0("it_", 1:3))
  own <- ids[outer$Construct]
  expect_equal(outer$Loading, fit$outer_loadings[cbind(items, own)], tolerance = 1e-4, ignore_attr = TRUE)
  expect_equal(outer$Weight, fit$outer_weights[cbind(items, own)], tolerance = 1e-4, ignore_attr = TRUE)

  # What a reader has to judge: 1 formative weight, 1 loading and 2 paths.
  expect_gt(outer[["Weight p"]][4], .05)
  expect_lt(max(outer[["Weight p"]][1:3]), .05)
  expect_identical(r$checks$target[r$checks$status == "missed"], "it: it_3")
  spans <- r$table$ci_low < 0 & r$table$ci_high > 0
  expect_identical(paste(ids[r$table$From], ids[r$table$To])[spans], c("og it", "co it"))
})
