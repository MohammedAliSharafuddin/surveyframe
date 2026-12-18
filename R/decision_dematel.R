# R/decision_dematel.R
# DEMATEL (Decision Making Trial and Evaluation Laboratory): the computation
# helper, its runner, and a dedicated prominence-vs-relation plot. DEMATEL
# takes a square directed influence matrix over the criteria themselves (no
# alternatives, no weights) and classifies each criterion as a net cause or
# a net effect, so its shape does not fit `sframe_check_decision_input()` or
# `sframe_resolve_decision_inputs()` in R/decision_methods.R, both built for
# a rectangular alternatives x criteria matrix with weights. This file keeps
# its own small validator and resolver instead of force-fitting the TOPSIS
# shape onto it.

# ---------------------------------------------------------------------------
# Input validation
# ---------------------------------------------------------------------------

# A DEMATEL direct-influence matrix is square, has a zero diagonal (a
# criterion does not influence itself), and its off-diagonal entries are
# non-negative (the "influence" comparison scale is unsigned, 0-4). Unlike
# `sframe_check_decision_input()` there are no weights or criteria_types to
# check, and no minimum of 2 rows distinct from columns since row count and
# column count are the same number.
sframe_check_dematel_input <- function(x) {
  if (!is.matrix(x) || !is.numeric(x)) {
    return(list(error = "The influence matrix must be a numeric matrix."))
  }
  if (nrow(x) != ncol(x)) {
    return(list(error = sprintf(
      "The influence matrix must be square. Got %s and %s.",
      sframe_count_noun(nrow(x), "row"), sframe_count_noun(ncol(x), "column")
    )))
  }
  if (nrow(x) < 2) {
    return(list(error = "DEMATEL needs at least 2 criteria."))
  }
  if (anyNA(x)) {
    return(list(error = "The influence matrix contains missing values."))
  }
  if (any(x < 0)) {
    return(list(error = "The influence matrix must be non-negative."))
  }
  note <- NULL
  if (any(diag(x) != 0)) {
    note <- "The diagonal was non-zero and has been set to 0."
    diag(x) <- 0
  }
  list(matrix = x, note = note)
}

# ---------------------------------------------------------------------------
# DEMATEL computation
# ---------------------------------------------------------------------------

