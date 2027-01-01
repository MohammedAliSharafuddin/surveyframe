# data-raw/build_demo_library.R
# Builds the surveyframe demo library: 27 small, single-purpose instruments
# with seeded response data, written to inst/extdata/demos/.
#
# Each demo does one job, so a failure points at one method rather than at a
# 34-block instrument, and a reader can hold the whole questionnaire in view.
# Specification, including every seed and the effect simulated into each
# dataset, is in the plan this was built from.
#
# Tracked on main and kept out of the tarball by
# .Rbuildignore, as data-raw/ is. It reproduces the committed demo files byte
# for byte: a demo already in inst/extdata/demos keeps its created_at, the
# thank-you text the demos shipped with is kept (the package default became
# "Thank you for participating." after they were sealed, and changing it
# would move every hash), an amendment recorded again keeps the time it was
# first recorded, and the results table is the package's own
# sframe_demo_results_table(), which the parity tests read. Each demo's
# study, author, wording, hypotheses and decision rules come from
# data-raw/demo_stories.R.
#
# Run from the repository root:  Rscript data-raw/build_demo_library.R

devtools::load_all(quiet = TRUE)
# Each demo's study, author, wording, hypotheses and decision rules.
source(file.path("data-raw", "demo_stories.R"))
# Category shares, item correlations and path sizes read from psych::bfi and
# seminr::mobi by data-raw/demo_calibration.R (plan step 2, 2026-11-26).
source(file.path("data-raw", "demo_calibration_targets.R"))

out_dir <- file.path("inst", "extdata", "demos")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---------------------------------------------------------------------------
# Shared simulation helpers
# ---------------------------------------------------------------------------
# One approach across the library, so the generator stays short: draw the
# latent quantity, add the stated effect, map it onto the item's response
# scale, and apply missingness last so an effect survives in the complete
# cases whatever gets blanked.

#' A latent normal cut at given category shares: what an ordinal item is.
#'
#' `shares` are the proportions of each category from the lowest up. The cut
#' points are the normal quantiles of their running sum, so a standard normal
#' latent reproduces the shares exactly in expectation. findInterval() keeps
#' a category with a share of 0 empty rather than failing on tied cuts.
cut_at <- function(latent, shares) {
  cuts <- stats::qnorm(cumsum(shares)[-length(shares)])
  as.integer(findInterval(latent, cuts) + 1L)
}

#' A latent normal cut into k ordered bands, which is what a Likert item is.
#'
#' The 5-point shares since 2026-11-26 are those of the 25 psych::bfi items,
#' each scored in its keyed direction and pooled, with the 2 middle points
#' of the 6-point source merged: about 7, 11, 32, 27 and 22 per cent from
#' "Strongly disagree" to "Strongly agree" (demo_calibration$lik_default).
#' Fixed cuts leaning towards agreement were used from 2026-11-23, and equal
#' shares before that, a flat bar chart no real survey shows. A reverse
#' worded item, written as 6 minus the band, leans towards disagreement.
lik <- function(latent, k = 5) {
  if (k == 5) return(cut_at(latent, demo_calibration$lik_default))
  as.integer(cut(latent, breaks = stats::qnorm(seq(0, 1, length.out = k + 1)),
                 labels = FALSE, include.lowest = TRUE))
}

#' Items drawn together: multivariate normal at a target correlation matrix,
#' each column cut at its own category shares.
#'
#' This is how the scale demos come out ordinal, skewed and correlated the
#' way the published items they are calibrated to are. `R` is a latent
#' (polychoric) correlation matrix and `shares` a list of category shares, 1
#' per column.
mvn_items <- function(n, R, shares) {
  z <- MASS::mvrnorm(n, mu = rep(0, ncol(R)), Sigma = R)
  out <- vapply(seq_len(ncol(R)), function(j) cut_at(z[, j], shares[[j]]),
                integer(n))
  colnames(out) <- colnames(R)
  out
}

#' bfi items, some turned to their keyed direction: a reverse-keyed item
#' becomes a positively worded one by reversing its shares and the sign of
#' its correlations.
bfi_block <- function(items, flip = character()) {
  R <- demo_calibration$bfi_poly[items, items]
  s <- ifelse(items %in% flip, -1, 1)
  R <- R * outer(s, s)
  shares <- lapply(items, function(i) {
    p <- demo_calibration$bfi_p5[[i]]
    if (i %in% flip) rev(p) else p
  })
  list(R = R, shares = shares)
}

#' A truncated normal on a slider's declared range.
slid <- function(n, mean, sd, lo, hi) {
  round(pmin(hi, pmax(lo, stats::rnorm(n, mean, sd))))
}

#' Blank a proportion of a column, missing completely at random.
mcar <- function(x, p = 0.03) {
  if (p <= 0) return(x)
  i <- which(stats::runif(length(x)) < p)
  x[i] <- NA
  x
}

#' Respondent ids and the 2 timestamp columns every collector writes.
# `start` and `days` spread the starts evenly over a collection window of
# 14 days by default. first_survey asks which day of the event a respondent
# came, so its answers start after the event ends. Completion times are set
# in write_demo() by time_answers(), once the questionnaire is known.
frame_of <- function(n, seed_offset = 0, start = NULL, days = 14) {
  gap <- round(days * 86400 / n)
  start <- if (is.null(start)) {
    as.POSIXct("2026-06-01 09:00:00", tz = "UTC") + seed_offset * 60
  } else {
    as.POSIXct(start, tz = "UTC")
  }
  # Demonstration data cannot pass as collected data:
  # DEMO- ids and a data_status column that names it, which surveyframe
  # reads to stamp every output made from it.
  data.frame(
    respondent_id = sprintf("DEMO-%03d", seq_len(n)),
    started_at    = format(start + (seq_len(n) - 1) * gap, "%Y-%m-%dT%H:%M:%SZ"),
    submitted_at  = format(start + (seq_len(n) - 1) * gap + 240, "%Y-%m-%dT%H:%M:%SZ"),
    data_status   = sframe_demo_data_status,
    stringsAsFactors = FALSE
  )
}

# Runs `code` on a random stream of its own and puts the build's stream back,
# so drawing completion times or planted problems leaves every calibrated
# answer drawn after it as it was.
with_own_seed <- function(seed, code) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = globalenv())
  on.exit(if (had) assign(".Random.seed", old, envir = globalenv())
          else rm(".Random.seed", envir = globalenv()), add = TRUE)
  set.seed(seed)
  code
}

# The columns a respondent answers, display-only items left out.
answer_columns <- function(instrument) {
  unique(unlist(lapply(instrument$items, function(it) {
    if (as.character(it$type)[1] %in% c("section_break", "text_block")) return(NULL)
    surveyframe:::sframe_item_response_columns(instrument, it)
  }), use.names = FALSE))
}

# Completion times. Log-normal around a median of 6 to 10 seconds a question,
# drawn once per demo on its own stream, and never under 45% of that median,
# so no calibrated respondent falls under the speeder cut-off of a third of
# the median. A planted speeder's time is set as a share of the median in the
# "speed_share" attribute, named by respondent id.
time_answers <- function(responses, instrument, name) {
  k <- length(answer_columns(instrument))
  timed <- with_own_seed(5000 + sum(utf8ToInt(name)), {
    med <- stats::runif(1, 6, 10) * k
    list(med = med, dur = pmax(round(0.45 * med),
                               round(stats::rlnorm(nrow(responses), log(med), 0.3))))
  })
  dur <- timed$dur
  share <- attr(responses, "speed_share")
  if (length(share)) {
    hit <- match(names(share), responses$respondent_id)
    stopifnot(!anyNA(hit))
    dur[hit] <- pmax(3, round(share * timed$med))
  }
  st <- as.POSIXct(responses$started_at, tz = "UTC", format = "%Y-%m-%dT%H:%M:%SZ")
  responses$submitted_at <- format(st + dur, "%Y-%m-%dT%H:%M:%SZ")
  responses
}

# Missing completely at random over `cols`, about `p` of the cells, never
# more than 1 cell for a respondent, so no calibrated respondent passes the
# 20% missing threshold. Drawn on its own stream.
mcar_cells <- function(df, cols, p, seed, rows = seq_len(nrow(df))) {
  with_own_seed(seed, {
    m <- round(p * length(rows) * length(cols))
    who <- sort(sample(rows, m))
    for (i in who) df[i, sample(cols, 1)] <- NA
  })
  df
}

# Appends planted respondents after the calibrated ones, with continuing
# DEMO- ids. `rows` is a list of named lists of answers. Each starts `gap`
# seconds after the one before, or `minutes` after the last calibrated
# respondent when it sets `minutes` (a duplicate sent again soon after).
append_respondents <- function(df, rows, gap) {
  last <- as.POSIXct(df$started_at[nrow(df)], tz = "UTC", format = "%Y-%m-%dT%H:%M:%SZ")
  share <- attr(df, "speed_share")
  for (k in seq_along(rows)) {
    row <- df[nrow(df), , drop = FALSE]
    row[1, setdiff(names(row), c("respondent_id", "started_at", "submitted_at",
                                 "data_status"))] <- NA
    spec <- rows[[k]]
    for (col in setdiff(names(spec), c("minutes", "speed_share"))) row[[col]] <- spec[[col]]
    id <- sprintf("DEMO-%03d", nrow(df) + 1L)
    row$respondent_id <- id
    when <- if (!is.null(spec$minutes)) last + spec$minutes * 60 else last + k * gap
    row$started_at <- format(when, "%Y-%m-%dT%H:%M:%SZ")
    if (!is.null(spec$speed_share)) share[id] <- spec$speed_share
    df <- rbind(df, row)
  }
  attr(df, "speed_share") <- share
  df
}

# A respondent's answers, copied from row `i` of `df`.
answers_of <- function(df, i) {
  as.list(df[i, setdiff(names(df), c("respondent_id", "started_at", "submitted_at",
                                     "data_status")), drop = FALSE])
}

# The data quality question of the 3 demos with planted problems, and the
# exclusion rule it declares.
quality_rq <- function(id, straightline = TRUE) list(
  id = id, research_question = "Which respondents does the plan exclude, and why?",
  family = "data_quality", method = "quality", roles = list(),
  options = list(speed_ratio = 1/3,
                 exclude = c("speed", if (straightline) "straightline", "missing", "duplicate")))

# ---------------------------------------------------------------------------
# Writing a demo out
# ---------------------------------------------------------------------------
# 4 artefacts per demo: the instrument, the responses, a codebook carrying
# variable and value labels so the data means something outside R, and the
# results table surveyframe itself produces, which is the reference a reader
# compares against when they run the same data through another package.

written <- list()

#' The standard branding, applied on demand rather than baked into a fixture.
#'
#' One definition serves every demo, so a reader sees a welcome page and a logo
#' on the demo that matches their own survey, and no fixture on disk changes.
sframe_demo_branding_block <- function(mode = "standard") {
  list(
    mode = mode,
    theme = "#2563eb",
    submit_label = "Send my feedback",
    welcome = list(
      title = "Thank you for coming",
      intro_text = paste("This takes about 3 minutes. Your answers help us",
                         "plan next year's event."),
      consent_text = "I am happy for my answers to be used in the event report.",
      consent_required = TRUE,
      start_label = "Start"),
    thankyou = list(
      # f2fd4ae re-sealed branded_survey with the shorter thanks, and the 2
      # conversational demos keep the text they were sealed with.
      message = if (identical(mode, "conversational")) {
        "Thank you. Your feedback has been recorded."
      } else "Thank you for your feedback.",
      redirect_url = "",
      show_download = TRUE),
    header = list(
      institution = "Riverside Conference Centre",
      logo_base64 = "",
      show_progress = TRUE)
  )
}

