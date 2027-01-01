# quality_report.R

sframe_detect_started_at <- function(data, started_at = NULL) {
  if (!is.null(started_at)) {
    if (started_at %in% colnames(data)) {
      return(started_at)
    }
    return(NULL)
  }

  candidates <- c("started_at", "start_time", "started", ".started_at")
  matches <- candidates[candidates %in% colnames(data)]
  if (length(matches) == 0) {
    return(NULL)
  }

  matches[[1]]
}

sframe_parse_time <- function(x) {
  if (inherits(x, "POSIXt")) {
    return(as.POSIXct(x, tz = "UTC"))
  }

  if (inherits(x, "Date")) {
    return(as.POSIXct(x, tz = "UTC"))
  }

  parsed <- lapply(as.character(x), function(value) {
    if (is.na(value) || !nzchar(trimws(value))) {
      return(as.POSIXct(NA_real_, origin = "1970-01-01", tz = "UTC"))
    }

    attempt <- try(
      suppressWarnings(as.POSIXct(
        value,
        tz = "UTC",
        tryFormats = c(
          "%Y-%m-%dT%H:%M:%OSZ",
          "%Y-%m-%d %H:%M:%OS",
          "%Y-%m-%d %H:%M",
          "%Y-%m-%d"
        )
      )),
      silent = TRUE
    )

    if (inherits(attempt, "try-error")) {
      return(as.POSIXct(NA_real_, origin = "1970-01-01", tz = "UTC"))
    }

    attempt
  })

  as.POSIXct(do.call(c, parsed), origin = "1970-01-01", tz = "UTC")
}

sframe_timing_report <- function(
    data,
    submitted_at = NULL,
    started_at = NULL,
    time_min = NULL,
    speed_ratio = NULL
) {
  n <- nrow(data)

  empty_report <- function(reason) {
    list(
      available = FALSE,
      reason = reason,
      start_col = NULL,
      submitted_col = submitted_at,
      durations_sec = rep(NA_real_, n),
      median_sec = NA_real_,
      threshold_seconds = time_min,
      flagged_rows = integer(0),
      n_flagged = 0L,
      # Always 0 here: this is the "timing unavailable" branch, so no rows
      # were ever flagged. Written as a plain 0 rather than the misleading
      # if (n == 0) 0 else 0 (both branches returned the same value).
      flag_rate = 0,
      parse_fail_rows = integer(0),
      negative_rows = integer(0)
    )
  }

  if (is.null(submitted_at) || !submitted_at %in% colnames(data)) {
    return(empty_report("No submitted_at column available for timing analysis."))
  }

  started_col <- sframe_detect_started_at(data, started_at)
  if (is.null(started_col)) {
    return(empty_report("No start-time column available for timing analysis."))
  }

  started_raw <- data[[started_col]]
  submitted_raw <- data[[submitted_at]]
  started_time <- sframe_parse_time(started_raw)
  submitted_time <- sframe_parse_time(submitted_raw)

  started_present <- !is.na(started_raw) & nzchar(trimws(as.character(started_raw)))
  submitted_present <- !is.na(submitted_raw) & nzchar(trimws(as.character(submitted_raw)))
  attempted_rows <- which(started_present & submitted_present)

  parse_fail_rows <- attempted_rows[
    is.na(started_time[attempted_rows]) | is.na(submitted_time[attempted_rows])
  ]

  durations_sec <- as.numeric(difftime(submitted_time, started_time, units = "secs"))
  negative_rows <- which(!is.na(durations_sec) & durations_sec < 0)

  if (length(parse_fail_rows) > 0) {
    sframe_warn_quality(
      paste0(
        "Timing analysis could not parse timestamps for ",
        sframe_count_noun(length(parse_fail_rows), "row"),
        "."
      )
    )
  }

  if (length(negative_rows) > 0) {
    sframe_warn_quality(
      paste0(
        "Timing analysis found ",
        sframe_count_noun(length(negative_rows), "row"),
        " with negative completion times."
      )
    )
  }

  durations_sec[negative_rows] <- NA_real_
  # A cut-off in seconds, a share of the median time, or the larger of the 2
  # when both are given.
  median_sec <- if (all(is.na(durations_sec))) NA_real_ else
    stats::median(durations_sec, na.rm = TRUE)
  if (!is.null(speed_ratio) && !is.na(median_sec)) {
    time_min <- max(c(time_min, speed_ratio * median_sec))
  }
  flagged_rows <- if (is.null(time_min)) integer(0) else {
    which(!is.na(durations_sec) & durations_sec < time_min)
  }

  list(
    available = TRUE,
    reason = NULL,
    start_col = started_col,
    submitted_col = submitted_at,
    durations_sec = durations_sec,
    median_sec = median_sec,
    threshold_seconds = time_min,
    speed_ratio = speed_ratio,
    flagged_rows = flagged_rows,
    n_flagged = length(flagged_rows),
    flag_rate = if (n == 0) 0 else length(flagged_rows) / n,
    parse_fail_rows = parse_fail_rows,
    negative_rows = negative_rows
  )
}

