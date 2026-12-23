# R/pca_efa.R

# Families 1 and 2 of the model reporting contract: principal component
# analysis, which summarises items in components and claims no latent cause,
# and exploratory factor analysis, which looks for the common factors behind
# them. Both read their items through the same resolver and report the same
# suitability checks, and each reports only its own family's quantities.

# The item columns of an item set as numbers, coded and reversed as scoring
# codes them, with the rows that answer every item. A matrix item stands for
# its rows. Used by PCA and EFA, which have no model to name.
sframe_item_set_frame <- function(instrument, data, items, label = "item set") {
  items <- unique(as.character(items))
  if (length(items) == 0) {
    sframe_abort_validation(paste0("The ", label, " names no items."))
  }
  cols <- unique(unlist(lapply(items, function(i) {
    sframe_model_indicator_columns(instrument, i, label)
  }), use.names = FALSE))
  absent <- setdiff(cols, colnames(data))
  if (length(absent) > 0) {
    sframe_abort_validation(paste0(
      "The responses have no column for ", paste0("'", absent, "'", collapse = ", "), "."))
  }
  reverse <- intersect(cols, sframe_model_reverse_ids(instrument))
  pseudo <- list(id = label, items = cols, reverse_items = reverse)
  m <- withCallingHandlers(
    sframe_scale_matrix(data, instrument, pseudo, cols),
    message = function(msg) {
      msg$message <- sub("^Scale '[^']*'", paste0("The ", label), conditionMessage(msg))
      message(msg)
      invokeRestart("muffleMessage")
    })
  m <- as.data.frame(m, check.names = FALSE)
  n_total <- nrow(m)
  m <- m[stats::complete.cases(m), , drop = FALSE]
  rownames(m) <- NULL
  constant <- names(m)[vapply(m, function(v) length(unique(v)) < 2, logical(1))]
  if (length(constant) > 0) {
    sframe_abort_validation(paste0(
      "Item ", paste0("'", constant, "'", collapse = ", "),
      " has fewer than 2 distinct answers among the complete rows, so it carries no variance."))
  }
  if (ncol(m) < 3) {
    sframe_abort_validation(sprintf(
      "A %s needs at least 3 items, and this one has %d.", label, ncol(m)))
  }
  if (nrow(m) <= ncol(m)) {
    sframe_abort_validation(sprintf(
      "A %s of %d items needs more complete rows than items, and there are %d.",
      label, ncol(m), nrow(m)))
  }
  list(data = m, columns = cols, reversed = reverse, n_total = n_total, n_used = nrow(m))
}

# Run a psych function with its console chatter and warnings silenced.
sframe_psych_quiet <- function(expr) {
  out <- NULL
  invisible(utils::capture.output(type = "message", invisible(utils::capture.output(
    suppressWarnings(suppressMessages(out <- force(expr)))))))
  out
}

# KMO overall and per item, and Bartlett's test of sphericity, shared by PCA
# and EFA.
sframe_suitability <- function(x) {
  kmo <- sframe_psych_quiet(psych::KMO(x))
  bart <- sframe_psych_quiet(psych::cortest.bartlett(stats::cor(x), n = nrow(x)))
  list(
    kmo = as.numeric(kmo$MSA),
    kmo_items = data.frame(item = names(kmo$MSAi), kmo = as.numeric(kmo$MSAi),
                           stringsAsFactors = FALSE),
    bartlett = list(chisq = as.numeric(bart$chisq), df = as.integer(bart$df),
                    p = as.numeric(bart$p.value))
  )
}

sframe_suitability_apa <- function(s) {
  sprintf("KMO = %s, Bartlett's \u03c7\u00b2(%d) = %s, p %s",
          sframe_apa_number(s$kmo, bounded = TRUE), s$bartlett$df,
          formatC(s$bartlett$chisq, digits = 2, format = "f"),
          if (s$bartlett$p < .001) "< .001" else paste("=", sframe_p_cell(s$bartlett$p)))
}

# Items for a PCA or EFA: those named, or every item of the named scales, or
# every scale's items.
sframe_item_set_items <- function(instrument, items = NULL, scales = NULL) {
  if (length(items)) return(as.character(items))
  target <- instrument$scales %||% list()
  if (!is.null(scales)) target <- Filter(function(s) s$id %in% scales, target)
  unique(as.character(unlist(lapply(target, function(s) s$items))))
}

