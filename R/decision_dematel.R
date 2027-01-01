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
    figure_note    = paste("Triangles: causes. Circles: effects.",
                           sframe_dematel_arrow_note(tr, fit$threshold)),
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
#' above the threshold, the mean of the total-relation matrix. Where more than
#' 10 relations reach it, the map draws the 10 strongest and the note under it
#' says how many there are. The result keeps every relation. The names stand
#' at their points where every one is clear of the others and of the arrows.
#' Otherwise each point takes a short code, such as C1, and a key under the
#' chart gives the names. A code the names already open with is kept. This is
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

  # Names where they fit, with arrows that stop well short of the points, or
  # codes, which leave the arrows room to come closer.
  edges <- sframe_dematel_edges(df, result, 0.13)
  labels <- sframe_dematel_labels(df, edges)
  if (labels$coded) {
    edges <- sframe_dematel_edges(df, result, 0.09)
    labels <- sframe_dematel_labels(df, edges, names = FALSE)
  }
  # From each point to its label, 1 path for a label that had to move away.
  moved <- labels$table[labels$table$led, , drop = FALSE]
  leads <- data.frame(x = c(moved$prominence, moved$x), y = c(moved$relation, moved$y),
                      id = rep(seq_len(nrow(moved)), 2L))
  ggplot2::ggplot(df, ggplot2::aes(x = .data$prominence, y = .data$relation)) +
    ggplot2::geom_hline(yintercept = 0, colour = brand$muted,
                        linewidth = 0.4, linetype = "dashed") +
    ggplot2::geom_segment(data = edges,
                          ggplot2::aes(x = .data$x, y = .data$y, xend = .data$xend, yend = .data$yend),
                          colour = brand$muted, linewidth = 0.35, inherit.aes = FALSE,
                          arrow = grid::arrow(length = grid::unit(0.08, "inches"), type = "closed")) +
    ggplot2::geom_point(ggplot2::aes(shape = .data$role), colour = brand$ink, size = 3.2) +
    # A white patch under each code, so the arrows do not run through it, and
    # a dark line on white back to its point where the code had to move away.
    lapply(list(c("white", 1.6), c(brand$ink, 0.5)), function(line) {
      ggplot2::geom_path(data = leads,
                         ggplot2::aes(x = .data$x, y = .data$y, group = .data$id),
                         colour = line[1], linewidth = as.numeric(line[2]), inherit.aes = FALSE)
    }) +
    (if (labels$coded) list(
      ggplot2::geom_point(data = labels$table, ggplot2::aes(x = .data$x, y = .data$y),
                          shape = 15, colour = "white", inherit.aes = FALSE, show.legend = FALSE,
                          size = if (max(nchar(labels$table$text)) > 2L) 6 else 4.8),
      # The points again, so that on a narrow screen no patch cuts one.
      ggplot2::geom_point(ggplot2::aes(shape = .data$role), colour = brand$ink, size = 3.2,
                          show.legend = FALSE))) +
    ggplot2::geom_text(data = labels$table,
                       ggplot2::aes(x = .data$x, y = .data$y, label = .data$text),
                       colour = brand$ink, size = 3.2, inherit.aes = FALSE,
                       show.legend = FALSE) +
    # Room round the points, so no label meets the panel edge.
    ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = .sframe_dematel_room[["x"]])) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = .sframe_dematel_room[["y"]])) +
    ggplot2::scale_shape_manual(values = c(Cause = 17, Effect = 16), drop = FALSE) +
    ggplot2::coord_cartesian(clip = "off",
                             xlim = range(df$prominence), ylim = range(df$relation)) +
    ggplot2::labs(
      x = "Prominence (D + R)", y = "Relation (D \u2212 R)", shape = "Role",
      caption = labels$key
    ) +
    theme_surveyframe(palette = palette) +
    ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0),
                   plot.caption.position = "plot")
}

# The room round the points of the map, as shares of their range.
.sframe_dematel_room <- c(x = 0.22, y = 0.25)

# The panel the map is laid out for, in inches: about what a Word figure leaves.
.sframe_dematel_panel <- c(3.9, 1.9)

