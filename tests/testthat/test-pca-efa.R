# tests/testthat/test-pca-efa.R

# Families 1 and 2: PCA and EFA report their own quantities, and every
# number is checked against a direct psych call on the same coded items.

skip_if_not_installed("psych")
skip_if_not_installed("GPArotation")

fs <- sframe_demo("factor_structure")
items8 <- c(paste0("org_", 1:4), paste0("con_", 1:4))
coded <- function() {
  sframe_item_set_frame(fs$instrument, fs$responses, items8, "test")$data
}

test_that("suitability matches psych's KMO and Bartlett test", {
  x <- coded()
  s <- sframe_suitability(x)
  k <- psych::KMO(x)
  b <- suppressWarnings(psych::cortest.bartlett(stats::cor(x), n = nrow(x)))
  expect_equal(s$kmo, as.numeric(k$MSA))
  expect_equal(s$kmo_items$kmo, as.numeric(k$MSAi))
  expect_equal(s$bartlett$chisq, as.numeric(b$chisq))
  expect_identical(s$bartlett$df, as.integer(b$df))
  expect_equal(s$bartlett$p, as.numeric(b$p.value))
})

test_that("PCA eigenvalues, loadings and scores match psych::principal", {
  pc <- sframe_pca(fs$responses, fs$instrument, ncomponents = 2, rotation = "varimax",
                   scores = TRUE)
  expect_s3_class(pc, c("sframe_pca_result", "sframe_model_result"))
  expect_identical(pc$status, "ok")
  x <- coded()
  ref <- psych::principal(x, nfactors = 2, rotate = "varimax", scores = TRUE)
  expect_equal(pc$measurement$eigenvalues$eigenvalue, eigen(stats::cor(x))$values)
  expect_equal(sum(pc$measurement$eigenvalues$proportion), 1)
  L <- unclass(ref$loadings)
  expect_equal(as.matrix(pc$measurement$loadings[, c("PC1", "PC2")]), L, ignore_attr = TRUE)
  expect_equal(as.matrix(pc$measurement$scores), unclass(ref$scores), ignore_attr = TRUE)
  expect_identical(pc$measurement$retention$rule, "declared")
  expect_identical(pc$data$n_used, nrow(x))
  expect_true(all(pc$measurement$eigenvalues$retained == (1:8 <= 2)))
  # A PCA reports components and claims no factors.
  expect_false(any(grepl("factor", c(pc$apa, names(pc$measurement$loadings)), ignore.case = TRUE)))
  expect_true(grepl("2 components", pc$apa))
})

test_that("PCA retention follows the declared rule and is the same on a rerun", {
  x <- coded()
  a <- sframe_pca(fs$responses, fs$instrument)
  b <- sframe_pca(fs$responses, fs$instrument)
  expect_identical(a$measurement$retention, b$measurement$retention)
  expect_identical(a$measurement$retention$rule, "parallel")
  ev <- eigen(stats::cor(x))$values
  expect_identical(a$measurement$retention$kaiser, as.integer(sum(ev > 1)))
  k <- sframe_pca(fs$responses, fs$instrument, retention = "kaiser")
  expect_identical(k$measurement$retention$retained, as.integer(sum(ev > 1)))
  # The demo is built with 2 components, so parallel analysis finds 2.
  expect_identical(a$measurement$retention$parallel, 2L)
})