# A loadings matrix as a long table, with each item's primary factor and its
# largest cross-loading.
sframe_loadings_table <- function(L, prefix) {
  L <- as.matrix(L)
  colnames(L) <- paste0(prefix, seq_len(ncol(L)))
  out <- data.frame(item = rownames(L), L, check.names = FALSE, stringsAsFactors = FALSE)
  a <- abs(L)
  out$primary <- colnames(L)[apply(a, 1, which.max)]
  out$primary_loading <- apply(a, 1, max)
  out$cross_loading <- apply(a, 1, function(v) if (length(v) < 2) 0 else sort(v, decreasing = TRUE)[2])
  rownames(out) <- NULL
  out
}

#' Principal component analysis
#'
#' Summarises a set of items in fewer components and reports how much of
#' their variance the components keep. Components are weighted sums of the
#' observed items, so the result calls them components and claims no latent
#' cause behind them. For the common factors behind items, use
#' [sframe_efa()].
#'
#' The report gives the items' suitability (KMO overall and per item, and
#' Bartlett's test), every eigenvalue with the variance it explains, the
#' number of components retained under the declared rule with the other
#' rules beside it as evidence, and the component loadings. Loadings are
#' rotated only when `rotation` asks for it.
#'
#' Items are coded as [score_scales()] codes them: answers read
#' through the choice set, codes outside the set's scoring run missing, and
#' reverse-coded items reversed. Rows that answer every item are used.
#'
#' @param data A response data frame.
#' @param instrument An `sframe` object.
#' @param items Item ids. A matrix item stands for its rows. Defaults to the
#'   items of `scales`.
#' @param scales Scale ids whose items are analysed when `items` is `NULL`.
#'   Defaults to every scale.
#' @param ncomponents The number of components to retain. When given, it
#'   decides, and the rules are reported beside it.
#' @param retention The rule that decides the number of components when
#'   `ncomponents` is `NULL`: `"parallel"` (parallel analysis, components
#'   whose eigenvalue exceeds the mean of eigenvalues from random data of the
#'   same size) or `"kaiser"` (eigenvalues above 1).
#' @param rotation `"none"`, `"varimax"`, `"oblimin"` or `"promax"`.
#' @param scores Logical. Whether to return each complete row's component
#'   scores.
#' @param seed Seed for parallel analysis, so a rerun retains the same
#'   number.
#' @param thresholds Optional named list of declared thresholds. PCA has
#'   `kmo` (default .60).
#'
#' @return An `sframe_pca_result`, the shared model result: `measurement`
#'   holds `suitability`, `eigenvalues`, `retention`, `loadings` and, when
#'   asked, `scores`.
#' @export
#' @family Models and syntax functions
#' @examplesIf requireNamespace("psych", quietly = TRUE)
#' demo <- sframe_demo("factor_structure")
#' pc <- sframe_pca(demo$responses, demo$instrument)
#' pc$measurement$retention
sframe_pca <- function(data, instrument, items = NULL, scales = NULL,
                       ncomponents = NULL,
                       retention = c("parallel", "kaiser"),
                       rotation = c("none", "varimax", "oblimin", "promax"),
                       scores = FALSE, seed = 1L, thresholds = NULL) {
  sframe_check_instrument(instrument)
  retention <- rlang::arg_match(retention)
  rotation <- rlang::arg_match(rotation)
  sframe_require_psych("to run a principal component analysis")
  if (rotation %in% c("oblimin", "promax")) rlang::check_installed("GPArotation", reason = "for an oblique rotation")
  th <- sframe_model_thresholds("pca", thresholds)
  set <- sframe_item_set_frame(instrument, data, sframe_item_set_items(instrument, items, scales),
                               "principal component analysis")
  x <- set$data
  p <- ncol(x)
  suit <- sframe_suitability(x)
  ev <- eigen(stats::cor(x), symmetric = TRUE, only.values = TRUE)$values
  pa <- sframe_with_seed(seed, sframe_psych_quiet(
    psych::fa.parallel(x, fa = "pc", n.iter = 20, plot = FALSE)))
  sim <- as.numeric(pa$pc.sim)
  n_parallel <- {
    above <- ev > sim
    if (!above[1]) 0L else as.integer(which(!c(above, FALSE))[1] - 1L)
  }
  n_kaiser <- as.integer(sum(ev > 1))
  rule <- if (!is.null(ncomponents)) "declared" else retention
  k <- if (!is.null(ncomponents)) {
    as.integer(ncomponents)
  } else if (retention == "parallel") n_parallel else n_kaiser
  if (!is.null(ncomponents)) {
    if (length(ncomponents) != 1 || is.na(k) || k < 1L || k > p - 1L) {
      sframe_abort_validation(sprintf(
        "ncomponents must be a whole number from 1 to %d for %d items.", p - 1L, p))
    }
  }
  note <- if (k < 1L) {
    sprintf("%s retained no component, so 1 is reported.",
            if (rule == "parallel") "Parallel analysis" else "The Kaiser criterion")
  } else character(0)
  k <- max(1L, min(k, p - 1L))
  fit <- sframe_psych_quiet(psych::principal(x, nfactors = k, rotate = rotation, scores = scores))
  eig <- data.frame(component = paste0("PC", seq_len(p)), eigenvalue = ev,
                    proportion = ev / p, cumulative = cumsum(ev) / p,
                    random_mean = sim[seq_len(p)], retained = seq_len(p) <= k,
                    stringsAsFactors = FALSE)
  L <- unclass(fit$loadings)[, seq_len(k), drop = FALSE]
  load_tab <- sframe_loadings_table(L, "PC")
  checks <- sframe_model_check_row("kmo", "", suit$kmo, th$kmo)
  measurement <- list(
    suitability = suit,
    eigenvalues = eig,
    retention = list(rule = rule, retained = k, parallel = n_parallel, kaiser = n_kaiser),
    loadings = load_tab
  )
  if (isTRUE(scores)) {
    sc <- as.data.frame(fit$scores)
    names(sc) <- paste0("PC", seq_len(k))
    measurement$scores <- sc
  }
  rule_text <- switch(rule,
    declared = sprintf("The plan declared %d %s", k, if (k == 1) "component" else "components"),
    parallel = sprintf("Parallel analysis retained %d %s", k, if (k == 1) "component" else "components"),
    kaiser = sprintf("The Kaiser criterion retained %d %s", k, if (k == 1) "component" else "components"))
  apa <- sprintf("%s, which explained %s%% of the variance in %d items (%s). Parallel analysis suggested %d and the Kaiser criterion %d.",
                 rule_text, formatC(100 * eig$cumulative[k], digits = 1, format = "f"), p,
                 sframe_suitability_apa(suit), n_parallel, n_kaiser)
  sframe_new_model_result(
    "pca",
    status = "ok",
    estimation = list(method = "principal components", rotation = rotation,
                      retention = rule, seed = seed, parallel_iterations = 20L),
    data = list(n_total = set$n_total, n_used = set$n_used, missing = "listwise",
                reversed = set$reversed, indicators = list(items = set$columns)),
    checks = checks,
    measurement = measurement,
    diagnostics = list(notes = c(note, if (length(set$reversed)) paste0(
      "Reversed before analysis: ", paste(set$reversed, collapse = ", "), "."))),
    apa = apa,
    fit = fit
  )
}