# Inches for 1 unit of each axis on that panel.
sframe_dematel_inches <- function(df, panel = .sframe_dematel_panel) {
  xr <- diff(range(df$prominence)); yr <- diff(range(df$relation))
  c(x = panel[1] / (if (xr > 0) xr * (1 + 2 * .sframe_dematel_room[["x"]]) else 1),
    y = panel[2] / (if (yr > 0) yr * (1 + 2 * .sframe_dematel_room[["y"]]) else 1))
}

# The most arrows a map draws. Close to half of all relations lie above the
# mean, so 10 factors gave about 50 arrows and 15 over 100, and none could be
# followed.
.sframe_dematel_arrows <- 10L

# The value a relation must reach to be drawn: the threshold where that leaves
# at most 10 arrows, otherwise the lowest value that does. Equal relations are
# drawn or left out together. Where more than 10 share the top value, all are
# drawn.
sframe_dematel_arrow_cut <- function(tr, threshold, most = .sframe_dematel_arrows) {
  v <- tr[row(tr) != col(tr)]
  v <- sort(v[!is.na(v) & v >= threshold], decreasing = TRUE)
  if (length(v) <= most) return(threshold)
  # A hair lower, so that rounding does not part equal relations.
  tied <- function(x) x - 1e-9 * max(1, abs(x))
  steps <- v[c(TRUE, diff(v) < -1e-9 * max(1, abs(v[1])))]
  fits <- vapply(steps, function(x) sum(v >= tied(x)) <= most, logical(1))
  tied(if (any(fits)) min(steps[fits]) else steps[1])
}

# Arrows for the relations between 2 criteria at or above the threshold, from
# the criterion that influences to the one influenced, stopping `gap` inches
# short of both points. A crowded map takes the strongest ones only.
sframe_dematel_edges <- function(df, result, gap) {
  none <- data.frame(x = numeric(0), y = numeric(0), xend = numeric(0), yend = numeric(0))
  tr <- result$total_relation
  if (!is.matrix(tr) || !length(result$threshold) || nrow(tr) != nrow(df)) return(none)
  cut <- sframe_dematel_arrow_cut(tr, result$threshold)
  ij <- which(tr >= cut & row(tr) != col(tr), arr.ind = TRUE)
  if (!nrow(ij)) return(none)
  inch <- sframe_dematel_inches(df)
  do.call(rbind, lapply(seq_len(nrow(ij)), function(k) {
    a <- ij[k, 1]; b <- ij[k, 2]
    d <- c((df$prominence[b] - df$prominence[a]) * inch[["x"]],
           (df$relation[b] - df$relation[a]) * inch[["y"]])
    far <- sqrt(sum(d^2))
    u <- if (far > 0) d / far else c(0, 0)
    short <- u * min(gap, far * 0.3)
    # A pair that influences each other both ways is drawn as 2 arrows side by
    # side.
    sh <- if (tr[b, a] >= cut) c(-u[2], u[1]) * 0.04 else c(0, 0)
    data.frame(x = df$prominence[a] + (short[1] + sh[1]) / inch[["x"]],
               y = df$relation[a] + (short[2] + sh[2]) / inch[["y"]],
               xend = df$prominence[b] + (sh[1] - short[1]) / inch[["x"]],
               yend = df$relation[b] + (sh[2] - short[2]) / inch[["y"]])
  }))
}

# The note under the map, which says how many arrows were left out.
sframe_dematel_arrow_note <- function(tr, threshold) {
  v <- tr[row(tr) != col(tr)]
  cut <- sframe_dematel_arrow_cut(tr, threshold)
  drawn <- sum(v >= cut)
  above <- sum(v >= threshold)
  if (drawn == above) return(sprintf("Arrows: relations at or above %.3f.", threshold))
  sprintf("Arrows: the %d strongest of the %d relations at or above %.3f.", drawn, above, threshold)
}

