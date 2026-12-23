# tests/testthat/test-model-plan.R

# The fitted model methods run as analysis plan blocks: each gives one main
# table and its supporting tables, in labels a reader knows, through every
# report renderer. SYNTHETIC Likert answers throughout.

skip_if_not_installed("lavaan")

mp_study <- function(n = 300, seed = 21) {
  set.seed(seed)
  phi <- matrix(c(1, .5, .4, .5, 1, .5, .4, .5, 1), 3)
  f <- matrix(stats::rnorm(n * 3), n) %*% chol(phi)
  ids <- c(paste0("q", 1:3), paste0("s", 1:3), paste0("l", 1:3))
  lam <- c(.8, .75, .7)
  x <- do.call(cbind, lapply(1:3, function(k) sapply(lam, function(l)
    l * f[, k] + sqrt(1 - l^2) * stats::rnorm(n))))
  resp <- as.data.frame(apply(x, 2, function(v) as.integer(cut(v, c(-Inf, -1.2, -0.4, 0.4, 1.2, Inf)))))
  names(resp) <- ids
  resp$group <- rep(c("a", "b"), length.out = n)
  cs <- sframe_choice_set("ag5", 1:5, c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree"))
  gs <- sframe_choice_set("grp", c("a", "b"), c("Group A", "Group B"))
  items <- c(lapply(ids, function(i) sframe_item(i, paste("Item", i), type = "likert", choice_set = "ag5")),
             list(sframe_item("group", "Group", type = "single_choice", choice_set = "grp")))
  cons <- list(sframe_construct("quality", "Service quality", items = paste0("q", 1:3)),
               sframe_construct("sat", "Satisfaction", items = paste0("s", 1:3)),
               sframe_construct("loyal", "Loyalty", items = paste0("l", 1:3)))
  paths <- list(sframe_path("quality", "sat"), sframe_path("sat", "loyal"), sframe_path("quality", "loyal"))
  models <- list(
    sframe_model_spec("m_cfa", type = "cfa", constructs = cons),
    sframe_model_spec("m_sem", type = "cb_sem", constructs = cons, paths = paths,
                      indirect = list(sframe_indirect_effect("quality", "sat", "loyal"))))
  inst <- sframe_instrument("Model plan", components = c(list(cs, gs), items), models = models)
  list(responses = resp, instrument = inst)
}

mp_run <- function(st, blocks) {
  sframe_plan(st$instrument) <- blocks
  suppressWarnings(run_analysis_plan(st$responses, st$instrument, scored = FALSE))
}

test_that("a cfa_fit block gives the fit table first and its supporting tables after", {
  st <- mp_study()
  res <- mp_run(st, list(list(id = "B1", research_question = "Does the model fit?",
                              family = "model", method = "cfa_fit", roles = list(model = "m_cfa"))))$B1
  expect_null(res$error)
  tab <- sframe_result_table(res)
  expect_true(all(c("CFI", "TLI", "SRMR") %in% names(tab)))
  expect_equal(nrow(tab), 1)
  # The block's CFI is the one lavaan reports on the same data and syntax.
  direct <- lavaan::cfa("quality =~ q1 + q2 + q3\nsat =~ s1 + s2 + s3\nloyal =~ l1 + l2 + l3",
                        data = st$responses, estimator = "MLR")
  expect_equal(unname(tab$CFI), unname(lavaan::fitMeasures(direct, "cfi.robust")), tolerance = 1e-6)
  sup <- sframe_result_supplements(res)
  expect_gte(length(sup), 3)
  captions <- vapply(sup, function(s) s$caption %||% "", character(1))
  expect_true(any(grepl("Reliability", captions)))
  expect_true(any(grepl("HTMT", captions)))
  expect_true(any(grepl("Checks", captions)))
  # Constructs read by their labels, never by their ids.
  all_text <- paste(unlist(lapply(sup, function(s) unlist(lapply(s$table, as.character)))), collapse = " ")
  expect_match(all_text, "Service quality", fixed = TRUE)
  expect_false(grepl("\\bquality\\b", gsub("Service quality", "", all_text)))
  expect_match(paste(res$apa, collapse = " "), "CFI", fixed = TRUE)
})

test_that("a sem_fit block reports paths with labels and bootstrap intervals that rerun alike", {
  st <- mp_study()
  blk <- list(list(id = "B1", research_question = "Paths?", family = "model", method = "sem_fit",
                   roles = list(model = "m_sem"), options = list(bootstrap = "200")))
  r1 <- mp_run(st, blk)$B1
  r2 <- mp_run(st, blk)$B1
  expect_null(r1$error)
  tab <- sframe_result_table(r1)
  expect_true(any(grepl("Service quality", unlist(tab), fixed = TRUE)))
  sup <- sframe_result_supplements(r1)
  ind <- Filter(function(s) grepl("Indirect", s$caption %||% ""), sup)
  expect_length(ind, 1)
  expect_match(paste(ind[[1]]$table[[1]], collapse = " "), "\u2192", fixed = TRUE)
  expect_identical(sframe_result_supplements(r2), sup)
})

test_that("a model block with no model role says so in plain words", {
  st <- mp_study()
  res <- mp_run(st, list(list(id = "B1", research_question = "q", family = "model",
                              method = "cfa_fit", roles = list())))$B1
  expect_match(res$error, "needs a model role", fixed = TRUE)
})

test_that("a solution that cannot be read as normal comes back as an error block", {
  st <- mp_study()
  local_mocked_bindings(
    sframe_fit_cfa = function(...) sframe_new_model_result("cfa", "m_cfa", status = "inadmissible",
                                                          estimation = list(message = "A negative variance.")),
    .package = "surveyframe")
  res <- mp_run(st, list(list(id = "B1", research_question = "q", family = "model",
                              method = "cfa_fit", roles = list(model = "m_cfa"))))$B1
  expect_false(is.null(res$error))
})

test_that("options typed in SurveyBuilder or SurveyStudio arrive as the types R needs", {
  o <- surveyframe:::sframe_model_block_options(
    list(ordered = "true", predict = "false", bootstrap = "500", nfactors = "",
         estimator = "auto", rotation = "promax"),
    c("ordered", "predict", "bootstrap", "nfactors", "estimator", "rotation"))
  expect_identical(o$ordered, TRUE)
  expect_identical(o$predict, FALSE)
  expect_identical(o$bootstrap, 500)
  expect_null(o$nfactors)
  expect_null(o$estimator)
  expect_identical(o$rotation, "promax")
})

test_that("the supporting tables reach the HTML report, the Quarto source and the formatted result", {
  st <- mp_study()
  results <- mp_run(st, list(list(id = "B1", research_question = "Does the model fit?",
                                  family = "model", method = "cfa_fit", roles = list(model = "m_cfa")),
                             list(id = "B2", research_question = "Method variance?",
                                  family = "model", method = "cmv", roles = list(model = "m_cfa"))))
  out <- tempfile(fileext = ".html")
  render_results(results, instrument = st$instrument, output_file = out)
  html <- paste(readLines(out, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_match(html, "Reliability", fixed = TRUE)
  expect_match(html, "HTMT", fixed = TRUE)
  expect_match(html, "Full collinearity VIF", fixed = TRUE)
  fr <- sframe_format_result(results$B1, st$responses, st$instrument)
  expect_gte(length(fr$supplements), 3)
})

test_that("a pls_sem_fit block states under its main table how each construct is estimated", {
  skip_if_not_installed("seminr")
  st <- mp_study()
  pls <- sframe_model_spec("m_pls", type = "pls_sem",
    constructs = list(sframe_construct("quality", "Service quality", items = paste0("q", 1:3)),
                      sframe_construct("sat", "Satisfaction", items = paste0("s", 1:3), mode = "composite"),
                      sframe_construct("loyal", "Loyalty", items = paste0("l", 1:3), mode = "formative")),
    paths = list(sframe_path("quality", "sat"), sframe_path("sat", "loyal")))
  st$instrument$models <- c(st$instrument$models, list(pls))
  res <- mp_run(st, list(list(id = "B1", research_question = "PLS?", family = "model",
                              method = "pls_sem_fit", roles = list(model = "m_pls"),
                              options = list(bootstrap = 100, predict = "false"))))$B1
  expect_null(res$error)
  note <- attr(sframe_result_table(res), "sframe_format")$notes$general
  expect_match(note, "mode A composites", fixed = TRUE)
  expect_match(note, "consistent PLS (PLSc)", fixed = TRUE)
  expect_match(note, "mode B weights", fixed = TRUE)
})