#' Generate a data quality report for survey responses
#'
#' Evaluates collected response data against the instrument specification and
#' produces a structured quality report. The report covers attention check
#' performance, completion time, straight-lining within scales,
#' item-level missingness, respondent-level missingness and duplicate
#' respondent IDs where supplied.
#'
#' Timing analysis is available when the data contain a submission timestamp
#' column and either an explicit `started_at` column or one of the recognised
#' defaults: `started_at`, `start_time`, `started` or `.started_at`.
#'
#' This function uses its own arguments and ignores the instrument's analysis
#' plan. SurveyStudio's Quality screen runs [sframe_plan_quality()], which
#' passes the settings of the plan's data quality question to this function:
#' its speed cut-off, missing threshold, duplicate window and the flags that
#' exclude. Call [sframe_plan_quality()] to get the numbers SurveyStudio shows.
#' Called with its defaults, this function flags no one as too fast and
#' excludes no one, so on a plan that sets a speed cut-off and exclusions it
#' flags fewer respondents and excludes none. The printed report says so when
#' the plan declares settings this call did not apply.
#'
#' @param data A `tibble` or `data.frame` of responses, typically produced by
#'   [read_responses()].
#' @param instrument An `sframe` object created by [sframe_instrument()].
#' @param respondent_id Character or NULL. The column name holding unique
#'   respondent identifiers. Used for duplicate detection. Defaults to
#'   `"respondent_id"`, the column [read_responses()] and surveyframe's
#'   collectors write, and is skipped when the data have no such column.
#' @param submitted_at Character or NULL. The column name holding submission
#'   timestamps. Used for completion time analysis. Defaults to
#'   `"submitted_at"`, skipped when absent.
#' @param started_at Character or NULL. The column name holding survey start
#'   timestamps. When `NULL`, `sframe_quality_results()` looks for a recognised
#'   start-time column automatically.
#' @param time_min Numeric or NULL. Minimum acceptable completion time in
#'   seconds. Respondents with a submission time below this threshold are
#'   flagged as speeders when timing data are available.
#' @param speed_ratio Numeric or NULL. A cut-off as a share of the median
#'   completion time: `1/3` flags anyone who took less than a third of the
#'   median, a common rule for speeders. With `time_min` as well, the larger
#'   cut-off applies. Without either, no one is flagged as too fast.
#' @param straightline_scales Logical. Whether to check for straight-lining
#'   within each defined scale. Defaults to `TRUE`.
#' @param straightline_min_items Integer. The minimum number of items a scale
#'   must have before it is checked for straight-lining. Defaults to `4`. A
#'   respondent who gives the identical response to every item in a 2-item
#'   scale has done exactly what a genuinely consistent respondent does, so
#'   this is not evidence of inattention on its own. Checking scales that
#'   short flags a large share of honest respondents (3 scales of 2 items
#'   each can flag most honest respondents without this threshold). Set to
#'   `2` to restore the previous, more permissive behaviour.
#'   Many published scales have 3 items, and the default leaves them
#'   unchecked. Set `3` to check them, and read a flag on a 3-item scale as a
#'   prompt to look at the respondent, since identical answers to 3 items are
#'   common among attentive respondents. The printed report names each scale
#'   it skipped and the setting that would check it. In an analysis plan, pass
#'   it on the quality check's research question as `options = list(straightline_min_items = 3)`.
#' @param missing_threshold Numeric. The proportion of missing item responses
#'   above which a respondent is flagged. Defaults to `0.2`. Where the
#'   instrument marks some questions `required`, the proportion counts those
#'   alone, since the others may be skipped. That proportion is
#'   `$missing$respondent_miss_required`, and `$missing$optional_skipped`
#'   counts each respondent's blank optional questions. A respondent who
#'   answered none of the optional questions shown to them is still flagged
#'   when their proportion over every question passes the threshold, since
#'   they may have stopped early. Where it marks none,
#'   every question counts. `$missing$respondent_miss` is the proportion
#'   over every question either way.
#' @param duplicate_window Numeric. Minutes. A respondent whose answers to
#'   every question match an earlier respondent's, and who started within
#'   this many minutes of them, is flagged as a duplicate submission, such as
#'   a form sent twice under a new id. It needs a start-time column and at
#'   least 3 answers. Defaults to `60`. Set `0` to turn the check off.
#' @param exclude Character or NULL. Which flags exclude a respondent from
#'   the analysis: any of `"speed"`, `"straightline"`, `"missing"`,
#'   `"duplicate"` and `"range"`. A failed attention check excludes when its `fail_action`
#'   is `"exclude"`, whatever this says. A duplicate excludes the later
#'   copy and keeps the first. The excluded rows are in `$exclusions`, and
#'   [run_analysis_plan()] leaves them out of every research question but
#'   the quality check when the plan's quality question sets this.
#' @param straightline_scope Where straight-lining is checked: `"scale"`, the
#'   default, checks each scale and each grid on its own. `"survey"` checks
#'   every rating answer together, the rating questions, the rows of each
#'   grid and the items of each scale, so a respondent is flagged only for
#'   the same answer to every rating question in the survey. `"both"` runs
#'   the 2 checks. The whole-survey check follows `straightline_min_items` as
#'   a scale does. In an analysis plan, set it on the quality check's
#'   research question as `options = list(straightline_scope = "survey")`.
#' @param exclude_answers A named list or NULL. Answers that exclude a
#'   respondent whatever else they answer, such as a screening question: each
#'   name is a question's id and each value the codes that exclude, as in
#'   `list(student = "no")`. A respondent who gave any of them is excluded.
#'   In an analysis plan, set it on the quality check's research question as
#'   `options = list(exclude_answers = list(student = "no"))`.
#' @param exclude_respondents Character or NULL. Respondent ids whose
#'   responses were removed from the analysis, matched against the
#'   `respondent_id` column. Each is excluded whatever they answered. The
#'   response data are not changed. In an analysis plan this is the quality
#'   check's `options = list(exclude_respondents = "DEMO-051")`, which
#'   SurveyStudio's Remove a response sets and records as an amendment.
#' @param burst_count Integer or NULL. A burst is any stretch in which at
#'   least this many responses arrived within `burst_minutes`, read from the
#'   column `sframe_received_at` that a surveyframe collector adds. The
#'   respondent's device sets `started_at` and `submitted_at`, so they are not
#'   used. Overlapping stretches join into 1 burst. The check never excludes
#'   anyone and does not count towards the flags. `NULL` turns it off.
#' @param burst_minutes Numeric. The length of the stretch, in minutes.
#'
#' @return An object of class `sframe_quality_report`, a named list with
#'   elements: `summary`, `attention`, `timing`, `straightline`, `missing`,
#'   `duplicates`, `range` (answers to a numeric or slider question outside
#'   its `slider_min` and `slider_max`), `problems` (every value the codebook
#'   does not accept, as [sframe_response_problems()] lists them, taken from
#'   `attr(data, "sframe_problems")` when [read_responses()] read the data),
#'   `nonsubstantive` (each scale choice labelled as a non-substantive answer,
#'   such as "Don't know", with whether [score_scales()] scores its code (see
#'   that function's help for the labels)),
#'   `screening` (1 entry per question named in `exclude_answers`, with the
#'   rows that gave an excluding answer),
#'   `removed` (the ids in `exclude_respondents`, the rows they match and
#'   the ids the data do not hold),
#'   `flags` (1 row per respondent and reason, with the
#'   respondent, the check, the reason and whether it excludes) and
#'   `exclusions` (the rows excluded, with their reasons) and
#'   `bursts` (`checked`, FALSE when no arrival time exists or the check is
#'   off, `table` with 1 row per burst giving its first and last arrival in
#'   UTC and its size `n`, `rows` with the rows of each burst, and
#'   `n_no_time`, the rows left out for a missing or unreadable arrival
#'   time). When the survey was shared with a marker for each place (see
#'   [export_survey()]), `places` is a data frame with the responses each
#'   marker gave, and `bursts$places` gives them for each burst. Use `print()` for
#'   a formatted summary.
#' @export
#' @seealso [sframe_attention_check()], [read_responses()], [score_scales()]
#'
#' @examples
#' instr <- read_sframe(
#'   system.file("extdata", "demos", "first_survey.sframe",
#'               package = "surveyframe")
#' )
#' # The demo holds an age of 330 on purpose: the read keeps it, names it
#' # with a warning, and every analysis treats it as missing.
#' responses <- read_responses(
#'   system.file("extdata", "demos", "first_survey_responses.csv",
#'               package = "surveyframe"),
#'   instr,
#'   meta_cols = "data_status"
#' )
#' qr <- sframe_quality_results(responses, instr)
#' print(qr)
#' qr$problems
#' @family Collect functions
sframe_quality_results <- function(
    data,
    instrument,
    respondent_id           = "respondent_id",
    submitted_at            = "submitted_at",
    started_at              = NULL,
    time_min                = NULL,
    straightline_scales     = TRUE,
    straightline_min_items  = 4L,
    missing_threshold       = 0.2,
    speed_ratio             = NULL,
    duplicate_window        = 60,
    exclude                 = NULL,
    straightline_scope      = "scale",
    exclude_answers         = NULL,
    exclude_respondents     = NULL,
    burst_count             = 20L,
    burst_minutes           = 10
) {
  sframe_check_instrument(instrument)
  stopifnot(is.data.frame(data))
  straightline_scope <- as.character(unlist(straightline_scope %||% "scale"))
  if (length(straightline_scope) != 1 || !straightline_scope %in% sframe_straightline_scopes) {
    rlang::abort(paste0("`straightline_scope` takes \"scale\", \"survey\" or \"both\", not ",
                        paste0("\"", straightline_scope, "\"", collapse = ", "), "."),
                 class = "sframe_error")
  }
  screen_problems <- sframe_exclude_answers_problems(exclude_answers, instrument)
  if (length(screen_problems)) {
    rlang::abort(paste0("`exclude_answers`: ", screen_problems[1]), class = "sframe_error")
  }
  removed_problems <- sframe_exclude_respondents_problems(exclude_respondents)
  if (length(removed_problems)) {
    rlang::abort(paste0("`exclude_respondents`: ", removed_problems[1]), class = "sframe_error")
  }
  exclude_kinds <- c("speed", "straightline", "missing", "duplicate", "range")
  exclude <- as.character(unlist(exclude %||% character(0)))
  bad <- setdiff(exclude, exclude_kinds)
  if (length(bad) > 0) {
    rlang::abort(paste0("`exclude` takes ", paste0("\"", exclude_kinds, "\"", collapse = ", "),
                        ", not ", paste0("\"", bad, "\"", collapse = ", "), "."),
                 class = "sframe_error")
  }

  item_ids <- vapply(instrument$items, function(i) i$id, character(1))
  n        <- nrow(data)

  # --- Attention checks ---
  # Each check is shown by its label, else its item's wording, else its id,
  # where tables showed the id alone, such as attn_1.
  attn_results <- list()
  item_labels <- sframe_label_lookup(instrument)
  for (chk in instrument$checks) {
    col <- chk$item_id
    if (!col %in% colnames(data)) next
    responses  <- data[[col]]
    pass       <- responses %in% chk$pass_values
    # A check item that branching hid from a respondent is not applicable to
    # them, so it counts as neither a pass nor a fail, as in the missing-data
    # figures below.
    not_shown  <- sframe_hidden_cells(data, instrument, col)[, 1]
    shown      <- as.character(chk$label %||% "")[1]
    if (is.na(shown) || !nzchar(trimws(shown))) shown <- unname(item_labels[col])
    if (length(shown) != 1 || is.na(shown) || !nzchar(trimws(shown))) shown <- chk$id
    attn_results[[chk$id]] <- list(
      check_id    = chk$id,
      label       = shown,
      item_id     = col,
      type        = chk$type,
      fail_action = chk$fail_action,
      n_pass      = sum(pass & !not_shown, na.rm = TRUE),
      n_fail      = sum(!pass & !not_shown, na.rm = TRUE),
      n_not_shown = sum(not_shown),
      pass_rate   = if (any(!not_shown)) mean(pass[!not_shown], na.rm = TRUE) else NA_real_,
      failed_rows = which(!pass & !not_shown)
    )
  }

  # --- Timing ---
  timing_result <- sframe_timing_report(
    data = data,
    submitted_at = submitted_at,
    started_at = started_at,
    time_min = time_min,
    speed_ratio = speed_ratio
  )

  # --- Missingness ---
  # Multi-column items post under their expansion names (item__sub,
  # item__option, item__a__vs__b, item__crit) and never under the bare item
  # id, so matching on item ids alone made them invisible here. A respondent
  # who skipped an entire pairwise battery was reported at 0 percent missing,
  # because none of its columns were counted at all. Expansion columns now
  # count as item data, which also brings matrix, ranking, and multi-select
  # items into the missingness figures for the first time.
  # What each item is expected to post. An item that expands posts its
  # expansion columns and never its bare id, so counting the bare id as a
  # dropped column would inflate the denominator for every respondent.
  expected_cols <- unique(unlist(lapply(instrument$items, function(it) {
    if (is.null(it$id)) return("")
    sframe_item_response_columns(instrument, it)
  }), use.names = FALSE))
  expected_cols <- expected_cols[nzchar(expected_cols)]
  # The text of an "Other, please specify" is empty unless Other was chosen,
  # so it is not an answer the respondent could have skipped.
  expected_cols <- setdiff(expected_cols, sframe_other_text_columns(instrument))
  # A display-only item collects nothing, so it belongs in neither total.
  display_only <- vapply(instrument$items, function(it) {
    as.character(it$type %||% "")[1] %in% c("section_break", "text_block")
  }, logical(1))
  if (any(display_only)) {
    expected_cols <- setdiff(expected_cols, item_ids[display_only])
  }
  item_cols     <- intersect(expected_cols, colnames(data))
  # A column the export left out entirely used to leave the numerator and the
  # denominator together, so an export carrying 3 of 4 declared items read as
  # 0 percent missing. An absent column counts as missing for every respondent,
  # which is what it is, and is listed separately so the cause is clear.
  absent_cols   <- setdiff(expected_cols, colnames(data))

  item_data <- data[, item_cols, drop = FALSE]
  # A question skip logic did not show a respondent is not a missing answer,
  # so it leaves both the count and the base. Its rate is the share of the
  # respondents it was shown to, 0 when it was shown to nobody.
  hidden    <- sframe_hidden_cells(data, instrument, item_cols)
  missing_cells <- is.na(as.matrix(item_data)) & !hidden
  shown_n   <- colSums(!hidden)
  observed  <- stats::setNames(ifelse(shown_n > 0, colSums(missing_cells) / pmax(shown_n, 1), 0),
                               item_cols)
  item_miss <- c(observed, stats::setNames(rep(1, length(absent_cols)),
                                           absent_cols))
  item_miss <- item_miss[expected_cols[expected_cols %in% names(item_miss)]]

  # The share of the questions a respondent was asked that they left blank.
  rate_over <- function(cols) {
    if (length(cols) == 0) return(rep(0, nrow(data)))
    on <- intersect(cols, item_cols)
    blank <- rowSums(missing_cells[, on, drop = FALSE]) + length(intersect(cols, absent_cols))
    asked <- length(cols) - rowSums(hidden[, on, drop = FALSE])
    ifelse(asked > 0, blank / pmax(asked, 1), 0)
  }
  # A question the instrument does not mark required may be skipped, so where
  # some questions are marked required the respondent rate and its flag
  # count those alone, and the optional skips are reported apart. An
  # instrument that marks none does not say which are optional, so every
  # question counts there. respondent_miss stays the rate over every
  # question, and respondent_miss_required is the rate the flag reads.
  required_cols <- unique(unlist(lapply(instrument$items, function(it) {
    if (is.null(it$id) || !isTRUE(it$required)) return(character(0))
    sframe_item_response_columns(instrument, it)
  }), use.names = FALSE))
  required_cols <- intersect(required_cols, expected_cols)
  required_only <- length(required_cols) > 0
  optional_cols <- if (required_only) setdiff(expected_cols, required_cols) else character(0)
  resp_miss_all <- rate_over(expected_cols)
  resp_miss_req <- if (required_only) rate_over(required_cols) else resp_miss_all
  optional_on <- intersect(optional_cols, item_cols)
  optional_skipped <- rowSums(missing_cells[, optional_on, drop = FALSE]) +
    length(intersect(optional_cols, absent_cols))
  # A respondent who answered none of the optional questions shown to them
  # may have stopped early, so they are still flagged when their rate over
  # every question passes the threshold.
  optional_shown <- length(optional_cols) - rowSums(hidden[, optional_on, drop = FALSE])
  stopped_early <- required_only & optional_shown > 0 & optional_skipped >= optional_shown &
    resp_miss_all > missing_threshold
  flagged_resp  <- which(resp_miss_req > missing_threshold | stopped_early)

  missing_result <- list(
    item_miss_rate    = item_miss,
    respondent_miss   = resp_miss_all,
    respondent_miss_required = resp_miss_req,
    counts_required_only = required_only,
    optional_skipped  = optional_skipped,
    stopped_early     = which(stopped_early & !(resp_miss_req > missing_threshold)),
    flagged_threshold = missing_threshold,
    flagged_rows      = flagged_resp,
    expected_columns  = expected_cols,
    missing_columns   = absent_cols,
    not_shown         = colSums(hidden)
  )

  # --- Straight-lining ---
  # A scale shorter than straightline_min_items is recorded, not silently
  # skipped: checked = FALSE and flagged_rows left empty, so a caller can
  # tell "too short to check" apart from "checked and nobody straight-lined
  # it" instead of the two looking identical. Below the threshold, a
  # respondent giving the same answer to every item is what a genuinely
  # consistent respondent does on a short scale, not evidence of
  # inattention, so checking it produces mostly false positives rather than
  # signal. See the straightline_min_items argument above.
  sl_results <- list()
  # A grid (a matrix question) is where straight-lining is most common, so
  # each grid is checked as a scale of its rows, unless a declared scale
  # already holds those rows.
  scale_items <- unlist(lapply(instrument$scales, function(sc) sc$items), use.names = FALSE)
  grids <- Filter(function(it) identical(as.character(it$type %||% "")[1], "matrix") &&
                    !any(sframe_item_response_columns(instrument, it) %in% scale_items),
                  instrument$items)
  grid_scales <- lapply(grids, function(it) list(
    id = it$id, items = sframe_item_response_columns(instrument, it)))
  # The whole survey is checked as 1 scale of every rating answer, under a
  # name no scale id can take.
  sl_units <- c(if (straightline_scope %in% c("scale", "both")) c(instrument$scales, grid_scales),
                if (straightline_scope %in% c("survey", "both"))
                  list(list(id = sframe_survey_straightline_id, scope = "survey",
                            items = sframe_rating_columns(instrument))))
  if (straightline_scales && length(sl_units) > 0) {
    for (scale in sl_units) {
      scale_cols <- intersect(scale$items, colnames(data))
      if (length(scale_cols) < 2) next
      if (length(scale_cols) < straightline_min_items) {
        sl_results[[scale$id]] <- list(
          scale_id      = scale$id,
          scope         = scale$scope %||% "scale",
          n_items       = length(scale_cols),
          checked       = FALSE,
          min_items     = as.integer(straightline_min_items),
          flagged_rows  = integer(0),
          flag_rate     = NA_real_
        )
        next
      }
      scale_data <- data[, scale_cols, drop = FALSE]
      # straightline_min_items is the evidence the flag rests on, so it governs
      # how many answers a respondent has to have given as well as how many
      # items the scale has. Requiring 2 answers whatever the setting said let
      # c(3, 3, NA, NA) be called inattentive in a 4-item scale.
      min_answers <- max(2, straightline_min_items)
      row_vars <- apply(scale_data, 1, function(row) {
        vals <- suppressWarnings(as.numeric(row))
        if (sum(!is.na(vals)) < min_answers) return(NA)
        stats::var(vals, na.rm = TRUE)
      })
      eligible <- !is.na(row_vars)
      flagged  <- which(eligible & row_vars == 0)
      sl_results[[scale$id]] <- list(
        scale_id      = scale$id,
        scope         = scale$scope %||% "scale",
        n_items       = length(scale_cols),
        checked       = TRUE,
        n_eligible    = sum(eligible),
        min_answers   = min_answers,
        flagged_rows  = flagged,
        # the rate is out of the rows that could be judged, so rows with too
        # few answers no longer dilute it
        flag_rate     = if (any(eligible)) {
          length(flagged) / sum(eligible)
        } else {
          NA_real_
        }
      )
    }
  }

  # --- Duplicates ---
  # checked = FALSE when there is no respondent id column, so a check that
  # never ran is never reported as 0 duplicates.
  dup_result <- list(flagged_rows = integer(0), n_duplicates = NA_integer_,
                     checked = FALSE)
  ids <- NULL
  if (!is.null(respondent_id) && respondent_id %in% colnames(data)) {
    ids <- data[[respondent_id]]
    dup_result <- list(
      flagged_rows = sframe_repeated_id_rows(ids),
      n_duplicates = length(sframe_repeated_id_rows(ids, later = TRUE)),
      # Rows with no ID: nothing to compare, so they are named and stay in.
      blank_rows = which(sframe_id_blank(ids)),
      checked = TRUE
    )
  }
  # A form sent twice usually arrives under a new id, so the answers are
  # compared as well: every answer the same as an earlier respondent's, and
  # a start within duplicate_window minutes of theirs. The later copy is the
  # duplicate. Identical answers far apart in time are left alone, since
  # short questionnaires give the same answers by chance.
  answer_dup <- sframe_answer_duplicates(data, item_data, timing_result,
                                         duplicate_window)
  dup_result$answer_rows      <- answer_dup$rows
  dup_result$answer_of        <- answer_dup$of
  dup_result$answer_minutes   <- answer_dup$minutes
  dup_result$answers_checked  <- answer_dup$checked
  dup_result$window_minutes   <- duplicate_window
  dup_result$n_answer_duplicates <- length(answer_dup$rows)
  dup_result$flagged_rows <- sort(unique(c(dup_result$flagged_rows, answer_dup$rows)))

  # --- Accepted range ---
  # A numeric or slider question may declare its lowest and highest accepted
  # value. The respondent page refuses anything outside, but responses
  # collected elsewhere or edited later can still hold one, so it is flagged.
  range_result <- sframe_range_check(data, instrument)

  # --- Screening answers ---
  # An answer the plan names as excluding, such as "no" to "Are you a
  # student?", excludes whatever else the respondent answered.
  screening <- sframe_screening_check(data, instrument, exclude_answers)

  # --- Removed responses ---
  # A response removed by an amendment is excluded whatever it answered. It
  # is matched by respondent id, and the data are not changed.
  removed_ids <- unique(as.character(unlist(exclude_respondents, use.names = FALSE)))
  removed <- list(ids = removed_ids, rows = integer(0), not_found = removed_ids,
                  checked = !is.null(ids))
  if (length(removed_ids) && !is.null(ids)) {
    removed$rows <- which(as.character(ids) %in% removed_ids)
    removed$not_found <- setdiff(removed_ids, as.character(ids))
  }

  # --- Bursts ---
  # Many answers in a few minutes. It has ordinary causes, so it is shown
  # and never flags or excludes anyone.
  bursts <- sframe_response_bursts(data, burst_count, burst_minutes)

  # --- Summary ---
  total_flags <- length(unique(c(
    removed$rows,
    unlist(lapply(screening, function(x) x$flagged_rows)),
    range_result$flagged_rows,
    unlist(lapply(attn_results, function(x) x$failed_rows)),
    timing_result$flagged_rows,
    missing_result$flagged_rows,
    unlist(lapply(sl_results, function(x) x$flagged_rows)),
    dup_result$flagged_rows
  )))

  flags <- sframe_quality_flag_table(
    n = n, ids = ids, attention = attn_results, timing = timing_result,
    straightline = sl_results, missing = missing_result, duplicates = dup_result,
    range = range_result, screening = screening, removed = removed$rows,
    scale_labels = c(
      vapply(instrument$scales, function(sc)
        as.character(sc$label %||% sc$id)[1], character(1)) |>
        stats::setNames(vapply(instrument$scales, function(sc) sc$id, character(1))),
      vapply(grids, function(it) paste0("the grid \u201c", as.character(it$label %||% it$id)[1],
                                        "\u201d"), character(1)) |>
        stats::setNames(vapply(grids, function(it) it$id, character(1)))),
    exclude = exclude)
  ex_rows <- sort(unique(flags$row[flags$excluded]))
  exclusions <- data.frame(
    row = ex_rows,
    respondent = if (length(ex_rows)) flags$respondent[match(ex_rows, flags$row)] else character(0),
    reasons = vapply(ex_rows, function(i)
      paste(flags$reason[flags$row == i & flags$excluded], collapse = "; "), character(1)),
    stringsAsFactors = FALSE)

  # The values the codebook does not accept, as read_responses() found
  # them, or checked here for a data frame that did not come through it.
  problems <- attr(data, "sframe_problems") %||%
    sframe_response_problems(data, instrument, respondent_id = respondent_id %||% "respondent_id",
                             started_at = started_at %||% "started_at",
                             submitted_at = submitted_at %||% "submitted_at")

  report <- structure(
    list(
      summary = list(
        n_respondents  = n,
        n_items        = length(item_cols),
        n_flagged      = total_flags,
        flag_rate      = if (n == 0) 0 else total_flags / n,
        n_excluded     = length(ex_rows)
      ),
      attention    = attn_results,
      timing       = timing_result,
      straightline = sl_results,
      missing      = missing_result,
      duplicates   = dup_result,
      range        = range_result,
      problems     = problems,
      nonsubstantive = sframe_scale_nonsubstantive_choices(instrument),
      screening    = screening,
      removed      = removed,
      flags        = flags,
      exclude      = exclude,
      exclusions   = exclusions,
      bursts       = bursts
    ),
    class = "sframe_quality_report"
  )
  # Only where a marker was used, so every other result is as it was.
  places <- sframe_response_places(data)
  if (!is.null(places)) {
    report$places <- places
    report$bursts$places <- lapply(bursts$rows, function(r) sframe_place_tally(data[[sframe_place_column]][r]))
  }
  # The plan's quality question declares its own settings. Marked here so the
  # printed report can point to sframe_plan_quality(), which applies them,
  # and cleared there.
  if (sframe_plan_declares_quality(instrument)) {
    attr(report, "sframe_plan_settings") <- "not_applied"
  }

  report
}