# What the map prints at each point, where, and the key under the chart. The
# names stand at their points where every one is clear of the other names, the
# points and the arrows. Where one is not, every point takes a short code and
# the key gives the names.
#
# Places are worked out in inches on a small panel. On a larger panel the
# labels move further apart while the text keeps its size, so they stay clear.
sframe_dematel_labels <- function(df, edges, names = TRUE, panel = .sframe_dematel_panel) {
  inch <- sframe_dematel_inches(df, panel)
  ux <- inch[["x"]]; uy <- inch[["y"]]
  x0 <- mean(range(df$prominence)); y0 <- mean(range(df$relation))
  px <- (df$prominence - x0) * ux; py <- (df$relation - y0) * uy
  seg <- data.frame(x = (edges$x - x0) * ux, y = (edges$y - y0) * uy,
                    xend = (edges$xend - x0) * ux, yend = (edges$yend - y0) * uy)
  finish <- function(at, text, coded, key = NULL) {
    list(coded = coded, key = key, table = data.frame(
      prominence = df$prominence, relation = df$relation, text = text,
      x = at$x / ux + x0, y = at$y / uy + y0, led = at$led, stringsAsFactors = FALSE))
  }
  up <- df$role == "Cause"
  size <- 0.076
  if (names) {
    at <- sframe_place_labels(px, py, nchar(df$label, type = "width") * size, 0.14, seg, panel, up,
                              radii = 0.15)
    if (at$clear) return(finish(at, df$label, FALSE))
  }
  codes <- sframe_dematel_codes(df$label)
  at <- sframe_place_labels(px, py, pmax(0.18, nchar(codes$code) * size), 0.18, seg, panel, up,
                            radii = c(0.19, 0.27, 0.36, 0.46, 0.58))
  finish(at, codes$code, TRUE, sframe_dematel_key(codes))
}

# A short code for each factor. Names that each open with a code of their own,
# such as "C1 Cost", keep it. Others are numbered in the order of the matrix,
# C1 on, or F1 on where a name already opens with a C and a number.
sframe_dematel_codes <- function(names) {
  names <- trimws(as.character(names))
  own <- "^([A-Za-z]{1,3}[0-9]{1,3})([[:space:].:)_-]+|$)"
  code <- ifelse(grepl(own, names), sub(paste0(own, ".*$"), "\\1", names), NA_character_)
  if (!anyNA(code) && !anyDuplicated(toupper(code))) {
    return(data.frame(code = code, name = trimws(sub(own, "", names)), stringsAsFactors = FALSE))
  }
  letter <- if (any(grepl("^[Cc][0-9]", names))) "F" else "C"
  data.frame(code = paste0(letter, seq_along(names)), name = names, stringsAsFactors = FALSE)
}

# The key, 1 entry after another on lines of up to `chars` characters, which a
# 5 inch figure holds. An entry moves to the next line whole.
sframe_dematel_key <- function(codes, chars = 66L) {
  named <- nzchar(codes$name)
  if (!any(named)) return(NULL)
  entries <- paste0(codes$code[named], " = ", codes$name[named])
  entries <- paste0(entries, c(rep(",", length(entries) - 1L), "."))
  lines <- character(0); line <- "Key:"
  for (e in entries) {
    if (nchar(line) + 1L + nchar(e) <= chars) line <- paste(line, e)
    else { lines <- c(lines, line); line <- e }
  }
  paste(unlist(lapply(c(lines, line), strwrap, width = chars + 1L)), collapse = "\n")
}

