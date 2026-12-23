# tests/testthat/test-higher-order.R
# Higher-order constructs: the format field, validation, the CFA and CB-SEM
# second-order fit against lavaan, omega at the higher order against
# semTools, and the PLS-SEM 2-stage fit against seminr. Invented data only.

hoc_fixture <- function(n_loc = 4, n = 500, seed = 4417) {
  set.seed(seed)
  g <- stats::rnorm(n)
  b <- c(.8, .7, .6, .75)[seq_len(n_loc)]
  f <- sapply(b, function(x) x * g + sqrt(1 - x^2) * stats::rnorm(n))
  y <- .5 * g + sqrt(.75) * stats::rnorm(n)
  lik <- function(z) as.integer(cut(z, c(-Inf, -1.5, -.5, .5, 1.5, Inf)))
  dat <- data.frame(row.names = seq_len(n))
  ids <- character(0)
  for (j in seq_len(n_loc)) for (i in 1:3) {
    id <- sprintf("q%d_%d", j, i)
    ids <- c(ids, id)
    dat[[id]] <- lik(.75 * f[, j] + sqrt(1 - .75^2) * stats::rnorm(n))
  }
  for (i in 1:3) {
    id <- sprintf("y_%d", i)
    ids <- c(ids, id)
    dat[[id]] <- lik(.75 * y + sqrt(1 - .75^2) * stats::rnorm(n))
  }
  rownames(dat) <- NULL
  cs <- sframe_choice_set("ag5", 1:5, paste("Level", 1:5))
  items <- lapply(ids, function(i) sframe_item(i, i, type = "likert", choice_set = "ag5"))
  inst <- sframe_instrument("Higher-order check, invented data", components = c(list(cs), items))
  locs <- letters[seq_len(n_loc)]
  cons <- c(lapply(seq_len(n_loc), function(j) sframe_construct(locs[j], items = ids[(3 * j - 2):(3 * j)])),
            list(sframe_construct("h", constructs = locs)))
  out <- sframe_construct("out", items = ids[3 * n_loc + 1:3])
  list(data = dat, instrument = inst, cons = cons, out = out, ids = ids, locs = locs,
       lavaan = paste(c(vapply(seq_len(n_loc), function(j)
         sprintf("%s =~ %s", locs[j], paste(ids[(3 * j - 2):(3 * j)], collapse = " + ")), ""),
         sprintf("h =~ %s", paste(locs, collapse = " + "))), collapse = "\n"))
}

test_that("a construct names its lower-order constructs only when it has them", {
  plain <- sframe_construct("a", items = c("x1", "x2"))
  expect_false("constructs" %in% names(plain))
  top <- sframe_construct("h", constructs = c("a", "b", "c"))
  expect_identical(top$constructs, c("a", "b", "c"))
  expect_error(sframe_construct("h", items = "x1", constructs = c("a", "b")), "both items and constructs")
  expect_error(sframe_construct("h", constructs = c("a", "b"), mode = "single_item"), "single item")
})

test_that("a model without a higher order writes no constructs field and keeps its hash", {
  fx <- hoc_fixture()
  m <- sframe_model_spec("plain", type = "cfa", constructs = fx$cons[1:4])
  inst <- sframe_add_model(fx$instrument, m)
  expect_false(grepl("\"constructs\":\\[\"", sframe_model_json(m, pretty = FALSE)))
  path <- tempfile(fileext = ".sframe")
  on.exit(unlink(path))
  write_sframe(inst, path)
  back <- read_sframe(path)
  expect_identical(jsonlite::fromJSON(path, simplifyVector = FALSE)$hash$value, sframe_hash_value(back))
  expect_false(grepl("\"constructs\":\\[", paste(readLines(path, warn = FALSE), collapse = "")))
  bc <- sframe_model_constructs(back$models[[1]])
  expect_length(bc, 4)
  expect_false(any(vapply(bc, function(con) !is.null(con$constructs), logical(1))))
})