# The thank-you text the unbranded demos were sealed with.
shipped_thankyou <- "Thank you for completing this survey."

# A demo already written keeps the created_at it was sealed with, so a rerun
# reproduces its hash. A new demo takes the time it is first written.
shipped_created_at <- function(path, fallback) {
  if (!file.exists(path)) return(fallback)
  jsonlite::fromJSON(path, simplifyVector = FALSE)$meta$created_at %||% fallback
}

# An amendment recorded again on a rerun keeps the time it was first
# recorded, when it discloses the same change (the same reason, tier, author
# and deviation report), so a rerun reproduces the file. Its content hashes
# are those of this run. The log's chain runs on the content hashes, which
# the time is not part of.
shipped_amendments <- function(path, amendments) {
  if (!file.exists(path) || !length(amendments)) return(amendments)
  old <- jsonlite::fromJSON(path, simplifyVector = FALSE)$amendments
  same <- function(a, b) {
    keys <- c("reason_code", "reason_text", "tier", "author", "deviation_report")
    identical(lapply(a[keys], as.character), lapply(b[keys], as.character))
  }
  for (k in seq_len(min(length(old), length(amendments)))) {
    if (same(old[[k]], amendments[[k]]) && !is.null(old[[k]]$timestamp)) {
      amendments[[k]]$timestamp <- old[[k]]$timestamp
    }
  }
  amendments
}

write_demo <- function(name, instrument, responses, run_plan = TRUE,
                       reuse_responses = NULL) {
  sframe_path <- file.path(out_dir, paste0(name, ".sframe"))
  csv_path    <- file.path(out_dir, paste0(name, "_responses.csv"))
  instrument <- apply_story(instrument, demo_stories[[name]])

  # Every unbranded demo ships with welcome, consent and thank-you screens.
  if (length(instrument$render) == 0) {
    instrument$render <- surveyframe:::sframe_demo_screens(instrument$meta$title)
    instrument$render$thankyou$message <- shipped_thankyou
  }
  instrument$meta$created_at <- shipped_created_at(sframe_path,
                                                   instrument$meta$created_at)
  instrument$amendments <- shipped_amendments(sframe_path,
                                              instrument$amendments)
  # Round-trip before writing so the stored hash is the settled one, the same
  # step build_mcdm_fixture.R takes.
  tmp <- tempfile(fileext = ".sframe")
  write_sframe(instrument, tmp, overwrite = TRUE)
  instrument <- read_sframe(tmp)
  write_sframe(instrument, sframe_path, overwrite = TRUE)
  # Demos 18 to 22 share an existing response file, since only the render
  # block or the provenance differs. Duplicating the data would suggest the
  # studies differ when they do not.
  # Completion times are drawn here, where the questionnaire is known. A demo
  # that shares another's responses takes them as written, times included.
  if (is.null(reuse_responses)) {
    responses <- time_answers(responses, instrument, name)
    attr(responses, "speed_share") <- NULL
    utils::write.csv(responses, csv_path, row.names = FALSE, na = "")
  } else {
    responses <- written[[reuse_responses]]$responses
  }

  # Run the plan here rather than trusting the block count. A block with an
  # unavailable method still counts as a block and still renders, so a demo
  # can ship an erroring section and look complete. Caught exactly that on the
  # first demo: "frequencies" is not a method, "frequency" is.
  status <- "not run"
  if (isTRUE(run_plan)) {
    # As sframe_demo() reads it: a demo may hold a value the instrument does
    # not accept on purpose (first_survey's age of 330), kept and named.
    r <- withCallingHandlers(
      read_responses(responses, instrument, respondent_id = "respondent_id",
                     meta_cols = c("started_at", "submitted_at",
                                   intersect(c("data_status", "survey_weight"), names(responses)))),
      sframe_problems_warning = function(w) invokeRestart("muffleWarning"))
    res <- run_analysis_plan(r, instrument)
    errs <- Filter(function(b) !is.null(b$error), res)
    # A block whose method needs an optional package that is absent here is a
    # legitimate skip, and the package guards those methods deliberately. A
    # block that errors for any other reason is a broken demo and stops the
    # build.
    absent <- vapply(errs, function(b)
      grepl("install|not installed|requires the|cannot be loaded|is required",
            b$error, ignore.case = TRUE), logical(1))
    real <- errs[!absent]
    if (length(real)) {
      stop(sprintf("%s: %d plan block(s) errored, first is: %s", name,
                   length(real), real[[1]]$error), call. = FALSE)
    }
    status <- sprintf("%d blocks ok%s", length(res),
                      if (any(absent)) sprintf(", %d skipped for a missing package",
                                               sum(absent)) else "")
    # The results table is the reference a reader compares against when they
    # run this data through another package.
    utils::write.csv(sframe_demo_results_table(res),
                     file.path(out_dir, paste0(name, "_results.csv")),
                     row.names = FALSE, na = "")
  }
  utils::write.csv(sframe_demo_codebook(instrument),
                   file.path(out_dir, paste0(name, "_codebook.csv")),
                   row.names = FALSE, na = "")

  written[[name]] <<- list(instrument = instrument, n = nrow(responses),
                           responses = responses)
  cat(sprintf("  %-26s %2d items, n = %3d, %s\n", name,
              length(instrument$items), nrow(responses), status))
  invisible(instrument)
}

#' A flat codebook carrying variable labels and value labels.
#'
#' codebook_report() gives the variable label and names the choice set, and
#' stops there. The code-to-text mapping lives on the instrument in
#' sf_choice_sets() and reaches neither the codebook nor the CSV, so a student
#' importing dm_1 into SPSS or jamovi gets bare integers. This flattens both
#' into 1 long table any package can read. A numeric or slider question's
#' accepted range is given as its value label.
sframe_demo_codebook <- function(instrument) {
  cs <- sf_choice_sets(instrument)
  rows <- lapply(instrument$items, function(it) {
    if (it$type %in% c("section_break", "text_block")) return(NULL)
    set <- if (!is.null(it$choice_set)) cs[[it$choice_set]] else NULL
    if (is.null(set)) {
      # A numeric or slider question's accepted range stands as its label.
      rng <- surveyframe:::sframe_item_range_text(it)
      data.frame(item_id = it$id, item_label = it$label, type = it$type,
                 scale_id = it$scale_id %||% NA_character_,
                 value = NA_character_,
                 value_label = if (nzchar(rng)) paste("Accepted values", rng) else NA_character_,
                 stringsAsFactors = FALSE)
    } else {
      data.frame(item_id = it$id, item_label = it$label, type = it$type,
                 scale_id = it$scale_id %||% NA_character_,
                 value = as.character(set$values),
                 value_label = as.character(set$labels),
                 stringsAsFactors = FALSE)
    }
  })
  do.call(rbind, rows)
}


`%||%` <- function(x, y) if (is.null(x)) y else x

# ---------------------------------------------------------------------------
# The shared world
# ---------------------------------------------------------------------------
# Every demo belongs to one study of an event, its attendees and its sessions.
# An event reads as a conference, a training day, a health promotion event, a
# product launch or a community meeting, so a reader in any field meets a
# recognisable version of it.

agree5 <- function(id = "agree5") {
  sf_choices(id, values = 1:5,
             labels = c("Strongly disagree", "Disagree",
                        "Neither agree nor disagree", "Agree",
                        "Strongly agree"))
}
rate5 <- function(id = "rate5") {
  sf_choices(id, values = 1:5,
             labels = c("Poor", "Fair", "Good", "Very good", "Excellent"))
}

cat("Building the demo library\n")

# --- 1. first_survey -------------------------------------------------------
# Design, export, collect, describe. The smallest complete study.
set.seed(4101)
n <- 50
first_survey <- sf_instrument(
  title = "Event feedback", version = "1.0.0",
  description = "The shortest complete surveyframe study: 4 questions, 1 plan.",
  components = list(
    sf_choices("attendee", c("first_time", "returning"),
               c("This is my first time", "I have attended before")),
    sf_item("attendee_type", "Have you attended this event before?",
            type = "single_choice", choice_set = "attendee", required = TRUE),
    sf_item("age", "How old are you?", type = "numeric",
            slider_min = 18, slider_max = 99),
    sf_item("attended_on", "Which day did you attend? If you came on more than one day, choose the first.", type = "date",
            date_min = "2026-06-01", date_max = "2026-06-03"),
    agree5(),
    sf_item("attention", "To show you are reading each question, please choose Agree.",
            type = "likert", choice_set = "agree5"),
    sframe_attention_check("read_check", "attention", type = "instructional",
                           pass_values = 4, fail_action = "flag",
                           label = "Instructed answer: Agree"),
    sf_item("optional_intro", "A few optional questions", type = "section_break",
            section_intro = "These help us plan next year. Skip any you prefer to."),
    sf_item("why_ask", "We ask so we can improve the programme.",
            type = "text_block"),
    sf_item("suggestion", "What should we do differently next year?",
            type = "text")
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "What share of attendees came for the first time?",
         family = "descriptive", method = "frequency",
         roles = list(variables = "attendee_type")),
    list(id = "RQ2", research_question = "How old are attendees?",
         family = "descriptive", method = "descriptives",
         roles = list(variables = "age")),
    list(id = "RQ3", research_question = "Do first-time and returning attendees differ in age?",
         family = "group_comparison", method = "t_test_ind",
         roles = list(group = "attendee_type", outcome = "age")),
    quality_rq("RQ4", straightline = FALSE)
  )
)
fs <- frame_of(n, 1, start = "2026-06-03 18:00:00", days = 7)
fs$attendee_type <- sample(c("first_time", "returning"), n, TRUE, c(0.6, 0.4))
# Attendees are adults: the age question accepts 18 to 99, so a draw outside
# is held at the nearest limit, and the random stream is left as it was.
age_drawn        <- pmin(99, pmax(18, round(stats::rnorm(n, 38, 11))))
fs$age           <- mcar(age_drawn)
fs$attended_on   <- sample(c("2026-06-01", "2026-06-02", "2026-06-03"), n, TRUE)
fs$attention     <- 4L
fs$suggestion    <- mcar(sample(c("More networking time", "Longer breaks",
                                  "Better signage", "More practical sessions"),
                                n, TRUE), 0.06)
# 1 respondent skips the whole optional section, which is the case that
# reported 0 percent missing before 0.4.0 fixed it.
fs[1, "suggestion"] <- NA
# No calibrated respondent leaves 2 questions blank, which would pass the 20%
# threshold: a blank age beside a blank suggestion is answered again.
both <- is.na(fs$age) & is.na(fs$suggestion)
fs$age[both] <- age_drawn[both]
# Planted problems, about 10% of n, after the 50 calibrated respondents:
# DEMO-051 sends DEMO-050's answers again 4 minutes later; DEMO-052, -053 and
# -055 rush, at 15 to 20% of the median time, and DEMO-052 picks the wrong
# answer to the instructed question; DEMO-054 answers only the first question;
# DEMO-055 also types an age of 330 for 33, outside the accepted 18 to 99.
fs <- append_respondents(fs, list(
  c(answers_of(fs, n), list(minutes = 4)),
  list(attendee_type = "first_time", age = 19, attended_on = "2026-06-01",
       attention = 2L, speed_share = 0.15),
  list(attendee_type = "returning", age = 41, attended_on = "2026-06-03",
       attention = 4L, speed_share = 0.2),
  list(attendee_type = "first_time"),
  list(attendee_type = "first_time", age = 330, attended_on = "2026-06-02",
       attention = 4L, speed_share = 0.18)),
  gap = 7 * 86400 / n)