test_that("EFA loadings, communalities and factor correlations match psych::fa", {
  fa <- sframe_efa(fs$responses, fs$instrument, nfactors = 2)
  expect_s3_class(fa, c("sframe_efa_result", "sframe_model_result"))
  expect_identical(fa$status, "ok")
  x <- coded()
  ref <- psych::fa(x, nfactors = 2, fm = "minres", rotate = "oblimin")
  # The rotation is iterative and GPArotation stops at a change of 1e-5, so
  # 2 runs of the same rotation agree to about that and no closer: on the
  # CI runners they differed in the 6th decimal. The extraction, which
  # does not iterate on a rotation, is compared exactly.
  rot <- 1e-4
  expect_equal(as.matrix(fa$measurement$pattern[, c("F1", "F2")]), unclass(ref$loadings),
               ignore_attr = TRUE, tolerance = rot)
  expect_equal(as.matrix(fa$measurement$structure[, c("F1", "F2")]), unclass(ref$Structure),
               ignore_attr = TRUE, tolerance = rot)
  expect_equal(fa$measurement$factor_correlations, ref$Phi, ignore_attr = TRUE, tolerance = rot)
  expect_equal(fa$measurement$communalities$communality, as.numeric(ref$communality))
  expect_equal(fa$measurement$communalities$uniqueness, as.numeric(ref$uniquenesses))
  expect_identical(fa$estimation$extraction, "minres")
  expect_identical(fa$estimation$rotation, "oblimin")
  # Every primary loading in the demo clears .40, though con_3 loads on the
  # wrong factor with a cross-loading above .30.
  ld <- fa$checks[fa$checks$check == "Primary loading", ]
  expect_identical(nrow(ld), 8L)
  expect_true(all(ld$status == "met"))
})

test_that("EFA with maximum likelihood and varimax matches psych and has no factor correlations", {
  fa <- sframe_efa(fs$responses, fs$instrument, nfactors = 2, extraction = "ml",
                   rotation = "varimax")
  ref <- psych::fa(coded(), nfactors = 2, fm = "ml", rotate = "varimax")
  expect_equal(as.matrix(fa$measurement$pattern[, c("F1", "F2")]), unclass(ref$loadings),
               ignore_attr = TRUE)
  expect_null(fa$measurement$factor_correlations)
  expect_null(fa$measurement$structure)
  expect_true(grepl("maximum likelihood with varimax rotation", fa$apa))
})

test_that("EFA number-of-factors evidence matches psych and reruns the same", {
  x <- coded()
  a <- sframe_efa(fs$responses, fs$instrument)
  b <- sframe_efa(fs$responses, fs$instrument)
  expect_identical(a$measurement$retention, b$measurement$retention)
  map <- suppressWarnings(psych::vss(x, n = 6, rotate = "none", fm = "minres", plot = FALSE))$map
  expect_identical(a$measurement$retention$map, as.integer(which.min(map)))
  expect_equal(a$measurement$factor_evidence$map[1:6], as.numeric(map))
  expect_identical(a$measurement$retention$parallel, 2L)
  expect_identical(a$measurement$retention$retained, 2L)
})

test_that("declared thresholds decide the checks, and a missed one is reported", {
  fa <- sframe_efa(fs$responses, fs$instrument, nfactors = 2,
                   thresholds = list(loading = 0.99, kmo = 0.5))
  ld <- fa$checks[fa$checks$check == "Primary loading", ]
  expect_true(all(ld$status == "missed"))
  expect_identical(unique(ld$threshold), 0.99)
  expect_output(print(fa), "missed")
  expect_error(sframe_pca(fs$responses, fs$instrument, thresholds = list(loading = .4)),
               "no threshold 'loading'", class = "sframe_validation_error")
})

test_that("a Heywood case makes the EFA inadmissible and no estimates print", {
  # 3 items whose correlations need a loading above 1 on their factor:
  # .85 x .85 / .60 > 1.
  R <- diag(6)
  R[1, 2] <- R[2, 1] <- .85
  R[1, 3] <- R[3, 1] <- .85
  R[2, 3] <- R[3, 2] <- .60
  R[4, 5] <- R[5, 4] <- R[4, 6] <- R[6, 4] <- R[5, 6] <- R[6, 5] <- .50
  set.seed(1)
  z <- matrix(stats::rnorm(300 * 6), 300) %*% chol(R)
  ids <- letters[1:6]
  resp <- as.data.frame(apply(z, 2, function(v)
    as.integer(cut(v, stats::quantile(v, 0:7 / 7), include.lowest = TRUE))))
  names(resp) <- ids
  cs <- sframe_choice_set("n7", 1:7, as.character(1:7))
  comps <- c(list(cs), lapply(ids, function(i) sframe_item(i, i, type = "likert", choice_set = "n7")),
             list(sframe_scale("all", "All", items = ids)))
  inst <- sframe_instrument("Heywood", components = comps)
  ref <- suppressWarnings(psych::fa(resp, nfactors = 2, fm = "minres", rotate = "oblimin"))
  expect_gt(ref$communality[["a"]], 1)
  fa <- sframe_efa(resp, inst, nfactors = 2)
  expect_identical(fa$status, "inadmissible")
  expect_match(fa$diagnostics$error, "'a' has a communality of 1 or more \\(a Heywood case\\)")
  out <- capture.output(print(fa))
  expect_true(any(grepl("Not a usable result \\(inadmissible\\)", out)))
  expect_false(any(grepl("extracted by", out)))
})