# Whether the plan has a data quality question that sets any of the screen's
# cut-offs or exclusions.
sframe_plan_declares_quality <- function(instrument) {
  keys <- c("time_min", "missing_threshold", "straightline_min_items",
            "speed_ratio", "duplicate_window", "exclude", "straightline_scope",
            "exclude_answers", "exclude_respondents")
  any(vapply(instrument$analysis_plan %||% list(), function(b) {
    identical(tryCatch(sframe_analysis_method(b), error = function(e) ""), "quality") &&
      any(keys %in% names(b$options %||% list()))
  }, logical(1)))
}

#' @exportS3Method print sframe_quality_report
print.sframe_quality_report <- function(x, ...) {
  cat("Survey Data Quality Report\n")
  cat(sprintf("  Respondents:  %d\n", x$summary$n_respondents))
  cat(sprintf("  Items:        %d\n", x$summary$n_items))
  cat(sprintf("  Flagged:      %d (%.1f%%)\n",
              x$summary$n_flagged,
              x$summary$flag_rate * 100))
  if (length(x$attention) > 0) {
    cat("\nAttention checks:\n")
    for (chk in x$attention) {
      cat(sprintf("  %-20s pass %.0f%%  fail %d  not shown %d\n",
                  chk$check_id,
                  chk$pass_rate * 100,
                  chk$n_fail,
                  chk$n_not_shown %||% 0L))
    }
  }
  if (isTRUE(x$timing$available)) {
    cat("\nTiming:\n")
    cat(sprintf("  Median completion time: %.1f seconds\n", x$timing$median_sec))
    if (!is.null(x$timing$threshold_seconds)) {
      cat(sprintf("  Below threshold: %d (%.1f%%) under %.0f seconds\n",
                  x$timing$n_flagged,
                  x$timing$flag_rate * 100,
                  x$timing$threshold_seconds))
    }
  }
  cat(sprintf("\nMissingness:  %.1f%% of respondents exceed %.0f%% threshold%s\n",
              length(x$missing$flagged_rows) / max(length(x$missing$respondent_miss), 1) * 100,
              x$missing$flagged_threshold * 100,
              if (isTRUE(x$missing$counts_required_only)) " on required questions" else ""))
  if (isTRUE(x$missing$counts_required_only)) {
    skipped <- x$missing$optional_skipped %||% 0
    cat(sprintf("  Optional questions left blank: %d by %d respondent%s, not counted as missing\n",
                as.integer(sum(skipped)), sum(skipped > 0), if (sum(skipped > 0) == 1) "" else "s"))
  }
  if (length(x$straightline) > 0) {
    cat("\nStraight-lining:\n")
    for (sl in x$straightline) {
      if (isFALSE(sl$checked)) {
        min_items <- sl$min_items %||% 4L
        cat(sprintf("  %-20s not checked, %d item%s, below straightline_min_items (%d)\n",
                    sl$scale_id, sl$n_items, if (sl$n_items == 1L) "" else "s",
                    min_items))
        cat(sprintf("  %-20s to check it, set straightline_min_items = %d\n",
                    "", sl$n_items))
      } else {
        cat(sprintf("  %-20s flagged %d (%.1f%%)\n",
                    sl$scale_id, length(sl$flagged_rows), sl$flag_rate * 100))
      }
    }
  }
  # Duplicates count towards Flagged, so the report says how many there were
  dup <- x$duplicates %||% list()
  cat("\nDuplicates:\n")
  if (isTRUE(dup$checked)) {
    n_dup <- dup$n_duplicates %||% 0L
    n_rows <- length(dup$flagged_rows)
    cat(sprintf("  %d repeated respondent ID%s, %d row%s flagged\n",
                n_dup, if (n_dup == 1L) "" else "s",
                n_rows, if (n_rows == 1L) "" else "s"))
    if (length(dup$blank_rows)) cat(paste0("  ", sframe_blank_id_sentence(dup$blank_rows), "\n"))
  } else {
    cat("  not checked, pass respondent_id to check them\n")
  }
  if (isTRUE(dup$answers_checked)) {
    n_ans <- length(dup$answer_rows %||% integer(0))
    cat(sprintf("  %d submission%s with the same answers as an earlier one, within %s minutes\n",
                n_ans, if (n_ans == 1L) "" else "s", format(dup$window_minutes)))
  }
  if (length(x$screening %||% list()) > 0) {
    cat("\nScreening answers:\n")
    for (sc in x$screening) {
      if (isFALSE(sc$checked)) {
        cat(sprintf("  %-20s not checked, no such column in the data\n", sc$item_id))
      } else {
        cat(sprintf("  %-20s excluded %d\n", sc$item_id, length(sc$flagged_rows)))
      }
    }
  }
  rg <- x$range %||% list()
  if (isTRUE(rg$checked)) {
    n_out <- nrow(rg$values)
    cat(sprintf("\nOutside the accepted range: %d answer%s\n", n_out,
                if (n_out == 1L) "" else "s"))
  }
  bl <- sframe_burst_lines(x$bursts)
  if (length(bl)) {
    cat("\n", bl[1], "\n", sep = "")
    for (s in bl[-1]) cat("  ", s, "\n", sep = "")
  }
  pl <- sframe_place_lines(x$places)
  if (length(pl)) {
    cat("\n", pl[1], "\n", sep = "")
    for (s in pl[-1]) cat(paste0("  ", strwrap(s, width = 76, exdent = 2), collapse = "\n"), "\n", sep = "")
  }
  pr <- x$problems
  if (is.data.frame(pr) && nrow(pr) > 0) {
    cat("\nValues the codebook does not accept (treated as missing in every analysis):\n")
    shown <- utils::head(pr, 10)
    for (k in seq_len(nrow(shown))) {
      cat(sprintf("  %-20s %-12s %s: %s, %s %s\n", shown$column[k],
                  paste0("\"", shown$value[k], "\""), shown$description[k],
                  sframe_count_noun(shown$count[k], "value"),
                  if (shown$count[k] == 1) "row" else "rows", shown$rows[k]))
    }
    if (nrow(pr) > 10) cat(sprintf("  and %d more, in x$problems\n", nrow(pr) - 10))
  }
  ns <- sframe_nonsubstantive_sentences(x$nonsubstantive)
  if (length(ns)) {
    cat("\nNon-substantive answers in scale choices:\n")
    for (s in ns) cat(paste0("  ", strwrap(s, width = 76, exdent = 2), collapse = "\n"), "\n", sep = "")
  }
  ex <- x$exclusions
  if (!is.null(ex) && nrow(ex) > 0) {
    cat(sprintf("\nExcluded: %d\n", nrow(ex)))
    for (k in seq_len(nrow(ex))) {
      cat(sprintf("  %-12s %s\n", ex$respondent[k], ex$reasons[k]))
    }
  }
  if (identical(attr(x, "sframe_plan_settings"), "not_applied")) {
    cat(paste0("\n", paste(strwrap(paste(
      "The analysis plan sets its own quality cut-offs and exclusions, which",
      "this report does not apply. sframe_plan_quality() applies them and",
      "gives the numbers SurveyStudio's Quality screen shows."), width = 76),
      collapse = "\n"), "\n"))
  }
  invisible(x)
}