# Places a label beside each point, in inches from the middle of the panel.
# Each label tries 16 directions at each distance in `radii` and takes the
# cheapest: meeting another label, a point or the edge of the panel costs
# most, then a line back to the point that crosses another, then standing
# nearer another point than its own, then distance and arrows under the label. 4 rounds let early labels give way to later ones.
# `up` says which labels start above their point. `clear` is TRUE where no
# label meets a label, a point, an arrow or the edge. The result is the same
# on every run.
sframe_place_labels <- function(px, py, w, h, seg, panel, up, radii) {
  n <- length(px)
  w <- rep_len(w, n)
  point <- 0.07
  turn <- c(0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8) * pi / 8
  grid <- expand.grid(turn = turn, r = radii)
  cand <- lapply(seq_len(n), function(i) {
    a <- (if (up[i]) pi / 2 else -pi / 2) + grid$turn
    # The label's near edge, not its middle, sits at the distance.
    data.frame(x = px[i] + cos(a) * (grid$r + w[i] / 2 - h / 2), y = py[i] + sin(a) * grid$r, r = grid$r)
  })
  # Points along each arrow, to tell which labels it runs under.
  s <- seq(0, 1, length.out = 25)
  ax <- as.vector(outer(s, seq_len(nrow(seg)), function(t, k) seg$x[k] + t * (seg$xend[k] - seg$x[k])))
  ay <- as.vector(outer(s, seq_len(nrow(seg)), function(t, k) seg$y[k] + t * (seg$yend[k] - seg$y[k])))
  ak <- rep(seq_len(nrow(seg)), each = length(s))
  base <- lapply(seq_len(n), function(i) {
    cd <- cand[[i]]
    t(vapply(seq_len(nrow(cd)), function(j) {
      on_point <- sum(abs(px - cd$x[j]) < w[i] / 2 + point & abs(py - cd$y[j]) < h / 2 + point)
      off <- abs(cd$x[j]) + w[i] / 2 > panel[1] / 2 || abs(cd$y[j]) + h / 2 > panel[2] / 2
      under <- length(unique(ak[abs(ax - cd$x[j]) < w[i] / 2 & abs(ay - cd$y[j]) < h / 2]))
      # Another point on the line back to this one.
      t0 <- s[s > 0.15 & s < 0.9]
      lx <- px[i] + t0 * (cd$x[j] - px[i]); ly <- py[i] + t0 * (cd$y[j] - py[i])
      crossed <- sum(vapply(seq_len(n)[-i], function(k)
        min((lx - px[k])^2 + (ly - py[k])^2) < point^2, logical(1)))
      # A label nearer another point than its own reads as that point's.
      own <- sqrt((cd$x[j] - px[i])^2 + (cd$y[j] - py[i])^2)
      astray <- sum(sqrt((cd$x[j] - px[-i])^2 + (cd$y[j] - py[-i])^2) < own + 0.02)
      c(on_point + off, under,
        100 * on_point + 60 * off + 15 * crossed + 4 * astray + 0.3 * under + 15 * cd$r[j])
    }, numeric(3)))
  })
  pick <- vapply(base, function(b) which.min(b[, 3]), integer(1))
  meets <- function(i, j) vapply(seq_len(n), function(k) k != i &&
    abs(cand[[i]]$x[j] - cand[[k]]$x[pick[k]]) < (w[i] + w[k]) / 2 + 0.03 &&
    abs(cand[[i]]$y[j] - cand[[k]]$y[pick[k]]) < h + 0.01, logical(1))
  for (round in 1:4) {
    was <- pick
    for (i in seq_len(n)) {
      cost <- base[[i]][, 3] + 100 * vapply(seq_len(nrow(grid)), function(j) sum(meets(i, j)), numeric(1))
      pick[i] <- which.min(cost)
    }
    if (identical(was, pick)) break
  }
  x <- vapply(seq_len(n), function(i) cand[[i]]$x[pick[i]], numeric(1))
  y <- vapply(seq_len(n), function(i) cand[[i]]$y[pick[i]], numeric(1))
  clear <- all(vapply(seq_len(n), function(i)
    sum(base[[i]][pick[i], 1:2]) == 0 && !any(meets(i, pick[i])), logical(1)))
  # A line back to its point for a code that moved away, and for 1 that
  # stands almost as near another point as its own.
  rival <- vapply(seq_len(n), function(i)
    min(Inf, sqrt((x[i] - px[-i])^2 + (y[i] - py[-i])^2)), numeric(1))
  led <- grid$r[pick] > min(radii) |
    (length(radii) > 1L & rival < 1.8 * sqrt((x - px)^2 + (y - py)^2))
  list(x = x, y = y, led = led, clear = clear)
}