#' The DEMATEL total-relation classification
#'
#' Normalises the direct-influence matrix `x` by the larger of its greatest
#' row sum and its greatest column sum (the standard DEMATEL normalisation,
#' which keeps the Neumann series `N + N^2 + N^3 + ...` convergent), then
#' solves the total-relation matrix `T = N(I - N)^-1` in closed form. This
#' avoids truncating the series. `D` is each criterion's row sum of `T`
#' (how much it influences the others, direct and indirect combined) and `R`
#' its column sum (how much it is influenced). Prominence `D + R` is overall
#' involvement in the system, while relation `D - R` is net direction,
#' positive for a net cause and negative or zero for a net effect. The
#' threshold is the arithmetic mean of every entry of `T`: relations at or
#' above it are considered significant enough to draw in an influence
#' diagram.
#'
#' The series converges only when the spectral radius of `N` is below 1.
#' Normalisation keeps the radius at or below 1, and it equals 1 when criteria
#' influence each other in a closed group with equal totals. That case returns
#' an `error` explaining it. The function returns that error in place of a
#' truncated series.
#'
#' @param x A square numeric matrix of direct influence, zero diagonal.
#' @return A list with `normalised` (N), `total_relation` (T), `D`, `R`,
#'   `prominence` (D + R), `relation` (D - R), `threshold` (mean of T) and
#'   `role` (a character vector, `"cause"` where relation > 0, else
#'   `"effect"`).
#' @keywords internal
#' @examples
#' influence <- matrix(c(0, 2, 1, 0), nrow = 2, byrow = TRUE,
#'                     dimnames = list(c("cost", "quality"),
#'                                     c("cost", "quality")))
#' compute <- getFromNamespace("sframe_dematel_compute", "surveyframe")
#' result <- compute(influence)
#' result[c("prominence", "relation", "role")]
sframe_dematel_compute <- function(x) {
  n <- nrow(x)
  max_sum <- max(max(rowSums(x)), max(colSums(x)))
  normalised <- if (max_sum > 0) x / max_sum else x
  # The total relation N + N^2 + ... exists only when the spectral radius of N
  # is below 1. Dividing by the largest row or column sum keeps it at or below
  # 1, and it reaches 1 whenever a group of criteria influence each other with
  # equal row sums, as rows (0, 1) and (1, 0) do. Checked before inverting.
  radius <- max(Mod(eigen(normalised, only.values = TRUE)$values))
  if (radius >= 1 - 1e-9) {
    return(list(error = sprintf(paste0(
      "DEMATEL's total relation is undefined for this matrix: after ",
      "normalisation its spectral radius is %.3f, so the influence series ",
      "N + N^2 + ... does not converge. This happens when criteria influence ",
      "each other in a closed group with equal totals."), radius)))
  }
  total_relation <- normalised %*% solve(diag(n) - normalised)
  dimnames(total_relation) <- dimnames(x)

  D <- rowSums(total_relation)
  R <- colSums(total_relation)
  prominence <- D + R
  relation <- D - R
  # Relations within rounding of 0 are exactly 0, so a symmetric system has no
  # causes, where floating-point residue once made one.
  relation[abs(relation) < 1e-9 * max(1, max(abs(D)))] <- 0
  threshold <- mean(total_relation)
  role <- ifelse(relation > 0, "cause", "effect")
  names(role) <- rownames(x)

  list(
    direct         = x,
    normalised     = normalised,
    total_relation = total_relation,
    D              = D,
    R              = R,
    prominence     = prominence,
    relation       = relation,
    threshold      = threshold,
    role           = role
  )
}

# ---------------------------------------------------------------------------
# Input resolution
# ---------------------------------------------------------------------------