# Rows whose answers repeat an earlier row's, started within `window`
# minutes of it. Needs start times and at least 3 answers; returns the
# later rows, the row each repeats, and the minutes between their starts.
sframe_answer_duplicates <- function(data, item_data, timing, window) {
  none <- list(rows = integer(0), of = integer(0), minutes = numeric(0),
               checked = FALSE)
  if (is.null(window) || !is.numeric(window) || length(window) != 1 ||
      is.na(window) || window <= 0) return(none)
  if (!isTRUE(timing$available) || ncol(item_data) == 0 || nrow(item_data) < 2) {
    return(none)
  }
  st <- as.numeric(sframe_parse_time(data[[timing$start_col]]))
  answered <- rowSums(!is.na(as.matrix(item_data)))
  key <- do.call(paste, c(lapply(item_data, function(x) {
    x <- as.character(x)
    ifelse(is.na(x), "\001", x)
  }), sep = "\037"))
  eligible <- which(answered >= 3 & !is.na(st))
  rows <- integer(0); of <- integer(0); mins <- numeric(0)
  for (g in split(eligible, key[eligible])) {
    if (length(g) < 2) next
    g <- g[order(st[g], g)]
    for (k in 2:length(g)) {
      gap <- (st[g[k]] - st[g[seq_len(k - 1)]]) / 60
      hit <- which(gap <= window)
      if (length(hit)) {
        rows <- c(rows, g[k])
        of <- c(of, g[hit[1]])
        mins <- c(mins, gap[hit[1]])
      }
    }
  }
  o <- order(rows)
  list(rows = rows[o], of = of[o], minutes = mins[o], checked = TRUE)
}