test_that("reversed items are reversed before analysis and named", {
  inst <- fs$instrument
  inst$scales[[2]]$reverse_items <- list("con_2")
  a <- sframe_efa(fs$responses, inst, nfactors = 2)
  b <- sframe_efa(fs$responses, fs$instrument, nfactors = 2)
  expect_identical(a$data$reversed, "con_2")
  expect_match(a$diagnostics$notes, "Reversed before analysis: con_2", all = FALSE)
  expect_equal(abs(a$measurement$pattern$F1[6] + b$measurement$pattern$F1[6]) +
                 abs(a$measurement$pattern$F2[6] + b$measurement$pattern$F2[6]), 0,
               tolerance = 1e-4)
})

test_that("bad item sets and out-of-range counts give plain messages", {
  expect_error(sframe_pca(fs$responses, fs$instrument, items = c("org_1", "org_2")),
               "at least 3 items", class = "sframe_validation_error")
  r <- fs$responses
  r$org_3 <- 3L
  expect_error(sframe_efa(r, fs$instrument), "'org_3' has fewer than 2 distinct answers",
               class = "sframe_validation_error")
  expect_error(sframe_pca(fs$responses[1:5, ], fs$instrument), "more complete rows than items",
               class = "sframe_validation_error")
  expect_error(sframe_pca(fs$responses, fs$instrument, ncomponents = 8),
               "from 1 to 7 for 8 items", class = "sframe_validation_error")
  expect_error(sframe_efa(fs$responses, fs$instrument, nfactors = 5),
               "from 1 to 4 for 8 items", class = "sframe_validation_error")
  expect_error(sframe_efa(fs$responses, fs$instrument, items = "nope"),
               class = "sframe_validation_error")
})

test_that("results carry plain data only, with the psych fit kept aside", {
  fa <- sframe_efa(fs$responses, fs$instrument, nfactors = 2)
  expect_s3_class(sframe_runtime(fa, "fit"), "fa")
  json <- jsonlite::toJSON(unclass(fa), auto_unbox = TRUE, null = "null", digits = NA)
  expect_false(grepl("\"residual\"", json))
  expect_true(grepl("\"pattern\"", json))
})

test_that("PCA and EFA loadings match jamovi's jmv", {
  skip_if_not_installed("jmv")
  x <- coded()
  fa <- sframe_efa(fs$responses, fs$instrument, nfactors = 2)
  # jmv refits for its own extra tables and warns there, so its warnings are
  # silenced here. The loadings compared are the 2-factor solution.
  j <- suppressWarnings(jmv::efa(x, vars = names(x), nFactorMethod = "fixed", nFactors = 2,
                extraction = "minres", rotation = "oblimin", hideLoadings = 0))$loadings$asDF
  expect_equal(as.matrix(fa$measurement$pattern[, c("F1", "F2")]),
               as.matrix(j[, c("pc1", "pc2")]), ignore_attr = TRUE, tolerance = 1e-4)
  expect_equal(fa$measurement$communalities$uniqueness, j$uniq, tolerance = 1e-6)
  pc <- sframe_pca(fs$responses, fs$instrument, ncomponents = 2, rotation = "varimax")
  jp <- jmv::pca(x, vars = names(x), nFactorMethod = "fixed", nFactors = 2,
                 rotation = "varimax", hideLoadings = 0)$loadings$asDF
  expect_equal(as.matrix(pc$measurement$loadings[, c("PC1", "PC2")]),
               as.matrix(jp[, c("pc1", "pc2")]), ignore_attr = TRUE, tolerance = 1e-6)
  # The cross-loading check reports con_3, which jamovi also shows on both.
  cl <- fa$checks[fa$checks$check == "Cross-loading" & fa$checks$target == "con_3", ]
  expect_identical(cl$status, "missed")
})