# Resolves the square directed influence matrix DEMATEL needs, following the
# same two-source order as the rest of the decision family (researcher-
# supplied options first, a collected role second, a typed error naming what
# is missing third), but over an `influence_items` or `pairwise` role in place of
# `performance_items`/`weights_item`, since DEMATEL has neither alternatives
# nor weights.
sframe_resolve_dematel_matrix <- function(data, roles, options, instrument) {
  options <- options %||% list()
  notes <- character(0)

  if (!is.null(options[["matrix"]])) {
    m <- options[["matrix"]]
    if (is.data.frame(m)) {
      # A data.frame is also is.list()==TRUE, but its list elements are
      # columns, not rows: unlist()-ing it the way a genuine list-of-rows is
      # unlisted below would silently transpose the matrix (same failure
      # mode fixed in sframe_decision_options(), R/decision_data.R).
      m <- as.matrix(m)
      storage.mode(m) <- "double"
    } else if (is.list(m)) {
      widths <- vapply(m, length, integer(1))
      if (length(unique(widths)) > 1) {
        return(list(error = sprintf(
          paste0("`options$matrix` rows have differing lengths (%s). A ",
                 "DEMATEL matrix must be square."),
          paste(widths, collapse = ", ")
        )))
      }
      m <- matrix(suppressWarnings(as.numeric(unlist(m, use.names = FALSE))),
                  nrow = length(m), byrow = TRUE)
    } else {
      m <- as.matrix(m)
      storage.mode(m) <- "double"
    }
    criteria <- as.character(options[["criteria"]] %||% character(0))
    if (length(criteria) == 0) criteria <- paste0("C", seq_len(ncol(m)))
    if (length(criteria) != nrow(m) || length(criteria) != ncol(m)) {
      return(list(error = sprintf(
        paste0("`options$criteria` names %s but ",
               "`options$matrix` is %d x %d. DEMATEL needs a square matrix ",
               "with one row and one column per criterion."),
        sframe_count_noun(length(criteria), "criterion", "criteria"), nrow(m), ncol(m)
      )))
    }
    dimnames(m) <- list(criteria, criteria)
    return(list(matrix = m, source = "supplied", notes = notes))
  }

  # Second source: 1 matrix item per factor, each rating its factor's
  # influence on the others (sframe_influence_matrix()).
  influence_items <- sframe_role_values(roles, "influence_items")
  influence_items <- influence_items[nzchar(influence_items)]
  if (length(influence_items) > 0) {
    im <- sframe_influence_matrix(data, instrument, influence_items)
    notes <- c(notes, sprintf(
      "Influence matrix A: mean of %s, from %s, 1 per factor%s.",
      sframe_count_noun(im$n_respondents, "respondent"),
      sframe_count_noun(length(im$items), "matrix item"),
      if (im$n_dropped > 0) {
        sprintf(", with %d dropped for a missing or out of range answer",
                im$n_dropped)
      } else ""
    ))
    return(list(matrix = im$matrix, source = "collected", notes = notes,
                n_respondents = im$n_respondents, n_dropped = im$n_dropped,
                respondent_matrices = im$matrices))
  }

  pairwise_item <- sframe_role_values(roles, "pairwise")
  pairwise_item <- pairwise_item[nzchar(pairwise_item)]
  if (length(pairwise_item) == 0) {
    return(list(error = paste0(
      "DEMATEL needs a directed influence matrix. Supply `options$matrix` ",
      "with `options$criteria`, declare an `influence_items` role naming 1 ",
      "matrix item per factor, or declare a `pairwise` role naming a ",
      "pairwise_comparison item with `comparison_scale = \"influence\"`."
    )))
  }
  item <- sframe_decision_item(instrument, pairwise_item[1],
                               "pairwise_comparison")
  scale <- item$comparison_scale %||% "saaty"
  if (!identical(scale, "influence")) {
    return(list(error = sprintf(
      paste0("Item '%s' uses the \"%s\" comparison scale. DEMATEL needs a ",
             "pairwise_comparison item declared with ",
             "`comparison_scale = \"influence\"`."),
      pairwise_item[1], scale
    )))
  }
  assembly <- sframe_assemble_pairwise(data, instrument, pairwise_item[1])
  agg <- sframe_aggregate_judgements(assembly, method = "arithmetic")
  notes <- c(notes, sprintf(
    "Influence matrix A: mean of %s on %s%s.",
    sframe_count_noun(agg$n_respondents, "respondent"),
    sframe_question_text(instrument, pairwise_item[1]),
    if (agg$n_dropped > 0) {
      sprintf(", with %d dropped as incomplete or out of range",
              agg$n_dropped)
    } else ""
  ))
  list(matrix = agg$matrix, source = "collected", notes = notes,
       n_respondents = agg$n_respondents, n_dropped = agg$n_dropped,
       respondent_matrices = tryCatch(sframe_align_judgement_matrices(assembly$matrices),
                                      error = function(e) NULL))
}

# Li and Tzeng's (2009) maximum mean de-entropy (MMDE) threshold, a check on
# the mean threshold. The n^2 cells of T are sorted from the largest, and for
# the first t cells the dispatching factors (the rows) are counted. Their
# mean de-entropy, (ln N - H) / N for N distinct factors with entropy H, is
# largest at some t, which fixes a set of dispatching factors. The same is
# done for the receiving factors (the columns). The threshold is the value of
# the first cell by which both sets have appeared.
sframe_dematel_mmde <- function(tr) {
  n <- nrow(tr)
  ord <- order(-as.numeric(tr))
  values <- as.numeric(tr)[ord]
  dispatch <- as.integer(row(tr))[ord]
  receive <- as.integer(col(tr))[ord]
  top_set <- function(nodes) {
    mde <- vapply(seq_along(nodes), function(t) {
      counts <- tabulate(nodes[seq_len(t)], n)
      counts <- counts[counts > 0]
      p <- counts / t
      (log(length(counts)) + sum(p * log(p))) / length(counts)
    }, numeric(1))
    unique(nodes[seq_len(which.max(mde))])
  }
  d_set <- top_set(dispatch)
  r_set <- top_set(receive)
  u <- which(vapply(seq_along(values), function(k)
    all(d_set %in% dispatch[seq_len(k)]) && all(r_set %in% receive[seq_len(k)]),
    logical(1)))[1]
  list(threshold = values[u], dispatch = rownames(tr)[d_set], receive = colnames(tr)[r_set])
}