# Answers to numeric and slider questions outside the range the question
# declares with slider_min and slider_max. checked is FALSE when no question
# in the data declares a limit. values has 1 row per answer outside, with the
# row, the item, its wording, the value and the range as words.
sframe_range_check <- function(data, instrument) {
  values <- data.frame(row = integer(0), item = character(0),
                       label = character(0), value = numeric(0),
                       range = character(0), stringsAsFactors = FALSE)
  out <- list(checked = FALSE, items = character(0), values = values,
              flagged_rows = integer(0))
  limited <- Filter(function(it) {
    as.character(it$type %||% "")[1] %in% c("numeric", "slider") &&
      !is.null(it$id) && it$id %in% names(data) &&
      (!is.null(sframe_limit_value(it$slider_min)) ||
         !is.null(sframe_limit_value(it$slider_max)))
  }, instrument$items %||% list())
  if (length(limited) == 0) return(out)
  found <- list()
  for (it in limited) {
    lo <- sframe_limit_value(it$slider_min)
    hi <- sframe_limit_value(it$slider_max)
    v <- suppressWarnings(as.numeric(as.character(data[[it$id]])))
    bad <- which(!is.na(v) & (v < (lo %||% -Inf) | v > (hi %||% Inf)))
    if (length(bad) == 0) next
    words <- sframe_item_range_text(it)
    found[[length(found) + 1L]] <- data.frame(
      row = bad, item = it$id,
      label = as.character(it$label %||% it$id)[1], value = v[bad],
      range = words, stringsAsFactors = FALSE)
  }
  out$checked <- TRUE
  out$items <- vapply(limited, function(it) it$id, character(1))
  if (length(found)) {
    values <- do.call(rbind, found)
    values <- values[order(values$row, match(values$item, out$items)), , drop = FALSE]
    rownames(values) <- NULL
    out$values <- values
    out$flagged_rows <- sort(unique(values$row))
  }
  out
}

