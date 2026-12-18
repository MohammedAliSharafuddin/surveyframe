# tests/testthat/test-demo-results-parity.R
#
# Every demo ships <demo>_results.csv, the numbers
# surveyframe produced, so a reader can check them in other software. Nothing
# compared those snapshots with what the package computes, so a corrected
# statistic left a stale reference result shipping beside it.
#
# Slow, since it runs every demo's plan, so skipped on CRAN. A block whose
# method needs an optional package absent here is skipped, as the generator
# skips it.

skip_on_cran()

# The shipped results come from R 4.6. Before R 4.6.0, wilcox.test() gives
# no exact p value when the data hold ties, so the Mann-Whitney and Wilcoxon
# signed-rank p values and the intervals that rest on them differ there
# (two_group RQ2 p .008 and .009, small_sample RQ1 p .028 and .031, paired
# RQ2 pseudomedian -7.50 and -8.50).
demo_parity_exact_rows <- function(method, quantity) {
  method %in% c("mann_whitney", "wilcoxon_pair") &
    grepl("^(apa|p|p_method|pseudomedian|hl_shift|hl_conf_int|conf_int)( |$)", quantity)
}

# The shipped rows that differ from what the package computes now, among
# the rows `keep` selects from each demo's method and quantity.
demo_parity_mismatches <- function(keep) {
  dir <- sframe_demo_dir()
  idx <- sframe_demo_index()
  mismatches <- character(0)
  for (name in idx$name) {
    shipped_path <- file.path(dir, paste0(name, "_results.csv"))
    if (!file.exists(shipped_path)) next
    shipped <- utils::read.csv(shipped_path, colClasses = "character",
                               na.strings = "", check.names = FALSE)
    demo <- suppressWarnings(sframe_demo(name))
    res <- suppressWarnings(run_analysis_plan(demo$responses, demo$instrument))
    now <- sframe_demo_results_table(res)
    now$value <- as.character(now$value)
    absent <- vapply(res, function(b) !is.null(b$error) &&
      grepl("install|not installed|requires the|cannot be loaded|is required",
            b$error, ignore.case = TRUE), logical(1))
    skip_blocks <- names(res)[absent]
    key <- function(d) paste(d$block, d$quantity, sep = " | ")
    s <- shipped[!shipped$block %in% skip_blocks, ]
    n <- now[!now$block %in% skip_blocks, ]
    s_method <- if ("method" %in% names(s)) s$method else rep(NA_character_, nrow(s))
    n_method <- s_method[match(n$block, s$block)]
    s <- s[keep(s_method, s$quantity), , drop = FALSE]
    n <- n[keep(n_method, n$quantity), , drop = FALSE]
    diff_keys <- union(setdiff(key(s), key(n)), setdiff(key(n), key(s)))
    both <- intersect(key(s), key(n))
    shipped_value <- s$value[match(both, key(s))]
    current_value <- n$value[match(both, key(n))]
    # R 4.7.0 ranks zero differences in the paired Wilcoxon test by Pratt's
    # rule, and surveyframe reports wilcox.test()'s V, so a demo with tied
    # pairs gives a different V there (paired: 156 shipped from R 4.6, 190 on
    # R-devel). z, p, r and both intervals are unchanged, so V alone is set
    # aside for this method on R 4.7.0 and later.
    if (getRversion() >= "4.7.0" && "method" %in% names(s)) {
      wsr <- s$method[match(both, key(s))] %in% "wilcoxon_pair"
      drop_v <- function(x) gsub("[TV] = [0-9.]+", "T = (R version)", x)
      shipped_value[wsr] <- drop_v(shipped_value[wsr])
      current_value[wsr] <- drop_v(current_value[wsr])
      v_rows <- wsr & s$quantity[match(both, key(s))] %in% "V"
      shipped_value[v_rows] <- current_value[v_rows]
    }
    both_numeric <- !is.na(suppressWarnings(as.numeric(shipped_value))) &
      !is.na(suppressWarnings(as.numeric(current_value)))
    equal_value <- (!is.na(shipped_value) & !is.na(current_value) &
                    shipped_value == current_value) |
      (is.na(shipped_value) & is.na(current_value))
    if (any(both_numeric)) {
      equal_value[both_numeric] <- mapply(
        function(x, y) isTRUE(all.equal(as.numeric(x), as.numeric(y),
                                        tolerance = 1e-4)),
        shipped_value[both_numeric], current_value[both_numeric]
      )
    }
    changed <- both[!equal_value]
    changed <- changed[!is.na(changed)]
    for (k in c(diff_keys, changed)) {
      mismatches <- c(mismatches, sprintf("%s: %s | shipped %s | now %s", name, k,
        s$value[match(k, key(s))], n$value[match(k, key(n))]))
    }
  }
  mismatches
}

test_that("Every shipped demo result matches what the package computes now", {
  exact <- if (getRversion() < "4.6.0") demo_parity_exact_rows else function(m, q) FALSE
  keep <- function(method, quantity) !exact(method, quantity)
  expect_identical(demo_parity_mismatches(keep), character(0))
})

test_that("The shipped Wilcoxon exact p values match on R 4.6.0 and later", {
  skip_if(getRversion() < "4.6.0",
          "Before R 4.6.0, wilcox.test() gives no exact p value with ties, and the shipped results come from R 4.6.")
  expect_identical(demo_parity_mismatches(demo_parity_exact_rows), character(0))
})

test_that("Demo snapshots omit platform-dependent network coordinates", {
  res <- list(RQ1 = list(
    block_id = "RQ1",
    test = "co_occurrence_network",
    table = data.frame(term = c("a", "b"), frequency = c(3L, 2L),
                       cluster = c(1L, 1L), x = c(0.1, 0.2), y = c(0.3, 0.4))
  ))

  snapshot <- sframe_demo_results_table(res)

  expect_true(all(c("frequency [1]", "cluster [1]") %in% snapshot$quantity))
  expect_false(any(grepl("^[xy] ", snapshot$quantity)))
})