# Leave-one-respondent-out: DEMATEL on the mean of every respondent matrix
# but 1, for each respondent in turn. Kendall's tau compares each run's
# prominence with the full panel's, and the roles that change are counted.
# Needs at least 3 respondents, and none is named: they are numbered in the
# order of the data.
sframe_dematel_leave_one_out <- function(matrices, fit) {
  k <- length(matrices)
  if (k < 3) return(NULL)
  rows <- lapply(seq_len(k), function(i) {
    a <- Reduce(`+`, matrices[-i]) / (k - 1)
    f <- tryCatch(sframe_dematel_compute(a), error = function(e) list(error = TRUE))
    if (!is.null(f$error)) return(c(NA_real_, NA_real_))
    tau <- suppressWarnings(stats::cor(as.numeric(fit$prominence), as.numeric(f$prominence),
                                       method = "kendall"))
    c(tau, sum(f$role != fit$role))
  })
  out <- data.frame(Respondent = as.character(seq_len(k)),
                    tau = vapply(rows, `[`, numeric(1), 1),
                    changed = vapply(rows, `[`, numeric(1), 2),
                    stringsAsFactors = FALSE)
  names(out)[2:3] <- c("Kendall's \u03c4", "Roles changed")
  out
}

# ---------------------------------------------------------------------------
# DEMATEL runner
# ---------------------------------------------------------------------------