# A response with no ID has nothing to compare, so 2 of them are never the
# same person. `later` leaves out the first row of each repeated ID.
sframe_id_blank <- function(ids) is.na(ids) | !nzchar(trimws(as.character(ids)))
sframe_repeated_id_rows <- function(ids, later = FALSE) {
  again <- duplicated(ids)
  if (!later) again <- again | duplicated(ids, fromLast = TRUE)
  which(again & !sframe_id_blank(ids))
}

# "2 responses have no respondent ID: rows 1 and 2." The first 10 rows are
# named.
sframe_blank_id_sentence <- function(rows) {
  k <- length(rows)
  named <- as.character(utils::head(rows, 10))
  if (k > 10) named <- c(named, paste(k - 10, "more"))
  sprintf("%s no respondent ID: %s %s. A repeat of %s cannot be checked.",
          if (k == 1) "1 response has" else paste(k, "responses have"),
          if (k == 1) "row" else "rows", sframe_and_list(named),
          if (k == 1) "it" else "them")
}

# One row per respondent and reason they were flagged, with whether the
# reason excludes them under `exclude` (and the attention checks' own
# fail_action). The respondent is named by id where there is one.
sframe_quality_flag_table <- function(n, ids, attention, timing, straightline,
                                      missing, duplicates, scale_labels,
                                      exclude, range = NULL, screening = list(),
                                      removed = integer(0)) {
  who <- if (!is.null(ids)) as.character(ids) else paste0("Row ", seq_len(n))
  blank <- sframe_id_blank(who)
  who[blank] <- paste0("Row ", seq_len(n))[blank]
  out <- list()
  add <- function(rows, check, reason, excluded) {
    if (length(rows) == 0) return(invisible())
    out[[length(out) + 1L]] <<- data.frame(
      row = as.integer(rows), respondent = who[rows], check = check,
      reason = reason, excluded = rep(excluded, length.out = length(rows)),
      stringsAsFactors = FALSE)
  }
  add(removed, "Removed response", "Response removed from the analysis by an amendment", TRUE)
  for (a in attention) {
    # "Failed the attention check (instructed answer: Agree)", or "Failed the
    # instructional attention check" where the label already names one.
    lab <- sub("^([A-Z])([a-z])", "\\L\\1\\E\\2", a$label, perl = TRUE)
    add(a$failed_rows, "Attention check",
        if (grepl("attention check$", lab, ignore.case = TRUE)) paste("Failed the", lab)
        else paste0("Failed the attention check (", lab, ")"),
        identical(a$fail_action, "exclude"))
  }
  if (length(timing$flagged_rows)) {
    add(timing$flagged_rows, "Too fast",
        sprintf("Took %s seconds, under the cut-off of %s seconds",
                format(round(timing$durations_sec[timing$flagged_rows]), trim = TRUE),
                format(round(timing$threshold_seconds), trim = TRUE)),
        "speed" %in% exclude)
  }
  for (sc in screening) {
    add(sc$flagged_rows, "Screening answer",
        sprintf("Answered %s to \u201c%s\u201d, an answer the plan excludes",
                sc$answer_words[sc$flagged_rows], sc$label),
        TRUE)
  }
  for (sl in straightline) {
    if (!length(sl$flagged_rows)) next
    if (identical(sl$scope, "survey")) {
      add(sl$flagged_rows, "Straight-lining",
          "Gave the same answer to every rating question in the survey",
          "straightline" %in% exclude)
      next
    }
    lab <- unname(scale_labels[sl$scale_id])
    if (length(lab) != 1 || is.na(lab)) lab <- sl$scale_id
    add(sl$flagged_rows, "Straight-lining",
        paste0("Gave the same answer to every item of ", lab),
        "straightline" %in% exclude)
  }
  if (length(missing$flagged_rows)) {
    early <- missing$flagged_rows %in% (missing$stopped_early %||% integer(0))
    rate <- ifelse(early, missing$respondent_miss[missing$flagged_rows],
                   (missing$respondent_miss_required %||% missing$respondent_miss)[missing$flagged_rows])
    add(missing$flagged_rows, "Missing answers",
        ifelse(early,
               sprintf("Answered none of the optional questions and left %.0f%% of the questions shown unanswered, above the %.0f%% threshold",
                       rate * 100, missing$flagged_threshold * 100),
               sprintf("Left %.0f%% of the %squestions shown unanswered, above the %.0f%% threshold",
                       rate * 100, if (isTRUE(missing$counts_required_only)) "required " else "",
                       missing$flagged_threshold * 100)),
        "missing" %in% exclude)
  }
  if (isTRUE(duplicates$checked) && !is.null(ids)) {
    rep_rows <- sframe_repeated_id_rows(ids)
    add(rep_rows, "Duplicate",
        sprintf("Respondent ID %s appears more than once", who[rep_rows]),
        ("duplicate" %in% exclude) & rep_rows %in% sframe_repeated_id_rows(ids, later = TRUE))
  }
  if (length(duplicates$answer_rows)) {
    add(duplicates$answer_rows, "Duplicate",
        sprintf("Same answers as %s, started %s minutes later",
                who[duplicates$answer_of],
                format(round(duplicates$answer_minutes, 1))),
        "duplicate" %in% exclude)
  }
  rv <- range$values
  if (!is.null(rv) && nrow(rv) > 0) {
    add(rv$row, "Outside the accepted range",
        sprintf("Answered %s to \u201c%s\u201d, outside the accepted range %s",
                format(rv$value, trim = TRUE), rv$label, rv$range),
        "range" %in% exclude)
  }
  if (length(out) == 0) {
    return(data.frame(row = integer(0), respondent = character(0),
                      check = character(0), reason = character(0),
                      excluded = logical(0), stringsAsFactors = FALSE))
  }
  flags <- do.call(rbind, out)
  flags <- flags[order(flags$row), , drop = FALSE]
  rownames(flags) <- NULL
  flags
}