test_that("a higher-order construct round-trips through a file", {
  fx <- hoc_fixture()
  m <- sframe_model_spec("hcfa", type = "cfa", constructs = fx$cons)
  inst <- sframe_add_model(fx$instrument, m)
  path <- tempfile(fileext = ".sframe")
  on.exit(unlink(path))
  write_sframe(inst, path)
  back <- read_sframe(path)
  hcon <- Filter(function(con) identical(con$id, "h"), sframe_model_constructs(back$models[[1]]))[[1]]
  expect_identical(hcon$constructs, fx$locs)
  expect_identical(jsonlite::fromJSON(path, simplifyVector = FALSE)$hash$value, sframe_hash_value(back))
})

test_that("validation refuses a second-order factor over 2 constructs in a covariance model", {
  fx <- hoc_fixture(n_loc = 2)
  m <- sframe_model_spec("h2", type = "cfa", constructs = fx$cons)
  v <- sframe_validate_model(m, instrument = fx$instrument, strict = FALSE)
  expect_false(v$valid)
  msg <- paste(v$problems, collapse = " ")
  expect_match(msg, "has 2 lower-order constructs")
  expect_match(msg, "correlated first-order constructs instead")
  expect_true("higher_order" %in% v$checks$check)
  # PLS-SEM can take 2, since its 2-stage approach needs no identification.
  p <- sframe_model_spec("p2", type = "pls_sem", engine = "seminr",
                         constructs = c(fx$cons, list(fx$out)), paths = list(sframe_path("h", "out")))
  expect_true(sframe_validate_model(p, instrument = fx$instrument, strict = FALSE)$valid)
})

test_that("validation names unknown, circular and pointed-at lower-order constructs", {
  fx <- hoc_fixture()
  bad <- c(fx$cons[1:4], list(sframe_construct("h", constructs = c("a", "b", "zz"))))
  v <- sframe_validate_model(sframe_model_spec("u", type = "cfa", constructs = bad),
                             instrument = fx$instrument, strict = FALSE)
  expect_match(paste(v$problems, collapse = " "), "'zz', which is not a construct")
  loop <- c(fx$cons[1:3], list(sframe_construct("h", constructs = c("a", "b", "k")),
                               sframe_construct("k", constructs = c("h", "c", "a"))))
  v <- sframe_validate_model(sframe_model_spec("l", type = "cfa", constructs = loop), strict = FALSE)
  expect_match(paste(v$problems, collapse = " "), "measured by itself")
  s <- sframe_model_spec("s", type = "cb_sem", constructs = c(fx$cons, list(fx$out)),
                         paths = list(sframe_path("a", "out")))
  v <- sframe_validate_model(s, instrument = fx$instrument, strict = FALSE)
  expect_match(paste(v$problems, collapse = " "), "Point the path at 'h'")
  expect_error(sframe_model_data(fx$instrument, fx$data, s), "Point the path at 'h'")
  twice <- c(fx$cons[1:4], list(sframe_construct("h", mode = "composite", constructs = c("a", "b", "a"))))
  for (type in c("cfa", "pls_sem")) {
    v <- sframe_validate_model(sframe_model_spec("t", type = type, constructs = twice),
                               instrument = fx$instrument, strict = FALSE)
    expect_match(paste(v$problems, collapse = " "), "names 'a' more than once", info = type)
  }
})