write_demo("first_survey", first_survey, fs)

# --- 2. likert_scale -------------------------------------------------------
# A scale, its alpha, and the item-rest correlations that show a weak item.
set.seed(4102)
n <- 50
likert_scale <- sf_instrument(
  title = "Was the event well organised?", version = "1.0.0",
  description = "One 4-item scale, and what reliability analysis says about it.",
  components = list(
    agree5(),
    sf_item("org_1", "The event ran to time.", type = "likert",
            choice_set = "agree5", scale_id = "organisation"),
    sf_item("org_2", "It was easy to find my way around.", type = "likert",
            choice_set = "agree5", scale_id = "organisation"),
    sf_item("attention", "To show you are reading each statement, please choose Disagree.",
            type = "likert", choice_set = "agree5"),
    sframe_attention_check("read_check", "attention", type = "instructional",
                           pass_values = 2, fail_action = "flag",
                           label = "Instructed answer: Disagree"),
    sf_item("org_3", "Staff were helpful when I had a question.", type = "likert",
            choice_set = "agree5", scale_id = "organisation"),
    sf_item("org_4", "I struggled to work out where to go.", type = "likert",
            choice_set = "agree5", scale_id = "organisation", reverse = TRUE),
    sf_scale("organisation", "Perceived organisation",
             items = c("org_1", "org_2", "org_3", "org_4"),
             reverse_items = "org_4")
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "How does the scale score overall?",
         family = "descriptive", method = "scale_descriptives", roles = list()),
    list(id = "RQ2", research_question = "Is the scale internally consistent?",
         family = "reliability", method = "reliability_alpha", roles = list()),
    list(id = "RQ3", research_question = "Is the scale internally consistent according to omega?",
         family = "reliability", method = "reliability_omega", roles = list()),
    list(id = "RQ4", research_question = "Does any item sit poorly with the rest?",
         family = "reliability", method = "item_diagnostics", roles = list()),
    quality_rq("RQ5")
  )
)
# Calibrated to bfi's Agreeableness items (2026-11-26): org_1 to org_3 take
# A2, A3 and A5, and org_4 takes A1, the reverse-keyed item that sits weakly
# with its scale in bfi itself. The 4 are drawn at their polychoric
# correlations and cut at their own 5-point shares, so org_4 is stored as
# answered (low on a positive scale) and the scale reverses it. The true
# alpha of these 4 items in bfi is .69 (demo_calibration$likert_scale_alpha),
# just under the .70 rule, and org_4's corrected item-total r is .32 there:
# the weak reverse item that dropping would lift alpha, which RQ4 shows.
ag <- bfi_block(c("A2", "A3", "A5", "A1"))
ind <- mvn_items(n, ag$R, ag$shares)
ls_df <- frame_of(n, 2)
ls_df$org_1 <- ind[, 1]; ls_df$org_2 <- ind[, 2]
ls_df$org_3 <- ind[, 3]; ls_df$org_4 <- ind[, 4]   # reverse worded, as answered
ls_df$attention <- 2L
# About 4% of the scale's answers left blank at random, 1 at most a person.
ls_df <- mcar_cells(ls_df, paste0("org_", 1:4), 0.04, 6102)
# Planted problems after the 50 calibrated respondents: DEMO-051 sends
# DEMO-050's answers again 3 minutes later; DEMO-052 rushes at random and
# picks the wrong answer to the instructed statement; DEMO-053 ticks Agree
# for every statement, the reverse-worded org_4 and the instructed one
# included; DEMO-054 leaves 2 of the scale's statements blank; DEMO-055
# rushes.
ls_df <- append_respondents(ls_df, list(
  c(answers_of(ls_df, n), list(minutes = 3)),
  list(org_1 = 5L, org_2 = 2L, org_3 = 4L, org_4 = 1L, attention = 4L, speed_share = 0.15),
  list(org_1 = 4L, org_2 = 4L, org_3 = 4L, org_4 = 4L, attention = 4L),
  list(org_1 = 4L, org_2 = 3L, attention = 2L),
  list(org_1 = 3L, org_2 = 4L, org_3 = 2L, org_4 = 3L, attention = 2L, speed_share = 0.2)),
  gap = 14 * 86400 / n)
write_demo("likert_scale", likert_scale, ls_df)

# --- 3. matrix_likert ------------------------------------------------------
# A matrix item expands into one column per row, id__row, which a reader who
# has only seen a plain likert item will meet here first.
set.seed(4103)
n <- 50
# Readable row labels, since these become the matrix rows a respondent sees
# and the expansion column names a reader meets. Spaces are handled, as the
# bundled input-types fixture already shows with "Staff helpfulness".
# The parts of a course, for the course-evaluation study
# page. The values are drawn by position, so only the names changed.
with_row_labels <- function(item, labels) {
  item$row_labels <- labels
  item
}
# The fourth row is keyed reading, so its column is session__reading, and
# row_labels shows it as Reading materials.
sessions <- c("Lectures", "Seminars", "Assessment", "reading")
matrix_likert <- sf_instrument(
  title = "Rate each part of the course", version = "1.0.0",
  description = "One matrix item, and the columns it expands into.",
  components = list(
    rate5(),
    with_row_labels(
      sf_item("session", "How would you rate each session?", type = "matrix",
              matrix_items = sessions, choice_set = "rate5"),
      list(reading = "Reading materials")),
    sf_item("attention", "To show you are reading each question, please choose Good.",
            type = "likert", choice_set = "rate5"),
    sframe_attention_check("read_check", "attention", type = "instructional",
                           pass_values = 3, fail_action = "flag",
                           label = "Instructed answer: Good"),
    sf_choices("fmt", c("in_person", "online"), c("In person", "Online")),
    sf_item("format", "How did you attend?", type = "single_choice",
            choice_set = "fmt")
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "How was each session rated?",
         family = "descriptive", method = "descriptives",
         roles = list(variables = paste0("session__", sessions))),
    list(id = "RQ2", research_question = "How were keynote ratings distributed?",
         family = "descriptive", method = "frequency",
         roles = list(variable = paste0("session__", sessions[1]))),
    list(id = "RQ3", research_question = "Did in-person and online attendees rate the keynote differently?",
         family = "categorical", method = "crosstab",
         roles = list(row = "format", column = paste0("session__", sessions[1]))),
    quality_rq("RQ4")
  )
)
ml <- frame_of(n, 3)
# Calibrated to bfi (2026-11-26). Each part of the course takes the 5-point
# shares of a bfi item whose mean is near the one the story needs: lectures
# rated highest (O1, mean 3.9), seminars (E3, 3.3), assessment lowest (E1 as
# answered, 2.6) and reading materials (C2, 3.6). The 4 ratings correlate at
# .40 with each other, the mean within-scale polychoric r of bfi
# (demo_calibration$bfi_mean_within_r), since a student who likes the course
# tends to rate all of its parts higher.
ml_items <- c("O1", "E3", "E1", "C2")
ml_R <- matrix(demo_calibration$bfi_mean_within_r, 4, 4); diag(ml_R) <- 1
dimnames(ml_R) <- list(ml_items, ml_items)
ml_x <- mvn_items(n, ml_R, demo_calibration$bfi_p5[ml_items])
for (j in seq_along(sessions)) ml[[paste0("session__", sessions[j])]] <- ml_x[, j]
ml$format <- sample(c("in_person", "online"), n, TRUE, c(0.65, 0.35))
ml$attention <- 3L
# About 4% of the grid's and the format question's answers left blank at
# random, 1 at most a person.
ml <- mcar_cells(ml, c(paste0("session__", sessions), "format"), 0.04, 6103)
# Planted problems after the 50 calibrated respondents: DEMO-051 sends
# DEMO-050's answers again 5 minutes later; DEMO-052 rushes at random and
# picks the wrong answer to the instructed question; DEMO-053 rates every
# part of the course Good, which the instructed question also asks for, so
# it passes that check and is caught by the grid's; DEMO-054 leaves 2 rows of
# the grid and the format question blank; DEMO-055 rushes.
gs <- function(v) stats::setNames(as.list(as.integer(v)), paste0("session__", sessions))
ml <- append_respondents(ml, list(
  c(answers_of(ml, n), list(minutes = 5)),
  c(gs(c(5, 1, 4, 2)), list(format = "online", attention = 5L, speed_share = 0.15)),
  c(gs(c(3, 3, 3, 3)), list(format = "in_person", attention = 3L)),
  c(gs(c(4, 3, NA, NA)), list(attention = 3L)),
  c(gs(c(4, 4, 2, 3)), list(format = "in_person", attention = 3L, speed_share = 0.2))),
  gap = 14 * 86400 / n)
write_demo("matrix_likert", matrix_likert, ml)

# --- 4. two_group ----------------------------------------------------------
# Seed 41041 rather than the plain 4104. The population effect is d = 0.8
# either way, and over 200 draws the delivered estimate averages 0.79, so the
# parameters are right. Seed 4104 happened to draw a low sample, delivering
# d = 0.56 at p = 0.036, and a teaching demo that returns a borderline result
# teaches the wrong lesson. 41041 delivers d = 0.87, which is what a typical
# draw from this population looks like. Choosing a representative sample is
# worth stating out loud, which is why this comment exists.
set.seed(41041)
n <- 60
two_group <- sf_instrument(
  title = "In person or online?", version = "1.0.0",
  description = "One numeric outcome and one 2-level group: the commonest comparison there is.",
  components = list(
    sf_choices("fmt", c("in_person", "online"), c("In person", "Online")),
    sf_item("format", "How did you attend?", type = "single_choice",
            choice_set = "fmt", required = TRUE),
    sf_item("sessions_attended", "How many sessions did you attend?",
            type = "numeric", slider_min = 0, slider_max = 20, required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Do in-person and online attendees reach a different number of sessions?",
         family = "group_comparison", method = "t_test_ind",
         roles = list(group = "format", outcome = "sessions_attended")),
    list(id = "RQ2", research_question = "Do in-person and online attendees reach different numbers of sessions according to a Mann-Whitney test?",
         family = "group_comparison", method = "mann_whitney",
         roles = list(group = "format", outcome = "sessions_attended"))
  )
)
tg <- frame_of(n, 4)
tg$format <- rep(c("in_person", "online"), each = n / 2)
# population d = 0.8, delivered d = 0.87 in this draw
tg$sessions_attended <- round(c(stats::rnorm(n / 2, 7.2, 2.0),
                                stats::rnorm(n / 2, 5.6, 2.0)))
tg$sessions_attended <- pmax(0, tg$sessions_attended)
write_demo("two_group", two_group, tg)

# --- 5. paired -------------------------------------------------------------
set.seed(4105)
n <- 50
paired <- sf_instrument(
  title = "Before and after the workshop", version = "1.0.0",
  description = "The same people measured twice, which is a different test from 2 groups.",
  components = list(
    sf_item("confidence_before", "Before today, how confident were you applying this? (0 to 100)",
            type = "slider", slider_min = 0, slider_max = 100, slider_step = 1),
    sf_item("confidence_after", "And now? (0 to 100)",
            type = "slider", slider_min = 0, slider_max = 100, slider_step = 1),
    sf_choices("yn", c("no", "yes"), c("No", "Yes")),
    sf_item("recommend_before", "Before today, would you have recommended this event?",
            type = "single_choice", choice_set = "yn"),
    sf_item("recommend_after", "Would you recommend it now?",
            type = "single_choice", choice_set = "yn")
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Did confidence change over the day?",
         family = "group_comparison", method = "t_test_pair",
         roles = list(before = "confidence_before", after = "confidence_after")),
    list(id = "RQ2", research_question = "Did confidence change over the day according to a Wilcoxon signed-rank test?",
         family = "group_comparison", method = "wilcoxon_pair",
         roles = list(before = "confidence_before", after = "confidence_after")),
    list(id = "RQ3", research_question = "Did willingness to recommend change?",
         family = "categorical", method = "mcnemar",
         roles = list(before = "recommend_before", after = "recommend_after"))
  )
)
pr <- frame_of(n, 5)
base <- slid(n, 55, 14, 0, 100)
pr$confidence_before <- base
# true shift +8 points, sd of the change about 12, so dz is about 0.67
pr$confidence_after <- pmin(100, pmax(0, base + round(stats::rnorm(n, 8, 12))))
pr$recommend_before <- ifelse(stats::runif(n) < 0.55, "yes", "no")
# discordant pairs favour "after"
flip <- stats::runif(n) < 0.30
pr$recommend_after <- ifelse(pr$recommend_before == "no" & flip, "yes",
                      ifelse(pr$recommend_before == "yes" & stats::runif(n) < 0.06,
                             "no", pr$recommend_before))