# Which cells hold no answer because skip logic never showed the question.
# A respondent the branching did not ask leaves an empty cell that is not a
# missing answer, so the missingness figures leave it out of both the count
# and the base. Returns a logical matrix, 1 row per respondent and 1 column
# per name in `cols`, TRUE where that column's item was hidden for that
# respondent. Without branching rules, or without an instrument, every cell
# is FALSE. Visibility is worked out from the respondent's own answers, as
# the survey page does: a hidden controlling question counts as unanswered,
# and a multi-select controls through the options its columns mark as chosen.
sframe_hidden_cells <- function(data, instrument, cols) {
  hidden <- matrix(FALSE, nrow(data), length(cols), dimnames = list(NULL, cols))
  if (is.null(instrument) || !inherits(instrument, "sframe") ||
      nrow(data) == 0 || length(cols) == 0) return(hidden)
  lookup <- sframe_branch_lookup(instrument)
  if (length(lookup) == 0) return(hidden)
  items <- instrument$items %||% list()
  item_ids <- vapply(items, function(it) as.character(it$id %||% "")[1], character(1))
  # The columns each branched item posts, among those asked about.
  owned <- list()
  for (k in seq_along(items)) {
    id <- item_ids[[k]]
    if (!nzchar(id) || is.null(lookup[[id]])) next
    mine <- intersect(sframe_item_response_columns(instrument, items[[k]]), cols)
    if (length(mine)) owned[[id]] <- mine
  }
  if (length(owned) == 0) return(hidden)
  deps <- unique(unlist(lapply(lookup, function(rules) vapply(rules, function(r)
    as.character(r$depends_on %||% "")[1], character(1)))))
  deps <- deps[nzchar(deps)]
  # How each controlling answer is read from the data.
  readers <- lapply(stats::setNames(deps, deps), function(id) {
    if (id %in% names(data)) {
      v <- data[[id]]
      return(function(r) { x <- v[r]; if (is.factor(x)) as.character(x) else x })
    }
    k <- match(id, item_ids)
    if (!is.na(k) && identical(items[[k]]$type, "multiple_choice")) {
      opt_cols <- setdiff(intersect(sframe_item_expansion_columns(instrument, items[k]), names(data)),
                          paste0(id, "__other_text"))
      opts <- sub(paste0("^", id, "__"), "", opt_cols)
      marks <- lapply(opt_cols, function(cc) suppressWarnings(as.numeric(as.character(data[[cc]]))))
      return(function(r) opts[vapply(marks, function(m) isTRUE(m[r] == 1), logical(1))])
    }
    function(r) NULL
  })
  for (r in seq_len(nrow(data))) {
    input <- lapply(readers, function(f) f(r))
    for (id in names(owned)) {
      if (!sframe_item_visible(list(id = id), input, lookup)) hidden[r, owned[[id]]] <- TRUE
    }
  }
  hidden
}

# The quality summary both report engines print, with the number excluded
# under the plan when the plan excludes anyone.
sframe_quality_summary_table <- function(qr, on = sframe_exclusions_on()) {
  metric <- c("Respondents", "Items", "Flagged", "Flag rate")
  value <- c(qr$summary$n_respondents, qr$summary$n_items, qr$summary$n_flagged,
             sprintf("%.1f%%", qr$summary$flag_rate * 100))
  n_ex <- qr$summary$n_excluded %||% 0L
  if (n_ex > 0 && isTRUE(on)) {
    metric <- c(metric, "Excluded under the plan", "Analysed")
    value <- c(value, n_ex, qr$summary$n_respondents - n_ex)
  }
  data.frame(Metric = metric, Value = as.character(value), stringsAsFactors = FALSE)
}

# The respondents the plan excludes, with the reasons, and a sentence that
# says the analyses leave them out. NULL when no one is excluded.
sframe_quality_exclusion_table <- function(qr, on = sframe_exclusions_on()) {
  ex <- qr$exclusions
  if (is.null(ex) || nrow(ex) == 0 || !isTRUE(on)) return(NULL)
  n_used <- qr$summary$n_respondents - nrow(ex)
  list(
    table = data.frame(Respondent = ex$respondent, Reasons = ex$reasons,
                       stringsAsFactors = FALSE),
    sentence = sprintf(paste0("The plan excludes %s for the reasons shown, so every ",
                              "analysis and table after this section uses the ",
                              "remaining %s."),
                       sframe_count_noun(nrow(ex), "respondent"),
                       sframe_count_noun(n_used, "respondent")))
}

# Where straight-lining is checked: each scale and grid, the whole survey, or
# both. The whole survey is reported under a name no scale id can take (an id
# has no space).
sframe_straightline_scopes <- c("scale", "survey", "both")
sframe_survey_straightline_id <- "Whole survey"

# Every rating answer in the questionnaire, in its order: the rating
# questions, the rows of each grid and the items of each scale.
sframe_rating_columns <- function(instrument) {
  cols <- unlist(lapply(instrument$items %||% list(), function(it) {
    if (as.character(it$type %||% "")[1] %in% c("likert", "matrix")) {
      sframe_item_response_columns(instrument, it)
    }
  }), use.names = FALSE)
  unique(c(cols, unlist(lapply(instrument$scales %||% list(), function(s) s$items),
                        use.names = FALSE)))
}

# What is wrong with an exclude_answers setting, as sentences, or none. It
# names questions by id, each with the codes that exclude.
sframe_exclude_answers_problems <- function(x, instrument) {
  if (is.null(x) || length(x) == 0) return(character(0))
  if (!is.list(x) && !is.character(x)) {
    return("it must be a named list: each name a question's id, each value the codes that exclude.")
  }
  nm <- names(x)
  if (is.null(nm) || any(is.na(nm) | !nzchar(nm))) {
    return("it must be a named list: each name a question's id, each value the codes that exclude.")
  }
  out <- character(0)
  items <- instrument$items %||% list()
  ids <- vapply(items, function(it) as.character(it$id %||% "")[1], character(1))
  for (id in nm) {
    vals <- as.character(unlist(x[[id]], use.names = FALSE))
    k <- match(id, ids)
    if (is.na(k)) {
      out <- c(out, paste0("it names the question '", id, "', which the questionnaire does not have."))
      next
    }
    it <- items[[k]]
    if (!identical(sframe_item_response_columns(instrument, it), id)) {
      out <- c(out, paste0("the question '", id, "' posts more than 1 column, so 1 answer to it ",
                           "cannot be named. Name a single choice, rating or number question."))
      next
    }
    if (!length(vals) || any(is.na(vals) | !nzchar(trimws(vals)))) {
      out <- c(out, paste0("the question '", id, "' names no answer that excludes."))
      next
    }
    cs <- sframe_item_choice_set(instrument, it)
    if (!is.null(cs)) {
      stray <- setdiff(vals, as.character(unlist(cs$values)))
      if (length(stray)) {
        out <- c(out, paste0("the question '", id, "' has no answer coded ",
                             paste(stray, collapse = ", "), ". Its codes are ",
                             paste(as.character(unlist(cs$values)), collapse = ", "), "."))
      }
    }
  }
  out
}