test_that("a second-order CFA matches lavaan and semTools on invented data", {
  skip_if_not_installed("lavaan")
  fx <- hoc_fixture()
  inst <- sframe_add_model(fx$instrument, sframe_model_spec("h4", type = "cfa", constructs = fx$cons))
  r <- sframe_fit_cfa(fx$data, inst, "h4", estimator = "ML")
  expect_identical(r$status, "ok")
  ref <- lavaan::cfa(fx$lavaan, data = fx$data, estimator = "ML")
  ss <- lavaan::standardizedSolution(ref)
  ss <- ss[ss$op == "=~" & ss$lhs == "h", ]
  hl <- r$measurement$higher_order$loadings
  expect_equal(hl$lower_order, fx$locs)
  expect_equal(hl$loading, ss$est.std, tolerance = 1e-8)
  expect_equal(hl$se[-1], ss$se[-1], tolerance = 1e-8)
  # The first-order loadings leave the second-order rows out.
  expect_false(any(r$measurement$loadings$construct == "h"))
  # semTools 0.5-6 reliabilityL2(fit, "h") on this fit, run locally on
  # 23 December 2026, gave omegaL1 0.719873551020, omegaL2 0.803511160274
  # and partialOmegaL1 0.871018481778. semTools is not a dependency, so
  # its values are recorded here.
  rel <- r$measurement$higher_order$reliability
  expect_equal(rel$omega_l1, 0.719873551020, tolerance = 1e-9)
  expect_equal(rel$omega_l2, 0.803511160274, tolerance = 1e-9)
  expect_equal(rel$partial_omega_l1, 0.871018481778, tolerance = 1e-9)
  # The comparison with the correlated first-order model matches lavaan's
  # own likelihood ratio test.
  first <- lavaan::cfa(sub("\nh =~ .*$", "", fx$lavaan), data = fx$data, estimator = "ML")
  lrt <- lavaan::lavTestLRT(first, ref)
  cmp <- r$measurement$higher_order$comparison
  expect_equal(cmp$delta_chisq, lrt[["Chisq diff"]][2], tolerance = 1e-8)
  expect_equal(cmp$delta_df, as.integer(lrt[["Df diff"]][2]))
  expect_equal(cmp$p, lrt[["Pr(>Chisq)"]][2], tolerance = 1e-8)
  expect_equal(cmp$target_coefficient,
               unname(lavaan::fitMeasures(first, "chisq") / lavaan::fitMeasures(ref, "chisq")), tolerance = 1e-10)
})

test_that("a second-order factor over 3 constructs says it is just identified", {
  skip_if_not_installed("lavaan")
  fx <- hoc_fixture(n_loc = 3, n = 400, seed = 11)
  inst <- sframe_add_model(fx$instrument, sframe_model_spec("h3", type = "cfa", constructs = fx$cons))
  r <- sframe_fit_cfa(fx$data, inst, "h3", estimator = "ML")
  expect_identical(r$measurement$higher_order$comparison$delta_df, 0L)
  expect_match(r$measurement$higher_order$comparison_note, "just identified")
  expect_output(print(r), "Higher order 'h': loadings a")
})

test_that("a CB-SEM path from a higher-order construct matches lavaan", {
  skip_if_not_installed("lavaan")
  fx <- hoc_fixture()
  s <- sframe_model_spec("hs", type = "cb_sem", constructs = c(fx$cons, list(fx$out)),
                         paths = list(sframe_path("h", "out")))
  inst <- sframe_add_model(fx$instrument, s)
  r <- sframe_fit_sem(fx$data, inst, "hs", estimator = "ML", bootstrap = 0)
  expect_identical(r$status, "ok")
  ref <- lavaan::sem(paste0(fx$lavaan, "\nout =~ y_1 + y_2 + y_3\nout ~ h"), data = fx$data, estimator = "ML")
  pe <- lavaan::parameterEstimates(ref, standardized = TRUE)
  pe <- pe[pe$op == "~", ]
  expect_equal(r$structural$paths$estimate, pe$est, tolerance = 1e-8)
  expect_equal(r$structural$paths$std_estimate, pe$std.all, tolerance = 1e-8)
  expect_false(is.null(r$measurement$higher_order$loadings))
  blk <- sframe_model_block_result(r, "cb_sem", inst)
  caps <- vapply(blk$tables, function(t) t$caption %||% "", character(1))
  expect_true(all(c("Second-order loadings", "Reliability at the higher order") %in% caps))
})