sframe_run_dematel <- function(data, roles, options, instrument) {
  resolved <- sframe_resolve_dematel_matrix(data, roles, options, instrument)
  if (!is.null(resolved$error)) {
    return(list(test = "dematel", error = resolved$error))
  }
  checked <- sframe_check_dematel_input(resolved$matrix)
  if (!is.null(checked$error)) {
    return(list(test = "dematel", error = checked$error))
  }
  fit <- sframe_dematel_compute(checked$matrix)
  if (!is.null(fit$error)) {
    return(list(test = "dematel", error = fit$error))
  }

  criteria <- rownames(checked$matrix)
  mmde <- tryCatch(sframe_dematel_mmde(fit$total_relation), error = function(e) NULL)
  loo <- tryCatch(sframe_dematel_leave_one_out(resolved$respondent_matrices, fit),
                  error = function(e) NULL)
  order_by_prominence <- order(fit$prominence, decreasing = TRUE)
  table <- data.frame(
    Criterion  = criteria[order_by_prominence],
    D          = as.numeric(fit$D)[order_by_prominence],
    R          = as.numeric(fit$R)[order_by_prominence],
    prom       = as.numeric(fit$prominence)[order_by_prominence],
    rel        = as.numeric(fit$relation)[order_by_prominence],
    Role       = fit$role[order_by_prominence],
    stringsAsFactors = FALSE
  )
  names(table)[4:5] <- c("D + R", "D \u2212 R")
  # Given and received influence can exceed 1, so every number keeps its
  # leading zero.
  table <- sframe_decision_table(table, unbounded = c("D", "R", "D + R", "D \u2212 R"))
  # Relations between 2 criteria at or above the threshold, the ones an influence
  # map draws.
  tr <- fit$total_relation
  off <- row(tr) != col(tr)
  n_above <- sum(tr[off] >= fit$threshold)

  causes <- criteria[fit$role == "cause"]
  notes <- c(resolved$notes, checked$note)
  # The strongest cause is named only when one exists, and every criterion
  # tied at the top is named. which.max() picked the first criterion even
  # when every net relation was 0.
  cause_sentence <- if (length(causes) == 0) {
    "No criterion had a net causal role (D \u2212 R above 0)."
  } else {
    top <- criteria[fit$relation == max(fit$relation)]
    sprintf("Of these, %s had the strongest net causal role (D \u2212 R = %.3f), and %d of %d criteria were net causes overall.",
            sframe_and_list(sframe_decision_names(top)), max(fit$relation), length(causes),
            length(criteria))
  }
  threshold_sentence <- sprintf(
    "Of the %d relations between criteria, %d were at or above the threshold of %.3f, the mean of the total-relation matrix.",
    sum(off), n_above, fit$threshold)
  table_note <- paste(c(
    sprintf(paste0("Prominence D + R runs %s and relation D \u2212 R %s, a cause above 0. ",
                   "D %s and R %s are the row and column sums of T. Threshold %.3f, the mean of T."),
            sframe_decision_range(fit$prominence), sframe_decision_range(fit$relation),
            sframe_decision_range(fit$D), sframe_decision_range(fit$R), fit$threshold),
    if (length(mmde$threshold) && !is.na(mmde$threshold))
      sprintf("MMDE threshold %.3f (Li & Tzeng, 2009).", mmde$threshold),
    sframe_decision_kept_notes(notes)), collapse = " ")

  sframe_decision_with_steps(list(
    test           = "dematel",
    apa            = sprintf("DEMATEL classified %d criteria by total relation. %s %s",
                             length(criteria), cause_sentence, threshold_sentence),
    prompt         = paste0(
      "Report cause and effect roles together, not prominence alone: a ",
      "criterion can be central to the system (high D + R) while being a ",
      "net effect (D - R <= 0) driven by the others. Relations at or above ",
      "the mean threshold are the ones drawn in an influence diagram. The ",
      "threshold is a display convention, the mean of the total relation ",
      "matrix, and it carries no test of which relations are real."
    ),
    table          = table,
    criteria       = criteria,
    D              = fit$D,
    R              = fit$R,
    prominence     = fit$prominence,
    relation       = fit$relation,
    role           = fit$role,
    threshold      = fit$threshold,
    total_relation = fit$total_relation,
    normalised     = fit$normalised,
    matrix_source  = resolved$source,
    n_above_threshold = n_above,
    mmde_threshold = mmde$threshold,
    leave_one_out  = loo,
    n_respondents  = resolved$n_respondents,
    computed       = fit,
    table_note     = table_note,
    figure_note    = sprintf(
      "Triangles: causes. Circles: effects. Arrows: relations at or above %.3f.", fit$threshold),
    notes          = notes[!vapply(notes, is.null, logical(1))]
  ))
}

# ---------------------------------------------------------------------------
# Plot: prominence vs relation
# ---------------------------------------------------------------------------