# What is wrong with an exclude_respondents setting, as sentences, or none.
# It lists respondent ids, each a non-empty text.
sframe_exclude_respondents_problems <- function(x) {
  if (is.null(x) || length(x) == 0) return(character(0))
  ok <- (is.character(x) || is.list(x)) &&
    all(vapply(as.list(x), function(v) is.atomic(v) && length(v) == 1 && !is.na(v) &&
                 nzchar(trimws(as.character(v))), logical(1)))
  if (!ok) return("it must list respondent ids, each a non-empty text such as \"DEMO-051\".")
  character(0)
}

# Respondents removed from the analysis by an amendment. A removal is held on
# the plan's data quality question, the first, which sframe_plan_quality()
# reads, as options$exclude_respondents. A plan with no such question gets
# one that carries the removal and nothing else, and loses it when the last
# respondent is put back, so putting everyone back leaves the plan as it was.
sframe_removed_respondents <- function(instrument) {
  k <- sframe_quality_block_index(instrument)
  if (is.na(k)) return(character(0))
  as.character(unlist(instrument$analysis_plan[[k]]$options$exclude_respondents %||% character(0),
                      use.names = FALSE))
}

sframe_quality_block_index <- function(instrument) {
  is_q <- vapply(instrument$analysis_plan %||% list(), function(b)
    identical(tryCatch(sframe_analysis_method(b), error = function(e) ""), "quality"), logical(1))
  if (any(is_q)) which(is_q)[1] else NA_integer_
}

# The respondent id column the plan's quality screen reads: the one its data
# quality question names, else respondent_id. NULL when the data lack it.
sframe_plan_respondent_column <- function(data, instrument) {
  k <- sframe_quality_block_index(instrument)
  b <- if (is.na(k)) list() else instrument$analysis_plan[[k]]
  opts <- if (is.list(b$options)) b$options else list()
  given <- as.character(unlist(opts$respondent_id %||%
                                 sframe_role_values(b$roles %||% list(), "respondent_id")))
  col <- if (length(given) && !is.na(given[1]) && nzchar(given[1])) given[1] else "respondent_id"
  if (col %in% names(data)) col else NULL
}

# A data quality question that only carries removed responses: no roles and
# no option but exclude_respondents. Removing a response adds one to a plan
# that has none, so it is no change to the plan's analyses.
sframe_removal_carrier <- function(block) {
  if (!is.list(block) ||
      !identical(tryCatch(sframe_analysis_method(block), error = function(e) ""), "quality")) {
    return(FALSE)
  }
  opts <- if (is.list(block$options)) block$options else list()
  length(unlist(block$roles %||% list())) == 0 && length(opts) > 0 &&
    identical(names(opts), "exclude_respondents")
}

sframe_set_removed_respondents <- function(instrument, ids) {
  ids <- unique(as.character(unlist(ids, use.names = FALSE)))
  ids <- ids[!is.na(ids) & nzchar(ids)]
  plan <- instrument$analysis_plan %||% list()
  k <- sframe_quality_block_index(instrument)
  if (is.na(k)) {
    if (!length(ids)) return(instrument)
    taken <- vapply(plan, function(b) as.character(b$id %||% "")[1], character(1))
    n <- length(plan) + 1L
    while (paste0("RQ", n) %in% taken) n <- n + 1L
    plan[[length(plan) + 1L]] <- list(
      id = paste0("RQ", n),
      research_question = "Which responses were removed from the analysis, and why?",
      family = "data_quality", method = "quality", roles = list(),
      options = list(exclude_respondents = as.list(ids)))
  } else if (!length(ids) && sframe_removal_carrier(plan[[k]])) {
    plan[[k]] <- NULL
  } else {
    opts <- if (is.list(plan[[k]]$options)) plan[[k]]$options else list()
    opts$exclude_respondents <- if (length(ids)) as.list(ids) else NULL
    plan[[k]]$options <- opts
  }
  instrument$analysis_plan <- plan
  instrument
}

# The answers that exclude, 1 entry per question named: its label, the rows
# that gave an excluding answer, and each row's answer in words.
sframe_screening_check <- function(data, instrument, exclude_answers) {
  if (is.null(exclude_answers) || length(exclude_answers) == 0) return(list())
  out <- list()
  items <- instrument$items %||% list()
  for (id in names(exclude_answers)) {
    it <- Filter(function(x) identical(x$id, id), items)[[1]]
    vals <- as.character(unlist(exclude_answers[[id]], use.names = FALSE))
    given <- if (id %in% names(data)) trimws(as.character(data[[id]])) else rep(NA_character_, nrow(data))
    rows <- which(!is.na(given) & given %in% vals)
    cs <- sframe_item_choice_set(instrument, it)
    labs <- if (!is.null(cs)) stats::setNames(as.character(unlist(cs$labels)),
                                             as.character(unlist(cs$values))) else character(0)
    words <- ifelse(given %in% names(labs), unname(labs[given]), given)
    out[[id]] <- list(
      item_id = id,
      label = as.character(it$label %||% id)[1],
      values = vals,
      value_words = ifelse(vals %in% names(labs), unname(labs[vals]), vals),
      checked = id %in% names(data),
      flagged_rows = rows,
      answer_words = paste0("\u201c", words, "\u201d"))
  }
  out
}

# Bursts of arrivals: each stretch in which at least `count` responses
# arrived within `minutes`, by the collector's arrival time in UTC.
# Overlapping stretches join into 1. Rows with no readable arrival time are
# left out and counted.
sframe_response_bursts <- function(data, count = 20L, minutes = 10) {
  empty <- data.frame(first = as.POSIXct(character(0), tz = "UTC"),
                      last = as.POSIXct(character(0), tz = "UTC"), n = integer(0))
  out <- list(checked = FALSE, count = count, minutes = minutes, table = empty,
              rows = list(), n_no_time = 0L)
  if (is.null(count)) return(out)
  if (!is.numeric(count) || length(count) != 1L || is.na(count) || count < 2 ||
      count != round(count)) {
    rlang::abort("`burst_count` is a whole number of 2 or more, or NULL to turn the check off.",
                 class = "sframe_error")
  }
  if (!is.numeric(minutes) || length(minutes) != 1L || is.na(minutes) || minutes <= 0) {
    rlang::abort("`burst_minutes` is a number of minutes above 0.", class = "sframe_error")
  }
  out$count <- as.integer(count)
  if (!is.data.frame(data) || !"sframe_received_at" %in% names(data)) return(out)
  t <- sframe_arrival_times(data$sframe_received_at)
  out$n_no_time <- sum(is.na(t))
  if (all(is.na(t))) return(out)
  out$checked <- TRUE
  rows <- which(!is.na(t))
  rows <- rows[order(t[rows])]
  s <- as.numeric(t[rows])
  # The last arrival within the stretch that opens at each arrival.
  end <- findInterval(s + minutes * 60, s)
  hit <- which(end - seq_along(s) + 1L >= count)
  if (!length(hit)) return(out)
  starts <- hit
  ends <- end[hit]
  reach <- cummax(ends)
  group <- cumsum(c(TRUE, starts[-1] > reach[-length(reach)]))
  first <- tapply(starts, group, min)
  last <- tapply(ends, group, max)
  out$rows <- unname(Map(function(a, b) sort(rows[a:b]), first, last))
  out$table <- data.frame(
    first = as.POSIXct(s[first], origin = "1970-01-01", tz = "UTC"),
    last = as.POSIXct(s[last], origin = "1970-01-01", tz = "UTC"),
    n = as.integer(last - first + 1L), row.names = NULL)
  out
}