write_demo("paired", paired, pr)

# --- 6. multi_group --------------------------------------------------------
set.seed(4106)
n <- 75
multi_group <- sf_instrument(
  title = "Who attends the most?", version = "1.0.0",
  description = "Three groups, a second factor, and a covariate.",
  components = list(
    sf_choices("role", c("student", "practitioner", "academic"),
               c("Student", "Practitioner", "Academic")),
    sf_item("attendee_role", "Which best describes you?", type = "single_choice",
            choice_set = "role", required = TRUE),
    sf_choices("fmt", c("in_person", "online"), c("In person", "Online")),
    sf_item("format", "How did you attend?", type = "single_choice",
            choice_set = "fmt", required = TRUE),
    sf_item("age", "How old are you?", type = "numeric",
            slider_min = 18, slider_max = 99),
    sf_item("sessions_attended", "How many sessions did you attend?",
            type = "numeric", slider_min = 0, slider_max = 20, required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Do the 3 attendee roles differ in sessions attended?",
         family = "group_comparison", method = "anova_one",
         roles = list(group = "attendee_role", outcome = "sessions_attended")),
    list(id = "RQ2", research_question = "Do the 3 attendee roles differ in sessions attended according to a Kruskal-Wallis test?",
         family = "group_comparison", method = "kruskal_wallis",
         roles = list(group = "attendee_role", outcome = "sessions_attended")),
    list(id = "RQ3", research_question = "Do role and format both matter?",
         family = "group_comparison", method = "anova_two",
         roles = list(factor1 = "attendee_role", factor2 = "format",
                      outcome = "sessions_attended")),
    list(id = "RQ4", research_question = "Does the role difference survive adjusting for age?",
         family = "group_comparison", method = "ancova",
         roles = list(group = "attendee_role", covariates = "age",
                      outcome = "sessions_attended"))
  )
)
mg <- frame_of(n, 6)
mg$attendee_role <- rep(c("student", "practitioner", "academic"), length.out = n)
mg$format <- sample(c("in_person", "online"), n, TRUE, c(0.7, 0.3))
mg$age <- pmin(99, pmax(18, round(stats::rnorm(n, 40, 10))))
# practitioners highest, eta squared about 0.10, age correlates about 0.3
role_eff <- c(student = 0, practitioner = 1.9, academic = 0.8)[mg$attendee_role]
mg$sessions_attended <- pmax(0, round(5.5 + role_eff + 0.05 * (mg$age - 40) +
                                        stats::rnorm(n, 0, 1.9)))
write_demo("multi_group", multi_group, mg)

# --- 7. repeated -----------------------------------------------------------
set.seed(4107)
n <- 50
repeated <- sf_instrument(
  title = "Rating each day of a 3-day course", version = "1.0.0",
  description = "The same people rating 3 times, which needs a repeated-measures test.",
  components = list(
    sf_item("day1_rating", "How was day 1?", type = "rating", rating_max = 5),
    sf_item("day2_rating", "How was day 2?", type = "rating", rating_max = 5),
    sf_item("day3_rating", "How was day 3?", type = "rating", rating_max = 5)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Did ratings change across the 3 days?",
         family = "group_comparison", method = "repeated_anova",
         roles = list(measures = c("day1_rating", "day2_rating", "day3_rating"))),
    list(id = "RQ2", research_question = "Did ratings change across the 3 days according to a Friedman test?",
         family = "group_comparison", method = "friedman",
         roles = list(measures = c("day1_rating", "day2_rating", "day3_rating")))
  )
)
rp <- frame_of(n, 7)
person <- stats::rnorm(n, 0, 0.7)
# a rising trend of about 0.4 of a point per day
for (k in 1:3) {
  rp[[paste0("day", k, "_rating")]] <-
    pmin(5L, pmax(1L, as.integer(round(3.0 + 0.4 * (k - 1) + person +
                                         stats::rnorm(n, 0, 0.55)))))
}
write_demo("repeated", repeated, rp)

# --- 8. categorical --------------------------------------------------------
set.seed(4108)
n <- 60
categorical <- sf_instrument(
  title = "What do attendees prefer?", version = "1.0.0",
  description = "Two categorical items, a crosstab, and 2 tests of association.",
  components = list(
    sf_choices("fmt", c("in_person", "online"), c("In person", "Online")),
    sf_item("format", "How did you attend?", type = "single_choice",
            choice_set = "fmt", required = TRUE),
    sf_choices("pref", c("workshop", "keynote", "panel"),
               c("Workshops", "Keynotes", "Panel discussions")),
    sf_item("preferred_session_type", "Which session type do you value most?",
            type = "single_choice", choice_set = "pref", required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "How do format and preference cross-tabulate?",
         family = "categorical", method = "crosstab",
         roles = list(row = "format", column = "preferred_session_type")),
    list(id = "RQ2", research_question = "Are format and preference associated?",
         family = "categorical", method = "chi_square",
         roles = list(row = "format", column = "preferred_session_type")),
    list(id = "RQ3", research_question = "Are format and preference associated, on an exact test for the small cell?",
         family = "categorical", method = "fisher_exact",
         roles = list(row = "format", column = "preferred_session_type"))
  )
)
cg <- frame_of(n, 8)
cg$format <- rep(c("in_person", "online"), each = n / 2)
# Cramer's V about 0.53 delivered, with a cell of 4 so fisher_exact is the
# better choice. The first parameters gave V = 0.32 at p = 0.044, which is
# significant and too close to the line for a demo somebody learns from.
p_in  <- c(workshop = 0.70, keynote = 0.22, panel = 0.08)
p_on  <- c(workshop = 0.15, keynote = 0.70, panel = 0.15)
cg$preferred_session_type <- c(
  sample(names(p_in), n / 2, TRUE, p_in),
  sample(names(p_on), n / 2, TRUE, p_on))
write_demo("categorical", categorical, cg)

# --- 9. correlation_regression ---------------------------------------------
set.seed(4109)
n <- 60
correlation_regression <- sf_instrument(
  title = "What goes with getting value from the service?", version = "1.0.0",
  description = "Correlation, a partial correlation, and a regression on the same data.",
  components = list(
    sf_item("sessions_attended", "How many sessions did you attend?",
            type = "numeric", slider_min = 0, slider_max = 52, required = TRUE),
    sf_item("networking_minutes", "Roughly how many minutes did you spend networking?",
            type = "slider", slider_min = 0, slider_max = 240, slider_step = 5),
    sf_item("overall_value", "Overall, how much value did you get? (0 to 100)",
            type = "slider", slider_min = 0, slider_max = 100, slider_step = 1),
    sf_item("age", "How old are you?", type = "numeric",
            slider_min = 18, slider_max = 99)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Do sessions attended and perceived value go together?",
         family = "correlation", method = "correlation_pearson",
         roles = list(x = "sessions_attended", y = "overall_value")),
    list(id = "RQ2", research_question = "Do sessions attended and perceived value go together on ranks?",
         family = "correlation", method = "correlation_spearman",
         roles = list(x = "sessions_attended", y = "overall_value")),
    list(id = "RQ3", research_question = "Do sessions attended and perceived value go together, by Kendall's tau?",
         family = "correlation", method = "correlation_kendall",
         roles = list(x = "sessions_attended", y = "overall_value")),
    list(id = "RQ4", research_question = "Does the relationship hold once age is held constant?",
         family = "correlation", method = "partial_correlation",
         roles = list(x = "sessions_attended", y = "overall_value", controls = "age")),
    list(id = "RQ5", research_question = "How much value do sessions and networking together explain?",
         family = "regression", method = "regression_linear",
         roles = list(predictors = c("sessions_attended", "networking_minutes"),
                      dependent = "overall_value"))
  )
)
cr <- frame_of(n, 9)
cr$age <- pmin(99, pmax(18, round(stats::rnorm(n, 40, 10))))
cr$sessions_attended <- pmax(0, round(stats::rnorm(n, 6, 2.2)))
cr$networking_minutes <- slid(n, 75, 40, 0, 240)
# sessions to value about 0.45, networking to value about 0.50
cr$overall_value <- pmin(100, pmax(0, round(
  40 + 3.2 * (cr$sessions_attended - 6) + 0.16 * (cr$networking_minutes - 75) +
    stats::rnorm(n, 0, 11))))
write_demo("correlation_regression", correlation_regression, cr)

# --- 10. logistic ----------------------------------------------------------
# The same predictor against 3 outcome shapes, so a reader sees which model
# the outcome chooses.
set.seed(4110)
n <- 80
logistic <- sf_instrument(
  title = "Will they come back?", version = "1.0.0",
  description = "Binary, ordinal and 3-category outcomes from one predictor.",
  components = list(
    sf_item("sessions_attended", "How many sessions did you attend?",
            type = "numeric", slider_min = 0, slider_max = 52, required = TRUE),
    sf_choices("yn", c("no", "yes"), c("No", "Yes")),
    sf_item("will_return", "Will you attend next year?", type = "single_choice",
            choice_set = "yn", required = TRUE),
    agree5(),
    sf_item("satisfaction", "I was satisfied with the event.", type = "likert",
            choice_set = "agree5", required = TRUE),
    sf_choices("pref", c("workshop", "keynote", "panel"),
               c("Workshops", "Keynotes", "Panel discussions")),
    sf_item("preferred_session_type", "Which session type do you value most?",
            type = "single_choice", choice_set = "pref", required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Does attending more sessions predict returning?",
         family = "regression", method = "regression_logistic_binary",
         roles = list(predictors = "sessions_attended", dependent = "will_return")),
    list(id = "RQ2", research_question = "Does attending more sessions predict a higher satisfaction rating?",
         family = "regression", method = "regression_logistic_ordinal",
         roles = list(predictors = "sessions_attended", dependent = "satisfaction")),
    list(id = "RQ3", research_question = "Does attending more sessions predict which session type an attendee prefers?",
         family = "regression", method = "regression_logistic_multinomial",
         roles = list(predictors = "sessions_attended",
                      dependent = "preferred_session_type"))
  )
)
lg <- frame_of(n, 10)
lg$sessions_attended <- pmax(0, round(stats::rnorm(n, 6, 2.2)))
z <- scale(lg$sessions_attended)[, 1]
# odds ratio about 2.4 per standard deviation of sessions
lg$will_return <- ifelse(stats::runif(n) < stats::plogis(0.2 + 0.88 * z), "yes", "no")
lg$satisfaction <- lik(0.7 * z + sqrt(1 - 0.49) * stats::rnorm(n))
lg$preferred_session_type <- ifelse(
  z > 0.5, sample(c("workshop", "keynote"), n, TRUE, c(0.7, 0.3)),
  sample(c("keynote", "panel"), n, TRUE, c(0.6, 0.4)))