#' Prominence-relation scatter for a DEMATEL result
#'
#' The dedicated DEMATEL chart: 1 point per criterion, prominence (D + R)
#' on x and relation (D - R) on y, with a horizontal quadrant line at
#' relation = 0 separating causes (above) from effects (below). Causes are
#' triangles and effects circles, so the 2 roles stay apart in greyscale,
#' and an arrow runs from a criterion to each criterion it influences at or
#' above the threshold, the mean of the total-relation matrix. This is
#' deliberately a different shape from [sframe_plot_decision_ranking()]:
#' DEMATEL classifies criteria on 2 axes. It produces a causal map in place
#' of a single ranked score, so a ranking chart would misrepresent it.
#'
#' @param result A `dematel` result list from [run_analysis_plan()], carrying
#'   `prominence`, `relation` and `criteria`, and `total_relation` and
#'   `threshold` for the arrows.
#' @param palette One of `"web"` (brand colours) or `"print"` (black, grey and
#'   white). See [theme_surveyframe()].
#' @return A ggplot2 object, or `NULL` when the result lacks the DEMATEL
#'   fields to plot.
#' @export
#' @seealso [sframe_plot_decision_ranking()]
#' @examples
#' \donttest{
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   demo <- sframe_demo("mcdm_choice")
#'   res <- run_analysis_plan(demo$responses, demo$instrument)
#'   sframe_plot_dematel_influence(res$RQ3)
#' }
#' }
#' @family Model and decision charts
sframe_plot_dematel_influence <- function(result, palette = c("web", "print")) {
  rlang::check_installed("ggplot2", reason = "to plot DEMATEL influence.")
  palette <- match.arg(palette)
  brand <- sframe_brand(palette)

  if (is.null(result$prominence) || is.null(result$relation) ||
      is.null(result$criteria) ||
      length(result$prominence) != length(result$criteria) ||
      length(result$relation) != length(result$criteria)) {
    return(NULL)
  }

  df <- data.frame(
    label      = as.character(result$criteria),
    prominence = as.numeric(result$prominence),
    relation   = as.numeric(result$relation),
    role       = as.character(result$role %||%
      ifelse(as.numeric(result$relation) > 0, "cause", "effect")),
    stringsAsFactors = FALSE
  )
  df <- df[!is.na(df$prominence) & !is.na(df$relation), , drop = FALSE]
  if (nrow(df) == 0) return(NULL)
  df$role <- factor(ifelse(df$role == "cause", "Cause", "Effect"), levels = c("Cause", "Effect"))

  # Arrows for the relations between 2 criteria at or above the threshold,
  # from the criterion that influences to the one influenced, stopping short
  # of both points.
  edges <- data.frame(x = numeric(0), y = numeric(0), xend = numeric(0), yend = numeric(0))
  tr <- result$total_relation
  if (is.matrix(tr) && length(result$threshold) && nrow(tr) == nrow(df)) {
    ij <- which(tr >= result$threshold & row(tr) != col(tr), arr.ind = TRUE)
    xr <- diff(range(df$prominence)); yr <- diff(range(df$relation))
    xr <- if (xr > 0) xr else 1; yr <- if (yr > 0) yr else 1
    if (nrow(ij)) edges <- do.call(rbind, lapply(seq_len(nrow(ij)), function(k) {
      a <- ij[k, 1]; b <- ij[k, 2]
      d <- c((df$prominence[b] - df$prominence[a]) / xr, (df$relation[b] - df$relation[a]) / yr)
      u <- d / sqrt(sum(d^2)) * 0.07
      # A pair that influences each other both ways is drawn as 2 arrows
      # side by side.
      sh <- if (tr[b, a] >= result$threshold) c(-u[2], u[1]) * 0.35 else c(0, 0)
      data.frame(x = df$prominence[a] + (u[1] + sh[1]) * xr, y = df$relation[a] + (u[2] + sh[2]) * yr,
                 xend = df$prominence[b] + (sh[1] - u[1]) * xr, yend = df$relation[b] + (sh[2] - u[2]) * yr)
    }))
  }

  ggplot2::ggplot(df, ggplot2::aes(x = .data$prominence, y = .data$relation)) +
    ggplot2::geom_hline(yintercept = 0, colour = brand$muted,
                        linewidth = 0.4, linetype = "dashed") +
    ggplot2::geom_segment(data = edges,
                          ggplot2::aes(x = .data$x, y = .data$y, xend = .data$xend, yend = .data$yend),
                          colour = brand$muted, linewidth = 0.35, inherit.aes = FALSE,
                          arrow = grid::arrow(length = grid::unit(0.08, "inches"), type = "closed")) +
    ggplot2::geom_point(ggplot2::aes(shape = .data$role), colour = brand$ink, size = 3.2) +
    # A cause's label above its point and an effect's below, where the
    # arrows, which run from causes to effects, do not cross them.
    ggplot2::geom_text(ggplot2::aes(label = .data$label,
                                    vjust = ifelse(.data$role == "Cause", -1.1, 2)),
                       colour = brand$ink, size = 3.2,
                       show.legend = FALSE) +
    # Room round the points, so no label meets the panel edge.
    ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = 0.22)) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = 0.25)) +
    ggplot2::scale_shape_manual(values = c(Cause = 17, Effect = 16), drop = FALSE) +
    ggplot2::coord_cartesian(clip = "off") +
    ggplot2::labs(
      x = "Prominence (D + R)", y = "Relation (D \u2212 R)", shape = "Role"
    ) +
    theme_surveyframe(palette = palette)
}