#' Exploratory factor analysis
#'
#' Looks for the common factors behind a set of items. The report gives the
#' items' suitability (KMO and Bartlett's test), the evidence on the number
#' of factors (parallel analysis on common-factor eigenvalues, Velicer's
#' minimum average partial and the eigenvalues for a scree), the extraction
#' and rotation used, the pattern matrix, the structure matrix and factor
#' correlations for an oblique rotation, and each item's communality and
#' uniqueness. An item with a cross-loading at or above the declared floor
#' is flagged. A Heywood case, an item whose communality reaches 1, makes the
#' solution inadmissible, and the result says so in place of estimates.
#'
#' Items are coded as [score_scales()] codes them, and rows that
#' answer every item are used. [sframe_efa_solution()] keeps its earlier
#' behaviour.
#'
#' @inheritParams sframe_pca
#' @param nfactors The number of factors. When given, it decides.
#' @param retention The rule that decides the number of factors when
#'   `nfactors` is `NULL`: `"parallel"` (parallel analysis on common-factor
#'   eigenvalues), `"map"` (Velicer's minimum average partial) or `"kaiser"`.
#' @param extraction `"minres"`, `"ml"` or `"pa"` (principal axis).
#' @param rotation `"oblimin"` (the default, so factor correlations are
#'   reported), `"promax"`, `"varimax"` or `"none"`.
#' @param thresholds Optional named list of declared thresholds: `kmo`
#'   (.60), `loading` (.40, an item's primary loading) and `cross_loading`
#'   (.30).
#'
#' @return An `sframe_efa_result`, the shared model result: `measurement`
#'   holds `suitability`, `factor_evidence`, `retention`, `pattern`,
#'   `structure`, `factor_correlations` and `communalities`.
#' @export
#' @family Models and syntax functions
#' @examplesIf requireNamespace("psych", quietly = TRUE) && requireNamespace("GPArotation", quietly = TRUE)
#' demo <- sframe_demo("factor_structure")
#' fa <- sframe_efa(demo$responses, demo$instrument)
#' fa$measurement$retention
sframe_efa <- function(data, instrument, items = NULL, scales = NULL,
                       nfactors = NULL,
                       retention = c("parallel", "map", "kaiser"),
                       extraction = c("minres", "ml", "pa"),
                       rotation = c("oblimin", "promax", "varimax", "none"),
                       seed = 1L, thresholds = NULL) {
  sframe_check_instrument(instrument)
  retention <- rlang::arg_match(retention)
  extraction <- rlang::arg_match(extraction)
  rotation <- rlang::arg_match(rotation)
  sframe_require_psych("to run an exploratory factor analysis")
  if (rotation %in% c("oblimin", "promax")) rlang::check_installed("GPArotation", reason = "for an oblique rotation")
  th <- sframe_model_thresholds("efa", thresholds)
  set <- sframe_item_set_frame(instrument, data, sframe_item_set_items(instrument, items, scales),
                               "exploratory factor analysis")
  x <- set$data
  p <- ncol(x)
  suit <- sframe_suitability(x)
  ev <- eigen(stats::cor(x), symmetric = TRUE, only.values = TRUE)$values
  pa <- sframe_with_seed(seed, sframe_psych_quiet(
    psych::fa.parallel(x, fa = "fa", fm = extraction, n.iter = 20, plot = FALSE)))
  fa_obs <- as.numeric(pa$fa.values)
  fa_sim <- as.numeric(pa$fa.sim)
  n_parallel <- {
    above <- fa_obs > fa_sim
    if (!above[1]) 0L else as.integer(which(!c(above, FALSE))[1] - 1L)
  }
  max_map <- max(1L, min(8L, p - 2L))
  map <- as.numeric(sframe_psych_quiet(psych::vss(x, n = max_map, rotate = "none", fm = extraction,
                                                  plot = FALSE))$map)
  n_map <- as.integer(which.min(map))
  n_kaiser <- as.integer(sum(ev > 1))
  rule <- if (!is.null(nfactors)) "declared" else retention
  k <- if (!is.null(nfactors)) as.integer(nfactors) else switch(retention,
    parallel = n_parallel, map = n_map, kaiser = n_kaiser)
  # The most factors that leave the model with non-negative degrees of freedom.
  k_max <- max(1L, max(which(vapply(seq_len(p), function(j) ((p - j)^2 - (p + j)) / 2 >= 0, logical(1)))))
  if (!is.null(nfactors)) {
    if (length(nfactors) != 1 || is.na(k) || k < 1L || k > k_max) {
      sframe_abort_validation(sprintf(
        "nfactors must be a whole number from 1 to %d for %d items, so the model keeps non-negative degrees of freedom.",
        k_max, p))
    }
  }
  note <- if (k < 1L) {
    sprintf("%s retained no factor, so 1 is reported.", switch(rule,
      parallel = "Parallel analysis", map = "The minimum average partial", kaiser = "The Kaiser criterion"))
  } else character(0)
  k <- max(1L, min(k, k_max))
  # The rotation runs to full convergence. GPArotation stops at 1e-5 by
  # default, so a loading near 0 then differs by platform in its 5th digit.
  fit <- if (rotation %in% c("oblimin", "varimax") && k > 1L) {
    sframe_psych_quiet(psych::fa(x, nfactors = k, fm = extraction, rotate = rotation,
                                 eps = 1e-10, maxit = 10000))
  } else {
    sframe_psych_quiet(psych::fa(x, nfactors = k, fm = extraction, rotate = rotation))
  }
  evidence <- data.frame(
    factor = seq_len(p), eigenvalue = ev, fa_eigenvalue = fa_obs[seq_len(p)],
    random_mean = fa_sim[seq_len(p)],
    map = c(map, rep(NA_real_, p - length(map)))[seq_len(p)],
    stringsAsFactors = FALSE)
  communality <- as.numeric(fit$communality)
  heywood <- names(fit$communality)[communality >= 1 - 1e-6]
  pattern <- sframe_loadings_table(unclass(fit$loadings)[, seq_len(k), drop = FALSE], "F")
  oblique <- rotation %in% c("oblimin", "promax") && k > 1
  structure_tab <- if (oblique && !is.null(fit$Structure)) {
    sframe_loadings_table(unclass(fit$Structure)[, seq_len(k), drop = FALSE], "F")
  } else NULL
  phi <- if (oblique && !is.null(fit$Phi)) {
    ph <- as.matrix(fit$Phi)
    dimnames(ph) <- list(paste0("F", seq_len(k)), paste0("F", seq_len(k)))
    ph
  } else NULL
  comm <- data.frame(item = names(fit$communality), communality = communality,
                     uniqueness = as.numeric(fit$uniquenesses), stringsAsFactors = FALSE)
  checks <- rbind(
    sframe_model_check_row("kmo", "", suit$kmo, th$kmo),
    do.call(rbind, lapply(seq_len(nrow(pattern)), function(i)
      sframe_model_check_row("loading", pattern$item[i], pattern$primary_loading[i], th$loading))),
    if (k > 1) do.call(rbind, lapply(seq_len(nrow(pattern)), function(i)
      sframe_model_check_row("cross_loading", pattern$item[i], pattern$cross_loading[i],
                             th$cross_loading)))
  )
  measurement <- list(
    suitability = suit,
    factor_evidence = evidence,
    retention = list(rule = rule, retained = k, parallel = n_parallel, map = n_map,
                     kaiser = n_kaiser),
    pattern = pattern,
    structure = structure_tab,
    factor_correlations = phi,
    communalities = comm
  )
  status <- "ok"
  err <- NULL
  if (length(heywood)) {
    status <- "inadmissible"
    err <- sprintf("The solution is inadmissible: %s %s a communality of 1 or more (a Heywood case). Try fewer factors, another extraction method, or look at the %s.",
                   paste0("'", heywood, "'", collapse = ", "),
                   if (length(heywood) == 1) "has" else "have",
                   if (length(heywood) == 1) "item" else "items")
  }
  rule_text <- switch(rule,
    declared = sprintf("The plan declared %d %s", k, if (k == 1) "factor" else "factors"),
    parallel = sprintf("Parallel analysis retained %d %s", k, if (k == 1) "factor" else "factors"),
    map = sprintf("The minimum average partial retained %d %s", k, if (k == 1) "factor" else "factors"),
    kaiser = sprintf("The Kaiser criterion retained %d %s", k, if (k == 1) "factor" else "factors"))
  extraction_text <- c(minres = "minimum residual", ml = "maximum likelihood",
                       pa = "principal axis")[[extraction]]
  apa <- sprintf("%s, extracted by %s with %s rotation from %d items (%s). Parallel analysis suggested %d, the minimum average partial %d and the Kaiser criterion %d.",
                 rule_text, extraction_text,
                 if (rotation == "none") "no" else rotation, p, sframe_suitability_apa(suit),
                 n_parallel, n_map, n_kaiser)
  sframe_new_model_result(
    "efa",
    status = status,
    estimation = list(method = "common factor", extraction = extraction, rotation = rotation,
                      retention = rule, seed = seed, parallel_iterations = 20L),
    data = list(n_total = set$n_total, n_used = set$n_used, missing = "listwise",
                reversed = set$reversed, indicators = list(items = set$columns)),
    checks = checks,
    measurement = measurement,
    diagnostics = list(error = err,
                       notes = c(note, if (length(set$reversed)) paste0("Reversed before analysis: ",
                                                                        paste(set$reversed, collapse = ", "), "."))),
    apa = apa,
    fit = fit
  )
}