write_demo("logistic", logistic, lg)

# --- 11. factor_structure --------------------------------------------------
# 8 items over 2 scales. n is larger because parallel analysis needs it to
# settle on the right number of factors.
set.seed(4111)
n <- 120
# An employee engagement study. The item wording, study
# and title come from data-raw/demo_stories.R, which this matches.
org_items <- c("My work is planned well in advance.", "I know where to find what I need to do my job.",
               "My manager helps when I have a question.", "My workplace suits the work I do.")
con_items <- c("My work is relevant to my goals.",
               "My work challenges me enough.", "The people I work with know their subject.",
               "The tools I am given are useful.")
comp <- list(agree5())
for (k in 1:4) comp <- c(comp, list(sf_item(sprintf("org_%d", k), org_items[k],
  type = "likert", choice_set = "agree5", scale_id = "organisation")))
for (k in 1:4) comp <- c(comp, list(sf_item(sprintf("con_%d", k), con_items[k],
  type = "likert", choice_set = "agree5", scale_id = "content")))
comp <- c(comp, list(
  sf_scale("organisation", "How my work is organised", items = paste0("org_", 1:4)),
  sf_scale("content", "The content of my work", items = paste0("con_", 1:4))))
factor_structure <- sf_instrument(
  title = "Employee engagement at work", version = "1.0.0",
  description = "Eight items, 2 factors, and whether the data supports that.",
  components = comp,
  analysis_plan = list(
    list(id = "RQ1", research_question = "Is this data suitable for factor analysis?",
         family = "measurement", method = "efa_readiness",
         roles = list(items = c(paste0("org_", 1:4), paste0("con_", 1:4)))),
    list(id = "RQ2", research_question = "What factor structure do the items form?",
         family = "measurement", method = "efa_solution",
         roles = list(items = c(paste0("org_", 1:4), paste0("con_", 1:4)))),
    list(id = "RQ3", research_question = "How many components summarise the items?",
         family = "measurement", method = "pca",
         roles = list(items = c(paste0("org_", 1:4), paste0("con_", 1:4)))),
    list(id = "RQ4", research_question = "Do the items load on 2 factors as the declared checks require?",
         family = "measurement", method = "efa",
         roles = list(items = c(paste0("org_", 1:4), paste0("con_", 1:4))))
  )
)
# Calibrated to bfi (2026-11-26): organisation takes Conscientiousness C1,
# C2, C3 and C4, content takes Extraversion E3, E4, E5 and E2, with C4 and E2
# turned to their keyed direction since every item here is positively
# worded. All 8 are drawn at bfi's polychoric correlations, so the true
# structure is 2 factors whose scale scores correlate about .26 in bfi
# (demo_calibration$bfi_scale_r), with the uneven loadings and small
# cross-loadings of real items.
fb <- bfi_block(c("C1", "C2", "C3", "C4", "E3", "E4", "E5", "E2"),
                flip = c("C4", "E2"))
fx <- mvn_items(n, fb$R, fb$shares)
fsx <- frame_of(n, 11)
o <- fx[, 1:4]; c2 <- fx[, 5:8]
for (k in 1:4) fsx[[paste0("org_", k)]] <- o[, k]
for (k in 1:4) fsx[[paste0("con_", k)]] <- c2[, k]
write_demo("factor_structure", factor_structure, fsx)

# --- 12. sem_pls -----------------------------------------------------------
set.seed(4112)
n <- 150
mk <- function(prefix, labels, scale_id) {
  lapply(seq_along(labels), function(k)
    sf_item(sprintf("%s_%d", prefix, k), labels[k], type = "likert",
            choice_set = "agree5", scale_id = scale_id))
}
sem_comp <- c(
  list(agree5()),
  mk("cq", c("The sessions were relevant.", "The material went deep enough.",
             "The speakers knew their subject."), "content_quality"),
  mk("sa", c("I was satisfied with the event.", "The event met my expectations.",
             "It was a good use of my time."), "satisfaction"),
  mk("it", c("I will attend next year.", "I would recommend it to a colleague.",
             "I would pay to attend again."), "intention"),
  list(sf_choices("attendance", c("first_time", "returning"), c("This was my first time", "I had attended before")),
       sf_item("attendance", "Had you attended this programme before?", type = "single_choice",
               choice_set = "attendance")),
  list(sf_scale("content_quality", "Content quality", items = paste0("cq_", 1:3)),
       sf_scale("satisfaction", "Satisfaction", items = paste0("sa_", 1:3)),
       sf_scale("intention", "Intention to return", items = paste0("it_", 1:3)))
)
sem_model <- sf_model(
  id = "m1", label = "Content quality to intention", type = "cb_sem",
  engine = "lavaan",
  constructs = list(
    sf_construct("content_quality", items = paste0("cq_", 1:3)),
    sf_construct("satisfaction", items = paste0("sa_", 1:3)),
    sf_construct("intention", items = paste0("it_", 1:3))),
  paths = list(sf_path("content_quality", "satisfaction"),
               sf_path("satisfaction", "intention"),
               sf_path("content_quality", "intention")),
  indirect = list(sf_indirect("content_quality", "satisfaction", "intention"))
)
# Two models on purpose, and the reason is worth teaching. seminr_syntax()
# refuses a cb_sem model, because generating PLS syntax from a covariance-based
# declaration would estimate a different model from the one declared. So the
# same 3 constructs are declared twice, once for each engine, and a reader
# sees that the model type decides the syntax.
pls_model <- sf_model(
  id = "m2", label = "The same paths, as PLS-SEM syntax", type = "pls_sem",
  engine = "seminr",
  constructs = list(
    sf_construct("content_quality", items = paste0("cq_", 1:3), mode = "composite"),
    sf_construct("satisfaction", items = paste0("sa_", 1:3), mode = "composite"),
    sf_construct("intention", items = paste0("it_", 1:3), mode = "composite")),
  paths = list(sf_path("content_quality", "satisfaction"),
               sf_path("satisfaction", "intention"),
               sf_path("content_quality", "intention"))
)
# A measurement model on its own, so cfa_lavaan_syntax() has something to
# generate from. The same 3 constructs with no structural paths declared.
cfa_model <- sf_model(
  id = "m3", label = "Measurement model only", type = "cfa", engine = "lavaan",
  constructs = list(
    sf_construct("content_quality", items = paste0("cq_", 1:3)),
    sf_construct("satisfaction", items = paste0("sa_", 1:3)),
    sf_construct("intention", items = paste0("it_", 1:3)))
)
sem_pls <- sf_instrument(
  title = "Does content quality bring people back?", version = "1.0.0",
  description = "Three constructs, a declared path model, and the lavaan and seminr syntax it generates, to fit in those packages.",
  components = sem_comp, models = list(sem_model, pls_model, cfa_model),
  analysis_plan = list(
    list(id = "RQ1", research_question = "What lavaan syntax does this model generate?",
         family = "measurement", method = "sem_lavaan_syntax",
         roles = list(model = "m1")),
    list(id = "RQ2", research_question = "What seminr syntax would estimate the model by PLS?",
         family = "measurement", method = "seminr_syntax",
         roles = list(model = "m2")),
    list(id = "RQ3", research_question = "Does satisfaction carry content quality through to intention?",
         family = "regression", method = "mediation",
         roles = list(predictor = "content_quality", mediator = "satisfaction",
                      outcome = "intention")),
    list(id = "RQ4", research_question = "What CFA syntax does the measurement model generate?",
         family = "measurement", method = "cfa_lavaan_syntax",
         roles = list(model = "m3")),
    list(id = "RQ5", research_question = "Does content quality matter more to some attendees than others?",
         family = "regression", method = "moderation",
         roles = list(predictor = "content_quality", moderator = "satisfaction",
                      outcome = "intention")),
    # The fitted models. 1,000 bootstrap draws keep the demo quick to run.
    # A study keeps the default of 5,000.
    list(id = "RQ6", research_question = "Does the measurement model meet its declared thresholds?",
         family = "model", method = "cfa_fit",
         roles = list(model = "m3")),
    list(id = "RQ7", research_question = "Does content quality reach intention through satisfaction?",
         family = "model", method = "sem_fit",
         roles = list(model = "m1"), options = list(bootstrap = 1000)),
    list(id = "RQ8", research_question = "What do the same paths give when estimated by PLS?",
         family = "model", method = "pls_sem_fit",
         roles = list(model = "m2"), options = list(bootstrap = 1000)),
    list(id = "RQ9", research_question = "Could a common method explain the correlations?",
         family = "model", method = "cmv",
         roles = list(model = "m1")),
    list(id = "RQ10", research_question = "Do first-time and returning attendees read the items alike?",
         family = "model", method = "invariance",
         roles = list(model = "m3", group = "attendance"))
  )
)
# Calibrated to seminr::mobi (2026-11-26). Content quality takes the 3
# perceived-quality items that load highest (PERQ1, PERQ3, PERQ7),
# satisfaction CUSA1 to CUSA3, and intention CUSL1, CUSL3 and CUSL2, in that
# order. The 9 items are drawn at the correlations mobi's PLS estimate
# implies: each item's outer loading (demo_calibration$mobi_loadings) times
# the correlation of the constructs, which follows from the paths quality to
# satisfaction .80, satisfaction to loyalty .59 and quality to loyalty .08
# (demo_calibration$mobi_paths). Each is cut at mobi's 10-point shares
# merged into 5, so they lean towards agreement as satisfaction data does.
# mobi's raw item correlations were tried first and rejected: perceived
# quality and satisfaction items correlate as strongly across constructs as
# within them there, so HTMT came out above 1, which no teaching demo of a
# 3-construct model should open with. CUSL2 asks whether a customer would
# switch for a lower price and loads about .20 in mobi; it stays as it_3,
# "I would pay to attend again", the weak item a PLS or CFA should flag.
# Satisfaction carries nearly all of the effect, which RQ3's mediation shows.
sp <- frame_of(n, 12)
sp_items <- c("PERQ1", "PERQ3", "PERQ7", "CUSA1", "CUSA2", "CUSA3",
              "CUSL1", "CUSL3", "CUSL2")   # CUSL2 last, as it_3
pa <- demo_calibration$mobi_paths
phi_qs <- pa[["quality_satisfaction"]]
phi_ql <- pa[["quality_loyalty"]] + pa[["satisfaction_loyalty"]] * phi_qs
phi_sl <- pa[["satisfaction_loyalty"]] + pa[["quality_loyalty"]] * phi_qs
phi <- matrix(c(1, phi_qs, phi_ql, phi_qs, 1, phi_sl, phi_ql, phi_sl, 1), 3)
lam <- demo_calibration$mobi_loadings[sp_items]
con <- rep(1:3, each = 3)
sp_R <- outer(lam, lam) * phi[con, con]
diag(sp_R) <- 1
dimnames(sp_R) <- list(sp_items, sp_items)
spx <- mvn_items(n, sp_R, demo_calibration$mobi_p5[sp_items])
for (k in 1:3) sp[[paste0("cq_", k)]] <- spx[, k]
for (k in 1:3) sp[[paste0("sa_", k)]] <- spx[, 3 + k]
for (k in 1:3) sp[[paste0("it_", k)]] <- spx[, 6 + k]
# Drawn on a stream of its own after the calibrated answers, so they stay as
# they were. About 2 in 5 attendees had attended before.
sp$attendance <- with_own_seed(4212, sample(c("first_time", "returning"), n, TRUE, c(0.6, 0.4)))
write_demo("sem_pls", sem_pls, sp)