test_that("a PLS-SEM higher-order construct matches seminr's 2-stage approach", {
  skip_if_not_installed("seminr")
  fx <- hoc_fixture()
  p <- sframe_model_spec("hp", type = "pls_sem", engine = "seminr",
                         constructs = c(fx$cons, list(fx$out)), paths = list(sframe_path("h", "out")))
  inst <- sframe_add_model(fx$instrument, p)
  r <- sframe_fit_pls(fx$data, inst, "hp", bootstrap = 0)
  expect_identical(r$status, "ok")
  mm <- seminr::constructs(
    seminr::composite("a", fx$ids[1:3]), seminr::composite("b", fx$ids[4:6]),
    seminr::composite("c", fx$ids[7:9]), seminr::composite("d", fx$ids[10:12]),
    seminr::higher_composite("h", fx$locs, method = seminr::two_stage, weights = seminr::mode_A),
    seminr::composite("out", fx$ids[13:15]))
  ref <- suppressMessages(seminr::estimate_pls(fx$data, mm,
                                               seminr::relationships(seminr::paths(from = "h", to = "out"))))
  ld <- r$measurement$loadings
  ld <- ld[ld$construct == "h", ]
  expect_equal(ld$column, fx$locs)
  expect_equal(unname(ld$loading), unname(ref$outer_loadings[fx$locs, "h"]), tolerance = 1e-8)
  expect_equal(unname(ld$weight), unname(ref$outer_weights[fx$locs, "h"]), tolerance = 1e-8)
  expect_equal(r$structural$paths$estimate, ref$path_coef["h", "out"], tolerance = 1e-8)
  # A higher-order construct against its own lower-order ones is no
  # discriminant validity test.
  expect_true(is.na(r$measurement$htmt["h", "a"]))
  expect_false(is.na(r$measurement$htmt["a", "out"]))
  expect_true(any(grepl("estimated in 2 stages", r$diagnostics$notes)))
})

test_that("the syntax functions write the higher order", {
  fx <- hoc_fixture()
  m <- sframe_model_spec("h4", type = "cfa", constructs = fx$cons)
  syn <- sframe_syntax_cfa(model = m)
  expect_match(syn, "h =~ a + b + c + d", fixed = TRUE)
  p <- sframe_model_spec("hp", type = "pls_sem", engine = "seminr",
                         constructs = c(fx$cons, list(fx$out)), paths = list(sframe_path("h", "out")))
  ps <- sframe_syntax_pls(p)
  expect_match(ps, 'higher_composite("h", c("a", "b", "c", "d"), method = two_stage)', fixed = TRUE)
  # The higher-order line comes after the constructs it is made of.
  expect_lt(regexpr('composite("d"', ps, fixed = TRUE), regexpr("higher_composite", ps, fixed = TRUE))
  skip_if_not_installed("lavaan")
  fit <- lavaan::cfa(paste(syn, collapse = "\n"), data = fx$data, estimator = "ML")
  expect_true(lavaan::lavInspect(fit, "converged"))
})

test_that("the registration export states each fitted model block's fixed choices", {
  fx <- hoc_fixture()
  s <- sframe_model_spec("hs", type = "cb_sem", constructs = c(fx$cons, list(fx$out)),
                         paths = list(sframe_path("h", "out")))
  inst <- sframe_add_model(fx$instrument, s)
  inst$analysis_plan <- list(
    list(id = "B1", research_question = "Does the higher order predict the outcome?", family = "model",
         method = "sem_fit", roles = list(model = "hs"), options = list(bootstrap = "40", estimator = "ML")),
    list(id = "B2", research_question = "Does the measurement hold?", family = "model",
         method = "cfa_fit", roles = list(model = "hs")))
  a <- sframe_registration_answers(inst, "osf")
  txt <- a$answer[a$question == "Statistical models"]
  expect_match(txt, "Estimator: ML (declared, with lavaan).", fixed = TRUE)
  expect_match(txt, "Estimator: MLR (the default, with lavaan).", fixed = TRUE)
  seed <- sframe_block_seed(1L, "B1")
  expect_match(txt, paste0("Bootstrap: 40 resamples (declared), seed ", seed, ","), fixed = TRUE)
  expect_match(txt, "Cutoffs (the defaults): CFI at least .95", fixed = TRUE)
  expect_match(txt, "h (higher order over a, b, c and d)", fixed = TRUE)
  # The seed the registration states is the seed the run uses.
  skip_if_not_installed("lavaan")
  r <- sframe_run_model_block("sem_fit", fx$data, inst, list(model = "hs"),
                              list(bootstrap = "40", estimator = "ML"), "B1")
  expect_identical(as.integer(r$estimation$seed), seed)
})