# --- 13. branching ---------------------------------------------------------
# A multi-value %in% rule, which was dead in every exported survey from 0.3.0
# to 0.4.0 and is the reason this demo exists.
set.seed(4113)
n <- 50
branching <- sf_instrument(
  title = "Questions that depend on who you are", version = "1.0.0",
  description = "Skip logic, and why a skipped question differs from a missing answer.",
  components = list(
    sf_choices("who", c("delegate", "speaker", "exhibitor", "visitor"),
               c("Delegate", "Speaker", "Exhibitor", "Day visitor")),
    sf_item("attendee_type", "In what role did you attend?", type = "single_choice",
            choice_set = "who", required = TRUE),
    sf_item("sessions_attended", "How many sessions did you attend?",
            type = "numeric", slider_min = 0, slider_max = 20),
    sf_item("comment", "Anything you would change about the programme?",
            type = "text"),
    sf_branch(item_id = "sessions_attended", depends_on = "attendee_type",
              operator = "%in%", value = c("delegate", "speaker"),
              action = "show"),
    sf_branch(item_id = "comment", depends_on = "attendee_type",
              operator = "%in%", value = c("delegate", "speaker"),
              action = "show")
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "What share of attendees came in each role?",
         family = "descriptive", method = "frequency",
         roles = list(variable = "attendee_type")),
    list(id = "RQ2", research_question = "Among those asked, how many sessions did they attend?",
         family = "descriptive", method = "descriptives",
         roles = list(variables = "sessions_attended")),
    list(id = "RQ3", research_question = "How many of those asked left a question unanswered?",
         family = "data_quality", method = "missing_data",
         roles = list(variables = c("sessions_attended", "comment")))
  )
)
br <- frame_of(n, 13)
br$attendee_type <- sample(c("delegate", "speaker", "exhibitor", "visitor"),
                           n, TRUE, c(0.55, 0.15, 0.15, 0.15))
asked <- br$attendee_type %in% c("delegate", "speaker")
br$sessions_attended <- ifelse(asked, pmax(0, round(stats::rnorm(n, 6, 2.1))), NA)
br$comment <- ifelse(asked, sample(c("More breaks", "Longer sessions",
                                     "Better catering", ""), n, TRUE), NA)
write_demo("branching", branching, br)

# --- 14. open_text ---------------------------------------------------------
# A small controlled vocabulary, so term frequency, n-grams and topics return
# something stable and readable.
set.seed(4114)
n <- 60
open_text <- sf_instrument(
  title = "What worked, and what to change", version = "1.0.0",
  description = "Two open questions, and the 9 things surveyframe can do with them.",
  components = list(
    sf_choices("fmt", c("in_person", "online"), c("In person", "Online")),
    sf_item("format", "How did you attend?", type = "single_choice",
            choice_set = "fmt", required = TRUE),
    sf_item("what_worked", "What worked well?", type = "textarea"),
    sf_item("what_to_improve", "What should we change?", type = "textarea")
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Which words come up most often?",
         family = "text", method = "term_freq",
         roles = list(item = "what_worked")),
    list(id = "RQ2", research_question = "Which pairs of words appear most often?",
         family = "text", method = "ngram_freq",
         roles = list(item = "what_worked")),
    list(id = "RQ3", research_question = "How is a key word actually used?",
         family = "text", method = "term_context",
         roles = list(item = "what_worked"), options = list(term = "sessions")),
    list(id = "RQ4", research_question = "Which words appear together?",
         family = "text", method = "co_occurrence",
         roles = list(item = "what_worked")),
    list(id = "RQ5", research_question = "Do in-person and online attendees say different things?",
         family = "text", method = "term_freq",
         roles = list(item = "what_to_improve", group = "format")),
    list(id = "RQ6", research_question = "Which words cluster together?",
         family = "text", method = "co_occurrence_network",
         roles = list(item = "what_worked")),
    list(id = "RQ7", research_question = "Is the tone positive or negative?",
         family = "text", method = "tidy_sentiment",
         roles = list(item = "what_to_improve")),
    list(id = "RQ8", research_question = "What does a document-feature matrix show?",
         family = "text", method = "quanteda_dfm",
         roles = list(item = "what_worked")),
    list(id = "RQ9", research_question = "What topics are people writing about?",
         family = "text", method = "topic_model_lda",
         roles = list(item = "what_to_improve"), options = list(k = 2L)),
    list(id = "RQ10", research_question = "What topics appear according to a structural topic model?",
         family = "text", method = "stm_topics",
         roles = list(item = "what_to_improve"), options = list(k = 2L))
  )
)
good_in <- c("the sessions were excellent and well organised",
             "excellent speakers and useful practical sessions",
             "networking was valuable and the venue was good",
             "well organised sessions with useful handouts")
good_on <- c("the online platform worked well and was easy",
             "useful sessions and the recordings were excellent",
             "easy to join and the speakers were clear",
             "good content and easy access from home")
bad_in  <- c("the breaks were too short and rooms were crowded",
             "more practical sessions and longer breaks please",
             "catering was poor and signage was confusing",
             "too crowded and the rooms were hard to find")
bad_on  <- c("the platform was slow and hard to navigate",
             "more interaction please and better audio quality",
             "audio was poor and it was hard to ask questions",
             "slow platform and little chance to interact")
ot <- frame_of(n, 14)
ot$format <- sample(c("in_person", "online"), n, TRUE, c(0.55, 0.45))
ot$what_worked <- ifelse(ot$format == "in_person",
                         sample(good_in, n, TRUE), sample(good_on, n, TRUE))
ot$what_to_improve <- ifelse(ot$format == "in_person",
                             sample(bad_in, n, TRUE), sample(bad_on, n, TRUE))
write_demo("open_text", open_text, ot)

# --- 17. multi_response ----------------------------------------------------
# multiple_choice and ranking both expand into 1 column per option, which a
# reader who has seen only likert meets here first. read_responses() accepts
# the expanded form as well as the separated one, and cochran_q needs it.
set.seed(4117)
n <- 60
sess <- c("keynote", "workshop", "panel", "poster", "social")
reasons <- c("content", "networking", "location")
multi_response <- sf_instrument(
  title = "Which sessions, and why come at all?", version = "1.0.0",
  description = "Two items that expand into one column per option.",
  components = list(
    sf_choices("sessions", sess,
               c("Opening keynote", "Workshops", "Panel discussion",
                 "Poster session", "Social evening")),
    sf_item("sessions_chosen", "Which did you attend? Choose any.",
            type = "multiple_choice", choice_set = "sessions", required = TRUE),
    sf_choices("reasons", reasons,
               c("The content", "The networking", "The location")),
    sf_item("rank_priorities", "Rank your reasons for attending.",
            type = "ranking", choice_set = "reasons", required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Which sessions were best attended?",
         family = "descriptive", method = "descriptives",
         roles = list(variables = paste0("sessions_chosen__", sess))),
    list(id = "RQ2", research_question = "Do the sessions differ in how often they were chosen?",
         family = "categorical", method = "cochran_q",
         roles = list(measures = paste0("sessions_chosen__", sess))),
    list(id = "RQ3", research_question = "What did attendees come for?",
         family = "descriptive", method = "descriptives",
         roles = list(variables = paste0("rank_priorities__", reasons)))
  )
)
mr <- frame_of(n, 17)
# keynote about 70 percent, poster about 25, so cochran_q has something to find
probs <- c(keynote = 0.72, workshop = 0.58, panel = 0.40, poster = 0.25,
           social = 0.45)
for (sname in sess) {
  mr[[paste0("sessions_chosen__", sname)]] <-
    as.integer(stats::runif(n) < probs[[sname]])
}
# a consensus order with content first, and some disagreement
for (r in seq_len(n)) {
  ord <- if (stats::runif(1) < 0.65) c("content", "networking", "location") else
    sample(reasons)
  for (k in seq_along(reasons)) {
    mr[r, paste0("rank_priorities__", reasons[k])] <- which(ord == reasons[k])
  }
}
write_demo("multi_response", multi_response, mr)

# --- 15. mcdm_choice -------------------------------------------------------
# Choosing the venue for next year, which is what an event organiser decides.
# Reframed from the bundled hotel-supplier fixture, whose data this leaves
# untouched, and extended so all 10 MCDA methods appear.
set.seed(4115)
n <- 12
crit <- c("cost", "capacity", "transport", "catering")
venues <- c("Riverside", "Old Mill", "Civic Hall", "Parkview", "Harbour Suite")

mcdm_components <- list(
  sf_item("crit_pairs", "Compare the importance of each pair of criteria",
          type = "pairwise_comparison", comparison_items = crit,
          comparison_scale = "saaty", required = TRUE),
  sf_item("crit_points", "Divide 100 points across the criteria",
          type = "criteria_weight", comparison_items = crit, required = TRUE),
  sf_item("crit_influence", "How strongly does each criterion influence the others?",
          type = "pairwise_comparison", comparison_items = crit,
          comparison_scale = "influence", required = TRUE)
)

# The audited figures every matrix method scores. Cost and transport time are
# cost criteria, where lower is better.
perf <- list(c(4.1, 3.0, 210, 36), c(3.6, 4.5, 180, 48), c(4.8, 2.5, 260, 24),
             c(3.9, 4.0, 150, 72), c(4.4, 3.8, 230, 30))
# SMART takes its weights from the direct 100-point allocation, which is how
# the method is defined; the other methods take the pairwise judgements.
matrix_block <- function(id, question, method) {
  weights_item <- if (identical(method, "smart")) "crit_points" else "crit_pairs"
  list(id = id, research_question = question, family = "decision",
       method = method, roles = list(weights_item = weights_item),
       options = list(matrix = perf, alternatives = venues, criteria = crit,
                      criteria_types = c("benefit", "benefit", "cost", "cost")))
}
mcdm_choice <- sf_instrument(
  title = "Choosing next year's venue", version = "1.0.0",
  description = "One decision, 10 methods, and whether they agree.",
  components = mcdm_components,
  analysis_plan = c(
    list(
      list(id = "RQ1", research_question = "What weight does each criterion carry?",
           family = "decision", method = "ahp",
           roles = list(pairwise = "crit_pairs"), options = list(cr_filter = FALSE)),
      list(id = "RQ2", research_question = "What weight does each criterion carry when network dependence is allowed?",
           family = "decision", method = "anp",
           roles = list(pairwise = "crit_pairs"), options = list(cr_filter = FALSE)),
      list(id = "RQ3", research_question = "Which criteria drive the others?",
           family = "decision", method = "dematel",
           roles = list(pairwise = "crit_influence"))),
    Map(matrix_block,
        sprintf("RQ%d", 4:10),
        c("Which venue ranks best overall?",
          "Which venue ranks highest by compromise ranking?",
          "Which venue ranks highest by ratio analysis?",
          "Which venue ranks highest by simple multi-attribute rating?",
          "Which venue ranks highest by weighted aggregated sum product?",
          "Which venue ranks highest by outranking flows?",
          "Which venue ranks highest by outranking with thresholds?"),
        c("topsis", "vikor", "moora", "smart", "waspas", "promethee", "electre"))
  )
)

true_w <- c(cost = 0.40, capacity = 0.25, transport = 0.20, catering = 0.15)
saaty_signed <- function(ratio) {
  if (ratio >= 1) max(1, min(9, round(ratio))) else -max(2, min(9, round(1 / ratio)))
}
md <- frame_of(n, 15)
pair_cols <- sframe_comparison_columns(
  Filter(function(i) identical(i$id, "crit_pairs"), mcdm_choice$items)[[1]])
pairs <- sframe_comparison_pairs(crit, "saaty")
for (k in seq_len(nrow(pairs))) {
  r <- true_w[[pairs$a[k]]] / true_w[[pairs$b[k]]]
  # sd 0.18 keeps the consistency ratio under 0.1, so the judgements hold
  md[[pair_cols[k]]] <- vapply(seq_len(n), function(i)
    saaty_signed(r * exp(stats::rnorm(1, 0, 0.18))), numeric(1))
}
cw_cols <- paste0("crit_points__", crit)
for (i in seq_len(n)) {
  raw <- pmax(5, round(true_w * 100 + stats::rnorm(4, 0, 6)))
  raw <- round(raw / sum(raw) * 100); raw[4] <- 100 - sum(raw[1:3])
  for (j in seq_along(crit)) md[i, cw_cols[j]] <- raw[j]
}
infl_cols <- sframe_comparison_columns(
  Filter(function(i) identical(i$id, "crit_influence"), mcdm_choice$items)[[1]])
infl_pairs <- sframe_comparison_pairs(crit, "influence")
true_infl <- matrix(c(0, 2, 3, 3,  1, 0, 1, 2,  1, 1, 0, 1,  2, 1, 1, 0),
                    nrow = 4, byrow = TRUE, dimnames = list(crit, crit))
for (k in seq_len(nrow(infl_pairs))) {
  base <- true_infl[infl_pairs$a[k], infl_pairs$b[k]]
  md[[infl_cols[k]]] <- pmax(0, pmin(4, round(
    base + stats::rnorm(n, 0, 0.5))))
}
write_demo("mcdm_choice", mcdm_choice, md)

# --- 16. small_sample ------------------------------------------------------
set.seed(4116)
n <- 18
small_sample <- sf_instrument(
  title = "A pilot with 18 attendees", version = "1.0.0",
  description = "What a defensible answer looks like when n is below 30.",
  components = list(
    sf_choices("fmt", c("in_person", "online"), c("In person", "Online")),
    sf_item("format", "How did you attend?", type = "single_choice",
            choice_set = "fmt", required = TRUE),
    sf_item("sessions_attended", "How many sessions did you attend?",
            type = "numeric", slider_min = 0, slider_max = 20, required = TRUE),
    sf_choices("yn", c("no", "yes"), c("No", "Yes")),
    sf_item("will_return", "Will you attend next year?", type = "single_choice",
            choice_set = "yn", required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Do the 2 formats differ, without assuming normality?",
         family = "group_comparison", method = "mann_whitney",
         roles = list(group = "format", outcome = "sessions_attended")),
    list(id = "RQ2", research_question = "Is format associated with returning, on an exact test?",
         family = "categorical", method = "fisher_exact",
         roles = list(row = "format", column = "will_return")),
    list(id = "RQ3", research_question = "Does attending more sessions predict returning, with a small-sample correction?",
         family = "regression", method = "firth_logistic",
         roles = list(predictors = "sessions_attended", dependent = "will_return"))
  )
)
ss <- frame_of(n, 16)
ss$format <- rep(c("in_person", "online"), each = n / 2)
# d = 1.0, large on purpose: below 30 there is no power for anything subtle
ss$sessions_attended <- pmax(0, round(c(stats::rnorm(n / 2, 7.4, 1.8),
                                        stats::rnorm(n / 2, 5.6, 1.8))))
ss$will_return <- ifelse(
  stats::runif(n) < stats::plogis(-1.6 + 0.42 * ss$sessions_attended), "yes", "no")
write_demo("small_sample", small_sample, ss)

# --- 18 to 20. presentation ------------------------------------------------
# The same 4 questions as first_survey. What differs is the render block, so a
# reader comparing a plain survey with a branded one is looking at that and
# nothing else.
presentation_of <- function(title, description, render_block, extra = list()) {
  sf_instrument(
    title = title, version = "1.0.0", description = description,
    components = c(first_survey$items, first_survey$choices, first_survey$checks, extra),
    render = render_block,
    analysis_plan = list(
      list(id = "RQ1", research_question = "What share of attendees came for the first time?",
           family = "descriptive", method = "frequency",
           roles = list(variable = "attendee_type")),
      quality_rq("RQ2", straightline = FALSE))
  )
}
write_demo("branded_survey",
  presentation_of("Event feedback, branded",
    "The same 4 questions with a welcome page, a logo, a colour and a thank you page.",
    sframe_demo_branding_block("standard")),
  fs, reuse_responses = "first_survey")

write_demo("conversational_survey",
  presentation_of("Event feedback, 1 question at a time",
    "The same instrument in conversational mode, for comparison with 18.",
    sframe_demo_branding_block("conversational")),
  fs, reuse_responses = "first_survey")

# 20 combines conversational mode with a skip rule. One question at a time
# advances past hidden questions, so the 2 features interact directly, and
# that interaction has no other coverage.
conversational_branching <- sf_instrument(
  title = "1 question at a time, with skip logic", version = "1.0.0",
  description = "Conversational mode and a multi-value skip rule together.",
  components = c(branching$items, branching$choices, branching$branching),
  render = sframe_demo_branding_block("conversational"),
  analysis_plan = list(
    list(id = "RQ1", research_question = "What share of attendees came in each role?",
         family = "descriptive", method = "frequency",
         roles = list(variable = "attendee_type")))
)
write_demo("conversational_branching", conversational_branching, br,
           reuse_responses = "branching")

# --- 23. weighted_survey ---------------------------------------------------
# A sample that over-represents 1 region, and the design weight that brings
# it back to the population's shares. The weight is not a
# question, so it travels as a metadata column, survey_weight, which
# sframe_demo() reads for this demo.
set.seed(4123)
n <- 120
weighted_survey <- sf_instrument(
  title = "Satisfaction across regions", version = "1.0.0",
  description = "Weights.",
  components = list(
    agree5(),
    sf_choices("region", c("north", "south", "east"), c("North", "South", "East")),
    sf_choices("yn", c("no", "yes"), c("No", "Yes")),
    sf_item("region", "Which region do you live in?", type = "single_choice",
            choice_set = "region", required = TRUE),
    sf_item("satisfied", "I am satisfied with the service in my area.", type = "likert",
            choice_set = "agree5", required = TRUE),
    sf_item("recommend", "Would you recommend the service to a neighbour?",
            type = "single_choice", choice_set = "yn", required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "How is the sample spread across regions, before weighting?",
         family = "descriptive", method = "frequency", roles = list(variable = "region")),
    list(id = "RQ2", research_question = "How is the population spread across regions, after weighting?",
         family = "descriptive", method = "frequency",
         roles = list(variable = "region", weights = "survey_weight")),
    list(id = "RQ3", research_question = "How satisfied are residents, weighted to the population?",
         family = "descriptive", method = "descriptives",
         roles = list(variables = "satisfied", weights = "survey_weight")),
    list(id = "RQ4", research_question = "Is region associated with recommending the service, weighted?",
         family = "categorical", method = "chi_square",
         roles = list(row = "region", column = "recommend", weights = "survey_weight"))
  )
)
ws <- frame_of(n, 23)
# The sample is 60% north, the population 40% north, 35% south, 25% east.
ws$region <- sample(c("north", "south", "east"), n, TRUE, c(0.60, 0.25, 0.15))
pop <- c(north = 0.40, south = 0.35, east = 0.25)
samp <- table(factor(ws$region, levels = names(pop))) / n
ws$satisfied <- lik(stats::rnorm(n, ifelse(ws$region == "north", 0.6, -0.2), 1))
ws$recommend <- ifelse(stats::runif(n) < ifelse(ws$region == "north", 0.75, 0.45), "yes", "no")
ws$survey_weight <- round(as.numeric(pop[ws$region] / samp[ws$region]), 4)
write_demo("weighted_survey", weighted_survey, ws)

# --- 24. citing_sources ----------------------------------------------------
# An adapted scale cited where it is used: the source of its items, the
# method behind its reliability check and the work the study builds on, each
# listed once at the end of the report.
set.seed(4124)
n <- 90
citing_sources <- sf_instrument(
  title = "Trust in a new team leader", version = "1.0.0",
  description = "References.",
  components = list(
    agree5(),
    sf_choices("tenure", c("under_1", "over_1"), c("Under a year", "A year or more")),
    sf_item("tenure", "How long have you worked in this team?", type = "single_choice",
            choice_set = "tenure", required = TRUE),
    sf_item("trust_1", "My team leader keeps the promises they make.", type = "likert",
            choice_set = "agree5", required = TRUE, scale_id = "trust"),
    sf_item("trust_2", "My team leader looks out for what matters to me.", type = "likert",
            choice_set = "agree5", required = TRUE, scale_id = "trust"),
    sf_item("trust_3", "My team leader has the skills the job needs.", type = "likert",
            choice_set = "agree5", required = TRUE, scale_id = "trust"),
    sframe_scale("trust", "Trust in the team leader", items = c("trust_1", "trust_2", "trust_3"),
                 method = "mean")
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "How much do team members trust their new leader?",
         family = "descriptive", method = "scale_descriptives", roles = list(scales = "trust")),
    list(id = "RQ2", research_question = "Does the trust scale hold together?",
         family = "reliability", method = "reliability_alpha", roles = list(scales = "trust")),
    list(id = "RQ3", research_question = "Do newer and longer-serving members trust the leader differently?",
         family = "group_comparison", method = "t_test_ind",
         roles = list(group = "tenure", outcome = "trust"))
  )
)
citing_sources <- sframe_add_references(citing_sources,
  sframe_reference("mayer_1995", "An integrative model of organizational trust",
                   author = c("Mayer, R. C.", "Davis, J. H.", "Schoorman, F. D."), year = 1995,
                   container = "Academy of Management Review", volume = "20", issue = "3",
                   pages = "709-734", doi = "10.5465/amr.1995.9508080335",
                   cited_by = c("scale:trust", "study")),
  sframe_reference("cronbach_1951", "Coefficient alpha and the internal structure of tests",
                   author = "Cronbach, L. J.", year = 1951, container = "Psychometrika",
                   volume = "16", issue = "3", pages = "297-334", doi = "10.1007/BF02310555",
                   cited_by = "plan:RQ2"))
cs <- frame_of(n, 24)
cs$tenure <- sample(c("under_1", "over_1"), n, TRUE, c(0.4, 0.6))
latent <- stats::rnorm(n, ifelse(cs$tenure == "over_1", 0.4, 0), 1)
for (j in 1:3) cs[[paste0("trust_", j)]] <- lik(latent + stats::rnorm(n, 0, 0.6))
write_demo("citing_sources", citing_sources, cs)

# --- 25. mediation_moderation ----------------------------------------------
# Workload raises stress, stress lowers wellbeing, and support from a manager
# softens the first step.
set.seed(4125)
n <- 200
mediation_moderation <- sf_instrument(
  title = "Workload, stress and wellbeing", version = "1.0.0",
  description = "Mediation and moderation.",
  components = list(
    sf_item("workload", "How heavy has your workload been this month? (0 to 100)",
            type = "slider", slider_min = 0, slider_max = 100, slider_step = 1, required = TRUE),
    sf_item("support", "How much support does your manager give you? (0 to 100)",
            type = "slider", slider_min = 0, slider_max = 100, slider_step = 1, required = TRUE),
    sf_item("stress", "How stressed have you felt at work this month? (0 to 100)",
            type = "slider", slider_min = 0, slider_max = 100, slider_step = 1, required = TRUE),
    sf_item("wellbeing", "How would you rate your wellbeing this month? (0 to 100)",
            type = "slider", slider_min = 0, slider_max = 100, slider_step = 1, required = TRUE)
  ),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Does stress carry the effect of workload to wellbeing?",
         family = "model", method = "mediation",
         roles = list(predictor = "workload", mediator = "stress", outcome = "wellbeing")),
    list(id = "RQ2", research_question = "Does manager support weaken the link from workload to stress?",
         family = "model", method = "moderation",
         roles = list(predictor = "workload", moderator = "support", outcome = "stress"))
  )
)
mm <- frame_of(n, 25)
w <- stats::rnorm(n); su <- stats::rnorm(n)
st <- 0.5 * w - 0.2 * su - 0.25 * w * su + stats::rnorm(n, 0, 0.8)
wb <- -0.55 * st + 0.1 * w + stats::rnorm(n, 0, 0.8)
to100 <- function(z) round(pmin(100, pmax(0, 50 + 15 * z)))
mm$workload <- to100(w); mm$support <- to100(su)
mm$stress <- to100(st); mm$wellbeing <- to100(wb)
write_demo("mediation_moderation", mediation_moderation, mm)

# --- 26. cb_sem ------------------------------------------------------------
# CB-SEM as it usually comes out: a model that fits without fitting
# perfectly, 1 weak item and 1 path whose interval includes 0. The misfit is
# put there on purpose. tr_3 and tr_4 share wording, so their errors
# correlate, and pq_4 also carries some staff support, which the declared
# model leaves out. re_3 loads .44, below the plan's .50. Staff support has
# almost no direct path to recommendation.
set.seed(4126)
n <- 300
cb_items <- list(
  pq = c("The sessions covered what I came for.", "The speakers explained things clearly.",
         "The programme was well put together.", "The timetable left room for questions."),
  ss = c("Staff were easy to find.", "Staff answered my questions.", "Staff treated me with respect."),
  tr = c("The organiser keeps its promises.", "I can rely on the organiser.",
         "The organiser is honest about what it offers.", "The organiser is honest about its prices."),
  re = c("I would recommend the event to a colleague.", "I would speak well of the event.",
         "I have posted about the event online."))
cb_names <- c(pq = "Programme quality", ss = "Staff support", tr = "Trust in the organiser", re = "Recommendation")
cb_ids <- lapply(stats::setNames(names(cb_items), names(cb_items)), function(k) paste0(k, "_", seq_along(cb_items[[k]])))
cb_constructs <- lapply(names(cb_items), function(k) sf_construct(k, label = cb_names[[k]], items = cb_ids[[k]]))
cb_sem <- sf_instrument(
  title = "What makes attendees recommend an event?", version = "1.0.0",
  description = "A covariance-based structural equation model, from its measurement model to its paths.",
  components = c(
    list(agree5()),
    unlist(lapply(names(cb_items), function(k) mk(k, cb_items[[k]], k)), recursive = FALSE),
    lapply(names(cb_items), function(k) sf_scale(k, cb_names[[k]], items = cb_ids[[k]]))),
  models = list(
    sf_model(id = "measurement", label = "Measurement model", type = "cfa", engine = "lavaan",
             constructs = cb_constructs),
    sf_model(id = "structural", label = "Trust as the route to recommendation", type = "cb_sem", engine = "lavaan",
             constructs = cb_constructs,
             paths = list(sf_path("pq", "tr"), sf_path("ss", "tr"), sf_path("tr", "re"),
                          sf_path("pq", "re"), sf_path("ss", "re")),
             indirect = list(sf_indirect("pq", "tr", "re"), sf_indirect("ss", "tr", "re")))),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Do the items measure the 4 constructs they were written for?",
         family = "model", method = "cfa_fit", roles = list(model = "measurement")),
    # 1,000 bootstrap draws keep the demo quick. A study keeps the default.
    list(id = "RQ2", research_question = "Do programme quality and staff support lead to recommendation through trust in the organiser?",
         family = "model", method = "sem_fit", roles = list(model = "structural"), options = list(bootstrap = 1000)),
    list(id = "RQ3", research_question = "Could a common method explain the correlations?",
         family = "model", method = "cmv", roles = list(model = "structural")),
    list(id = "RQ4", research_question = "What lavaan syntax fits the same model?",
         family = "measurement", method = "sem_lavaan_syntax", roles = list(model = "structural")))
)
cbs <- frame_of(n, 26)
local({
  lam <- list(pq = c(.78, .72, .75), ss = c(.80, .74, .70), tr = c(.76, .80, .68, .66), re = c(.84, .78, .44))
  e <- matrix(stats::rnorm(n * 4), n)
  pq <- e[, 1]
  ss <- .40 * pq + sqrt(1 - .40^2) * e[, 2]
  tr <- .48 * pq + .24 * ss
  tr <- tr + sqrt(1 - stats::var(tr)) * e[, 3]
  re <- .46 * tr + .20 * pq + .04 * ss
  re <- re + sqrt(1 - stats::var(re)) * e[, 4]
  shared <- stats::rnorm(n)
  f <- list(pq = pq, ss = ss, tr = tr, re = re)
  for (k in names(f)) for (j in seq_along(cb_items[[k]])) {
    noise <- stats::rnorm(n)
    x <- if (k == "pq" && j == 4) .50 * pq + .28 * ss + .76 * noise else {
      if (k == "tr" && j > 2) noise <- sqrt(.35) * shared + sqrt(.65) * noise
      lam[[k]][j] * f[[k]] + sqrt(1 - lam[[k]][j]^2) * noise
    }
    cbs[[paste0(k, "_", j)]] <<- lik(x)
  }
})
write_demo("cb_sem", cb_sem, cbs)

# --- 27. pls_sem -----------------------------------------------------------
# PLS-SEM with what CB-SEM cannot hold: a formative construct. Event
# organisation is made up of 4 separate parts, and the last of them, the
# catering, was drawn with almost no weight, so its p value is above .05. it_3
# loads near .60, below the .708 usually asked for, and 2 direct paths to
# intention have intervals that include 0.
set.seed(4127)
n <- 200
pls_items <- list(
  og = c("Registration was quick.", "The signs made it easy to find each room.",
         "The sessions started on time.", "The catering suited my needs."),
  co = c("The content was useful to my work.", "The content was up to date.", "The content went deep enough."),
  va = c("The event was worth its price.", "The event was worth my time.", "I got more from the event than I paid for."),
  it = c("I intend to come next year.", "I have next year's dates in mind.", "I would come even if it cost more."))
pls_names <- c(og = "Event organisation", co = "Content", va = "Perceived value", it = "Intention to return")
pls_ids <- lapply(stats::setNames(names(pls_items), names(pls_items)), function(k) paste0(k, "_", seq_along(pls_items[[k]])))
pls_sem <- sf_instrument(
  title = "What makes an event worth coming back to?", version = "1.0.0",
  description = "A partial least squares structural equation model with 1 formative construct.",
  components = c(
    list(agree5()),
    # Event organisation is no scale: its items are its parts, and they need
    # not agree with each other.
    lapply(seq_along(pls_items$og), function(k) sf_item(pls_ids$og[k], pls_items$og[k], type = "likert", choice_set = "agree5")),
    unlist(lapply(c("co", "va", "it"), function(k) mk(k, pls_items[[k]], k)), recursive = FALSE),
    lapply(c("co", "va", "it"), function(k) sf_scale(k, pls_names[[k]], items = pls_ids[[k]]))),
  models = list(
    sf_model(id = "value", label = "Value as the route to return", type = "pls_sem", engine = "seminr",
             constructs = lapply(names(pls_items), function(k) sf_construct(
               k, label = pls_names[[k]], items = pls_ids[[k]], mode = if (k == "og") "formative" else "reflective")),
             paths = list(sf_path("og", "va"), sf_path("co", "va"), sf_path("va", "it"),
                          sf_path("og", "it"), sf_path("co", "it")))),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Do organisation and content raise the intention to return, and does perceived value?",
         family = "model", method = "pls_sem_fit", roles = list(model = "value"), options = list(bootstrap = 1000)),
    list(id = "RQ2", research_question = "Are the 3 scales reliable enough to read on their own?",
         family = "reliability", method = "reliability_omega", roles = list(scales = c("co", "va", "it"))),
    list(id = "RQ3", research_question = "What seminr syntax fits the same model?",
         family = "measurement", method = "seminr_syntax", roles = list(model = "value")))
)
pls <- frame_of(n, 27)
local({
  og <- matrix(stats::rnorm(n * 4), n)
  R <- matrix(.30, 4, 4)
  diag(R) <- 1
  og <- og %*% chol(R)
  org <- drop(og %*% c(.55, .40, .30, .02))
  org <- org / stats::sd(org)
  co <- .35 * org + sqrt(1 - .35^2) * stats::rnorm(n)
  va <- .28 * org + .42 * co
  va <- va + sqrt(1 - stats::var(va)) * stats::rnorm(n)
  it <- .50 * va + .16 * co + .05 * org
  it <- it + sqrt(1 - stats::var(it)) * stats::rnorm(n)
  lam <- list(co = c(.84, .80, .76), va = c(.86, .82, .78), it = c(.88, .82, .50))
  f <- list(co = co, va = va, it = it)
  for (j in 1:4) pls[[paste0("og_", j)]] <<- lik(og[, j])
  for (k in names(f)) for (j in 1:3) {
    pls[[paste0(k, "_", j)]] <<- lik(lam[[k]][j] * f[[k]] + sqrt(1 - lam[[k]][j]^2) * stats::rnorm(n))
  }
})
write_demo("pls_sem", pls_sem, pls)

# --- 21. instrument_revision ----------------------------------------------
# A disclosed amendment: what changed, why, and who signed it off.
# Screens first, as write_demo() gave first_survey, so the amendment's
# previous state is the shipped first_survey and write_demo() adds nothing.
if (length(first_survey$render) == 0) {
  first_survey$render <- surveyframe:::sframe_demo_screens(first_survey$meta$title)
  first_survey$render$thankyou$message <- shipped_thankyou
}
first_survey$meta$created_at <- shipped_created_at(
  file.path(out_dir, "first_survey.sframe"), first_survey$meta$created_at)
first_survey <- apply_story(first_survey, demo_stories$first_survey)
revised <- first_survey
revised$items <- lapply(revised$items, function(it) {
  if (identical(it$id, "suggestion")) {
    it$label <- "What is the single thing you would change about next year?"
  }
  it
})
revised$meta$version <- "1.1.0"
instrument_revision <- amend_sframe(
  first_survey, revised,
  reason_code = "instrument_revision",
  reason_text = paste("Reworded the open question after a face-validity pass:",
                      "readers were listing several changes at once, so the",
                      "answers were hard to code."),
  tier = "design",
  author = "M. A. Sharafuddin",
  deviation_report = paste("The open question moved from an unbounded prompt",
                           "to a single-change prompt. No analysis block",
                           "changed. Responses collected before this",
                           "amendment remain analysable and are reported",
                           "separately.")
)
write_demo("instrument_revision", instrument_revision, fs,
           reuse_responses = "first_survey")

# --- 22. verification ------------------------------------------------------
# The clean file verifies. A tampered copy reports as modified.
write_demo("verification", first_survey, fs, reuse_responses = "first_survey")
local({
  clean <- file.path(out_dir, "verification.sframe")
  txt <- readLines(clean, warn = FALSE)
  # Alter 1 response label, leaving the stored hash untouched, which is what a
  # quiet edit to a shared file looks like.
  hit <- grep('"I have attended before"', txt, fixed = TRUE)[1]
  txt[hit] <- sub("I have attended before", "I have attended previously",
                  txt[hit], fixed = TRUE)
  writeLines(txt, file.path(out_dir, "verification_tampered.sframe"))
  cat("  verification_tampered.sframe written (1 label altered, hash left alone)\n")
})

cat("\nDone. ", length(written), " demos in ", out_dir, "\n", sep = "")
