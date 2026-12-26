# R/study.R
#
# The study an instrument serves: a problem
# statement, the objectives, and the sampling plan. Bounded so it stays a
# declaration the package can check and not a proposal: objectives are short
# items with ids, each plan block names the objective it serves, and the
# sampling method comes from a fixed list. Inside the content hash, never on
# the respondent's page, and a change to it after collection is a design
# amendment.

sframe_study_fields <- c("problem", "objectives", "sampling", "preregistration", "storage")
# The preregistration fields, each an optional text, named for what they ask
# and not for any 1 registry: sframe_registration_answers() maps them onto a
# registry's own questions. Each has its group (the Study tab's headings and
# the plan's order), its label and the prompt the plan prints when it is
# empty. registries.json and the builder's PREREG_FIELDS follow this order.
sframe_prereg_spec <- data.frame(
  field = c("existing_data", "design", "conditions", "randomisation", "blinding", "causal_aim",
            "data_collection", "sample_size_rationale", "stopping_rule",
            "primary_outcomes", "secondary_outcomes", "exclusion_rules", "transformations",
            "missing_data", "multiplicity", "contingency", "exploratory_analyses",
            "context"),
  group = c(rep("Design", 6), rep("Sampling and data collection", 3), rep("Analysis", 8), "Other"),
  label = c("Existing data", "Study design", "Conditions", "Randomisation", "Blinding",
            "Causal claims", "Data collection", "Sample size rationale", "Stopping rule",
            "Primary outcomes", "Secondary outcomes", "Exclusion rules", "Transformations",
            "Missing data", "Multiplicity", "Contingency decisions", "Exploratory analyses",
            "Other information"),
  prompt = c(
    "whether any data exist yet, and whether you have looked at them.",
    "the design: for example a cross-sectional survey, an experiment or a panel.",
    "the conditions or groups respondents are assigned to, if any.",
    "how respondents are assigned to conditions, if they are.",
    "who does not know which condition a respondent is in, if anyone.",
    "whether the study aims to show cause and effect, and why its design allows it.",
    "how and where responses are collected, and how respondents are recruited.",
    "why the planned sample size is enough: a power analysis or another reason.",
    "when data collection ends: a date, a sample size or another rule.",
    "the outcomes that answer the main question.",
    "the secondary outcomes.",
    "which responses will be excluded, and why.",
    "how answers are recoded, combined or transformed before analysis, beyond the scales' scoring.",
    "how missing answers are handled, beyond each scale's own rule.",
    "how the tests are corrected for being run together, if at all.",
    "what you will do if an assumption fails or the planned sample is not reached.",
    "analyses you may run that the plan does not declare.",
    "anything else a reader of the plan should know."),
  stringsAsFactors = FALSE)
sframe_preregistration_fields <- sframe_prereg_spec$field
# The fields as the plan names them, and the prompt each gets when empty.
sframe_prereg_labels <- c(stats::setNames(sframe_prereg_spec$label, sframe_prereg_spec$field),
                          significance_level = "Significance level")
sframe_prereg_prompts <- c(stats::setNames(sframe_prereg_spec$prompt, sframe_prereg_spec$field),
                           significance_level = "the alpha each test is judged against.")
sframe_sampling_fields <- c("population", "method", "method_other", "planned_n")

#' Sampling methods a study can declare
#'
#' The fixed list `study$sampling$method` is checked against.
#' * Probability methods: `"simple_random"`, `"systematic"`,
#'   `"stratified"` and `"cluster"`. Every member of the population has a
#'   known chance of selection.
#' * Non-probability methods: `"convenience"`, `"purposive"`, `"quota"`
#'   and `"snowball"`. A report says the sample is a non-probability one,
#'   so its results do not generalise to the population by sampling theory.
#' * `"census"`: the whole population is asked.
#' * `"other"`: described in `study$sampling$method_other`, which is then
#'   required.
#'
#' @param type `"all"` (the default), `"probability"`, `"non_probability"`
#'   or `"census"`.
#' @return A character vector.
#' @export
#' @family Design functions
#' @examples
#' sframe_sampling_methods()
#' sframe_sampling_methods("non_probability")
sframe_sampling_methods <- function(type = c("all", "probability", "non_probability", "census")) {
  type <- match.arg(type)
  groups <- list(
    probability = c("simple_random", "systematic", "stratified", "cluster"),
    non_probability = c("convenience", "purposive", "quota", "snowball"),
    census = "census")
  if (identical(type, "all")) c(unlist(groups, use.names = FALSE), "other") else groups[[type]]
}

#' The study an instrument serves
#'
#' Returns the instrument's `study`: the problem statement, the objectives
#' (each with an `id` such as `"O1"` and its `text`), and the sampling plan
#' (`population`, `method` from [sframe_sampling_methods()], `method_other`
#' describing an `"other"` method, and `planned_n`), and the preregistration
#' fields a plan states beyond its research questions (`preregistration`, with
#' `exclusion_rules`, `stopping_rule`, `primary_outcomes`,
#' `secondary_outcomes`, `multiplicity` and `contingency`, each an optional
#' text). The study is inside the hash, so on a published instrument a change
#' to any of these is a design amendment, recorded with [amend_sframe()].
#' Set it with `sframe_instrument(study = )` or by assigning
#' `instrument$study`. Each research question may name the objective it serves in its
#' `objective` field. The study is never shown to respondents, since telling
#' them the aims can bias their answers.
#'
#' [validate_sframe()] refuses a malformed study, an objective id used twice
#' and a research question naming an objective that does not exist. It notes, without
#' failing, an objective no research question serves, a research question
#' that names no objective and a problem statement over 150 words.
#'
#' @param x An `sframe` object.
#' @param ... Ignored.
#' @return A list with `problem`, `objectives`, `sampling`,
#'   `preregistration` and `storage`, each `NULL` when not declared. `storage`
#'   holds where the answers are stored, as [seal_sframe()] records it.
#' @export
#' @family Design functions
#' @examples
#' ins <- sframe_instrument("Study", components = list(sframe_item("q1", "Q?", "text")),
#'   study = list(problem = "Why do students leave the course?",
#'                objectives = list(list(id = "O1", text = "Describe the reasons."))))
#' sframe_get_study(ins)$objectives
sframe_get_study <- function(x, ...) {
  sframe_check_instrument(x)
  s <- x$study %||% list()
  list(problem = s$problem, objectives = s$objectives, sampling = s$sampling,
       preregistration = s$preregistration, storage = s$storage)
}

# The study as read from JSON, with the shapes R code expects.
sframe_restore_study <- function(study) {
  if (!is.list(study) || length(study) == 0) return(NULL)
  if (!is.null(study$problem)) study$problem <- sframe_as_vector(study$problem, "character")
  if (!is.null(study$objectives)) {
    study$objectives <- lapply(study$objectives, function(o) {
      o$id <- sframe_as_vector(o$id, "character")
      o$text <- sframe_as_vector(o$text, "character")
      o
    })
  }
  if (!is.null(study$sampling$planned_n) && is.numeric(study$sampling$planned_n) &&
      length(study$sampling$planned_n) == 1 && study$sampling$planned_n == round(study$sampling$planned_n)) {
    study$sampling$planned_n <- as.integer(study$sampling$planned_n)
  }
  if (is.list(study$preregistration)) {
    study$preregistration <- lapply(study$preregistration, sframe_as_vector, "character")
  }
  if (is.list(study$storage)) study$storage <- lapply(study$storage, sframe_as_vector, "character")
  study
}

# The study as written: only what is declared, and nothing when it is empty,
# so an instrument with no study hashes as it did before the field existed.
sframe_study_plain <- function(study) {
  if (!is.list(study)) return(NULL)
  study <- Filter(function(v) length(v) > 0, study)
  if (!is.null(study$sampling)) {
    study$sampling <- Filter(function(v) length(v) > 0, study$sampling)
    if (!is.null(study$sampling$planned_n) && is.numeric(study$sampling$planned_n) &&
        isTRUE(study$sampling$planned_n == round(study$sampling$planned_n))) {
      study$sampling$planned_n <- as.integer(study$sampling$planned_n)
    }
    if (length(study$sampling) == 0) study$sampling <- NULL
  }
  if (!is.null(study$objectives)) study$objectives <- unname(study$objectives)
  if (!is.null(study$preregistration)) {
    study$preregistration <- Filter(function(v) length(v) > 0, study$preregistration)
    if (length(study$preregistration) == 0) study$preregistration <- NULL
  }
  if (!is.null(study$storage)) {
    study$storage <- Filter(function(v) length(v) > 0, study$storage)
    if (length(study$storage) == 0) study$storage <- NULL
  }
  if (length(study) == 0) NULL else study
}

# What the validator says of a study: problems that fail it, and notes on the
# trace from objective to research question, which do not.
sframe_study_problems <- function(instrument) {
  problems <- character(0)
  notes <- character(0)
  s <- instrument$study
  one_string <- function(x) is.character(x) && length(x) == 1 && !is.na(x)
  # The trace from objective to research question. A plan block's objective
  # is checked whether or not there is a study: it is "" or an objective id,
  # and an id the study does not declare, or with no study at all, fails.
  plan <- instrument$analysis_plan %||% list()
  block_ids <- vapply(seq_along(plan), function(k) {
    id <- plan[[k]]$id
    if (one_string(id) && nzchar(id)) id else sprintf("%d", k)
  }, character(1))
  named <- character(length(plan))
  for (k in seq_along(plan)) {
    o <- plan[[k]]$objective
    if (is.null(o)) next
    if (!one_string(o)) {
      problems <- c(problems, sprintf(paste0("Research question %s's objective must be 1 objective id, such as O1, ",
                                             "or \"\" for none."), block_ids[k]))
    } else if (nzchar(o) && !grepl("^[A-Za-z][A-Za-z0-9_]*$", o)) {
      problems <- c(problems, sprintf(paste0("Research question %s's objective '%s' is not an objective id: ",
                                             "use letters, digits and underscores, starting with a letter, ",
                                             "such as O1, or \"\" for none."), block_ids[k], o))
    } else {
      named[k] <- o
    }
  }
  trace <- function(ids) {
    out <- character(0)
    for (u in setdiff(unique(named[nzchar(named)]), ids)) {
      out <- c(out, sprintf("%s %s %s objective '%s', which the study does not declare.",
                            sframe_plural(sum(named == u), "Research question", "Research questions"),
                            paste(block_ids[named == u], collapse = ", "),
                            sframe_plural(sum(named == u), "names", "name"), u))
    }
    out
  }
  if (is.null(s)) return(list(problems = c(problems, trace(character(0))), notes = notes))
  # Present means declared: the profile has no empty study, objectives or
  # sampling, and the writer leaves out what is empty.
  if (length(s) == 0) {
    problems <- c(problems, paste0("`study` is present and empty. Drop it: an instrument with no ",
                                   "study has no `study` field."))
    return(list(problems = c(problems, trace(character(0))), notes = notes))
  }
  if (!is.list(s) || is.null(names(s))) {
    return(list(problems = c(problems, "`study` must be a named list with problem, objectives, sampling, preregistration and storage."),
                notes = notes))
  }
  extra <- setdiff(names(s), sframe_study_fields)
  if (length(extra)) {
    problems <- c(problems, sprintf("`study` has unknown %s: %s. It holds problem, objectives, sampling, preregistration and storage.",
                                    sframe_plural(length(extra), "field"), paste(extra, collapse = ", ")))
  }
  if (!is.null(s$problem)) {
    if (!one_string(s$problem)) {
      problems <- c(problems, "`study$problem` must be 1 paragraph of text.")
    } else if (length(strsplit(trimws(s$problem), "\\s+")[[1]]) > 150) {
      notes <- c(notes, paste0("The problem statement runs over 150 words. Keep it to 1 short ",
                               "paragraph: the background belongs in the protocol, not the instrument."))
    }
  }
  problems <- c(problems, sframe_storage_problems(s$storage))
  ids <- character(0)
  if (!is.null(s$objectives)) {
    if (length(s$objectives) == 0) {
      problems <- c(problems, "`study$objectives` is present and empty. Drop it, or declare at least 1 objective.")
    } else if (!is.list(s$objectives)) {
      problems <- c(problems, "`study$objectives` must be a list of objectives, each with an id and text.")
    } else {
      for (k in seq_along(s$objectives)) {
        o <- s$objectives[[k]]
        id <- if (is.list(o)) o$id else NULL
        if (!one_string(id) || !grepl("^[A-Za-z][A-Za-z0-9_]*$", id)) {
          problems <- c(problems, sprintf(paste0("Objective %d needs an id of letters, digits and ",
                                                 "underscores, starting with a letter, such as O1."), k))
          next
        }
        if (!one_string(o$text) || !nzchar(trimws(o$text))) {
          problems <- c(problems, sprintf("Objective '%s' needs its text.", id))
        }
        ids <- c(ids, id)
      }
      dup <- unique(ids[duplicated(ids)])
      if (length(dup)) {
        problems <- c(problems, sprintf("Objective %s used more than once: %s.", sframe_plural(length(dup), "id"),
                                        paste(dup, collapse = ", ")))
      }
    }
  }
  if (!is.null(s$sampling)) {
    sp <- s$sampling
    if (length(sp) == 0) {
      problems <- c(problems, "`study$sampling` is present and empty. Drop it, or declare the sampling plan.")
    } else if (!is.list(sp)) {
      problems <- c(problems, "`study$sampling` must be a list with population, method and planned_n.")
    } else {
      extra <- setdiff(names(sp) %||% character(0), sframe_sampling_fields)
      if (length(extra)) {
        problems <- c(problems, sprintf("`study$sampling` has unknown %s: %s.", sframe_plural(length(extra), "field"),
                                        paste(extra, collapse = ", ")))
      }
      if (!is.null(sp$population) && !one_string(sp$population)) {
        problems <- c(problems, "`study$sampling$population` must be a single string.")
      }
      if (!is.null(sp$method) && (!one_string(sp$method) || !sp$method %in% sframe_sampling_methods())) {
        problems <- c(problems, sprintf("`study$sampling$method` must be one of %s.",
                                        paste(sframe_sampling_methods(), collapse = ", ")))
      }
      other <- sp$method_other
      if (identical(sp$method, "other") && (!one_string(other) || !nzchar(trimws(other)))) {
        problems <- c(problems, paste0("`study$sampling$method` is \"other\", so ",
                                       "`study$sampling$method_other` must describe it."))
      }
      if (!is.null(other) && !identical(sp$method, "other")) {
        problems <- c(problems, paste0("`study$sampling$method_other` describes an \"other\" ",
                                       "method, and the method is not \"other\"."))
      }
      n <- sp$planned_n
      if (!is.null(n) && (!is.numeric(n) || length(n) != 1 || is.na(n) || n < 1 || n != round(n))) {
        problems <- c(problems, "`study$sampling$planned_n` must be a whole number of 1 or more.")
      }
    }
  }
  if (!is.null(s$preregistration)) {
    pr <- s$preregistration
    if (!is.list(pr) || (length(pr) && is.null(names(pr)))) {
      problems <- c(problems, paste0("`study$preregistration` must be a list of texts named ",
                                     paste(sframe_preregistration_fields, collapse = ", "), "."))
    } else if (length(pr) == 0) {
      problems <- c(problems, "`study$preregistration` is present and empty. Drop it, or write at least 1 of its fields.")
    } else {
      extra <- setdiff(names(pr), sframe_preregistration_fields)
      if (length(extra)) {
        problems <- c(problems, sprintf("`study$preregistration` has unknown %s: %s. It holds %s.",
                                        sframe_plural(length(extra), "field"), paste(extra, collapse = ", "),
                                        paste(sframe_preregistration_fields, collapse = ", ")))
      }
      for (f in intersect(names(pr), sframe_preregistration_fields)) {
        v <- pr[[f]]
        if (!one_string(v) || !grepl("\\S", v)) {
          problems <- c(problems, sprintf("`study$preregistration$%s` must be 1 text, not blank.", f))
        }
      }
    }
  }
  problems <- c(problems, trace(ids))
  if (sframe_small_planned_n(instrument)) notes <- c(notes, sframe_small_sample_note)
  if (sframe_exclusions_unplanned(instrument)) {
    notes <- c(notes, sframe_exclusions_unplanned_note)
  }
  notes <- c(notes, sframe_missing_rule_notes(instrument))
  if (length(ids)) {
    for (id in setdiff(ids, named)) {
      notes <- c(notes, sprintf("Objective '%s' is served by no research question.", id))
    }
    # A measurement check (reliability, item diagnostics, data quality)
    # serves no objective by design, so it gets no note.
    is_check <- vapply(plan, sframe_plan_is_check, logical(1))
    for (b in block_ids[!nzchar(named) & !is_check]) {
      notes <- c(notes, sprintf("Research question '%s' names no objective.", b))
    }
  }
  list(problems = problems, notes = notes)
}

# A planned sample under 30 is kept, with a note: a census of a small group or
# a pilot can be right. The builder says the same under the box.
sframe_small_planned_n <- function(instrument) {
  sp <- if (is.list(instrument$study)) instrument$study$sampling
  n <- if (is.list(sp)) sp$planned_n
  is.numeric(n) && length(n) == 1 && !is.na(n) && n >= 1 && n < 30
}
sframe_small_sample_note <- paste0(
  "The planned sample size is under 30, which is very small. Most planned tests need more. ",
  "Say why it is enough in the sample size rationale.")

# Exclusion rules written in the preregistration are words a reader sees.
# The Quality screen applies only the rules a data quality question in the
# plan declares, so rules in words alone exclude no one.
sframe_exclusions_unplanned <- function(instrument) {
  pr <- if (is.list(instrument$study)) instrument$study$preregistration
  if (!is.list(pr)) return(FALSE)
  rule <- pr$exclusion_rules
  if (!is.character(rule) || length(rule) != 1 || is.na(rule) || !grepl("\\S", rule)) return(FALSE)
  !any(vapply(instrument$analysis_plan %||% list(), function(b) {
    identical(tryCatch(sframe_analysis_method(b), error = function(e) ""), "quality") ||
      identical(as.character(b$family %||% "")[1], "data_quality")
  }, logical(1)))
}
# Written rules with no rule set on the plan, whether or not it has a data
# quality question. Analyse and the report say so beside the results. An
# answer that there are none is no rule. A response removed by hand sets no
# rule, so the note stays.
sframe_exclusions_unapplied <- function(instrument) {
  pr <- if (is.list(instrument$study)) instrument$study$preregistration
  rule <- if (is.list(pr)) pr$exclusion_rules
  if (!is.character(rule) || length(rule) != 1 || is.na(rule) || !grepl("\\S", rule)) return(FALSE)
  if (grepl("^\\s*(none|nil|no|n/?a|not applicable|no exclusions?( rules?)?|no one is excluded)\\s*[.]?\\s*$",
            rule, ignore.case = TRUE)) return(FALSE)
  k <- sframe_quality_block_index(instrument)
  opts <- if (is.na(k)) list() else instrument$analysis_plan[[k]]$options
  if (length(unlist(opts[["exclude"]])) || length(unlist(opts[["exclude_answers"]]))) return(FALSE)
  !any(vapply(instrument$checks %||% list(), function(ch)
    identical(as.character(ch$fail_action %||% "")[1], "exclude"), logical(1)))
}
sframe_exclusions_unapplied_note <- paste0(
  "This study states exclusion rules in words, and its plan sets none of them, so they are not ",
  "applied to these results. To apply them, set the same rules on a data quality question in the plan.")
sframe_exclusions_unplanned_note <- paste0(
  "The preregistration states exclusion rules in words only. The plan has no data quality ",
  "question, so the Quality screen sets no time cut-off and excludes no one. Add a data ",
  "quality question to the plan that declares the same rules.")

# The rule the preregistration's missing data answer states for scale
# scores, read only where the text states it plainly: "at least 2 answered
# items", "a minimum of two valid items", "3 or more items", "2 of 3 items",
# "all items needed" or "answered all items". Returns list(k, of), with k
# the number of items a score needs (NA for every item) and `of` the number
# of items the text speaks of (NA when it names none). NULL when the text
# states no rule, 2 different rules or a second count such as "or at least 3
# for the long scales", so an unclear text gives no note.
sframe_missing_text_rule <- function(text) {
  if (!is.character(text) || length(text) != 1 || is.na(text)) return(NULL)
  x <- tolower(gsub("\\s+", " ", text))
  words <- c(one = 1, two = 2, three = 3, four = 4, five = 5, six = 6, seven = 7,
             eight = 8, nine = 9, ten = 10)
  num <- paste0("(\\d+|", paste(names(words), collapse = "|"), ")")
  as_n <- function(s) {
    s <- trimws(s %||% "")
    if (is.na(s) || !nzchar(s)) return(NA_real_)
    if (s %in% names(words)) unname(words[s]) else suppressWarnings(as.numeric(s))
  }
  adj <- "(?:(?:answered|valid|completed|complete|non-missing|nonmissing|scale) )?"
  # "2 items missing" counts the missing items, the other way round.
  items <- "items?\\b(?! (?:are |is |were |was )?(?:missing|unanswered|skipped|blank|left blank))"
  found <- character(0)
  grab <- function(pattern, make) {
    for (hit in regmatches(x, gregexpr(pattern, x, perl = TRUE))[[1]]) {
      g <- regmatches(hit, regexec(pattern, hit, perl = TRUE))[[1]]
      found <<- c(found, make(g))
    }
  }
  key <- function(k, of = NA_real_) paste(k, of)
  # "at least 2 items", "a minimum of 2 items", "no fewer than 2 items"
  grab(paste0("\\b(?:at least|a minimum of|minimum of|no fewer than|no less than) ", num, " ", adj, items),
       function(g) key(as_n(g[2])))
  # "2 or more items"
  grab(paste0("(?<![\\d.])\\b", num, " or more ", adj, items), function(g) key(as_n(g[2])))
  # "2 of 3 items", "2 of the items", "2 out of 3 items"
  grab(paste0("(?<![\\d.])\\b", num, " (?:out )?of (?:the |its |their )?(?:", num, " )?", adj, items),
       function(g) key(as_n(g[2]), as_n(g[3])))
  # "all items needed", "all 3 items are required", "answered all items"
  all_items <- paste0("(?<!not )\\ball (?:of )?(?:the |its |their |each scale's |the scale's )?(?:",
                      num, " )?", adj, "items")
  grab(paste0(all_items, " (?:are |is |must be |to be )?(?:needed|required|answered|valid|complete|completed)\\b"),
       function(g) key(NA))
  grab(paste0("\\b(?:answer|answers|answered|answering|complete|completes|completed|respond to|",
              "responded to|need|needs|require|requires) (?:on |to )?", all_items, "\\b"),
       function(g) key(NA))
  found <- unique(found)
  if (length(found) != 1) return(NULL)
  parts <- strsplit(found, " ", fixed = TRUE)[[1]]
  k <- suppressWarnings(as.numeric(parts[1]))
  of <- suppressWarnings(as.numeric(parts[2]))
  if (!is.na(k) && (k < 1 || k != round(k))) return(NULL)
  # A second count elsewhere in the text, such as "or at least 3 for the
  # long scales", makes the rule unclear.
  counts <- regmatches(x, gregexpr(paste0("\\b(?:at least|at most|a minimum of|minimum of|a maximum of|",
                                          "no fewer than|no less than|fewer than|less than|up to) ", num,
                                          "|(?<![\\d.])\\b", num, " or (?:more|fewer)"), x, perl = TRUE))[[1]]
  n_said <- vapply(counts, function(s) as_n(sub(".*?\\b(\\d+|[a-z]+)(?: or (?:more|fewer))?$", "\\1", s, perl = TRUE)),
                   numeric(1))
  if (length(setdiff(n_said, c(k, of)))) return(NULL)
  list(k = k, of = of)
}

# The text's rule as the note words it.
sframe_missing_text_words <- function(rule) {
  if (is.na(rule$k)) return("all items")
  if (!is.na(rule$of)) return(paste(rule$k, "of", rule$of, "items"))
  paste("at least", rule$k, if (rule$k == 1) "answered item" else "answered items")
}

# Each scale whose own rule (min_valid, or every item without it) disagrees
# with the rule the preregistration's missing data answer states plainly:
# a list of list(scale, scale_rule, text_rule), empty when the text states
# no clear rule. A text on "2 of 3 items" speaks only of 3-item scales.
sframe_missing_rule_conflicts <- function(instrument) {
  pr <- if (is.list(instrument$study)) instrument$study$preregistration
  if (!is.list(pr)) return(list())
  rule <- sframe_missing_text_rule(pr$missing_data)
  if (is.null(rule)) return(list())
  out <- list()
  for (s in instrument$scales %||% list()) {
    n <- length(unique(unlist(s$items)))
    mv <- s$min_valid
    if (!n || (!is.null(mv) && !(is.numeric(mv) && length(mv) == 1 && !is.na(mv) &&
                                   mv == round(mv) && mv >= 1 && mv <= n))) next
    k_scale <- if (is.null(mv)) n else as.integer(mv)
    if (!is.na(rule$of) && rule$of != n) next
    k_text <- if (is.na(rule$k)) n else rule$k
    if (k_text == k_scale) next
    out[[length(out) + 1L]] <- list(
      scale = as.character(s$id)[1],
      scale_rule = if (k_scale >= n) sframe_all_items_words(n) else paste("at least", k_scale, "of", n, "items"),
      text_rule = sframe_missing_text_words(rule))
  }
  out
}
sframe_missing_rule_notes <- function(instrument) {
  vapply(sframe_missing_rule_conflicts(instrument), function(cf) paste0(
    "Scale '", cf$scale, "' needs ", cf$scale_rule, " for a score, and the preregistration's ",
    "missing data answer says ", cf$text_rule, ". score_scales() follows the scale, so make ",
    "the 2 agree: set the scale's min_valid, or rewrite the missing data answer."), character(1))
}

#' Notes from a validation
#'
#' The notes [validate_sframe()] makes without failing the instrument: an
#' objective no research question serves, a research question that names no
#' objective, a problem statement over 150 words, exclusion rules written
#' in the preregistration with no data quality question in the plan to apply
#' them and a missing data answer in the preregistration that states a
#' different number of answered items from a scale's own rule.
#'
#' @param x An [sframe_validation] object.
#' @return A character vector, empty when there is nothing to note.
#' @export
#' @family Inspect functions
#' @examples
#' sframe_notes(validate_sframe(sframe_demo("likert_scale")$instrument, strict = FALSE))
sframe_notes <- function(x) {
  if (!inherits(x, "sframe_validation")) {
    rlang::abort("`x` must be the result of validate_sframe().",
                 class = c("sframe_validation_error", "sframe_error"))
  }
  as.character(x$notes %||% character(0))
}

# The study for a report's plan section: the
# problem, the objectives, and the trace from each objective to the research
# questions that name it, built once for both engines. NULL when the
# instrument describes no study.
sframe_report_study <- function(instrument, keys = sframe_md_keys(instrument)) {
  s <- instrument$study %||% list()
  if (!length(s)) return(NULL)
  plan <- instrument$analysis_plan %||% list()
  # "RQ 3: question", numbered by the block's place in the plan as the
  # result headings are, never by its id, which is an internal name.
  plan_labels <- sframe_plan_labels(plan)
  rq_label <- function(b, i) sframe_plan_heading(plan_labels[i], b$research_question)
  serves <- vapply(plan, function(b) as.character(b$objective %||% "")[1], character(1))
  objectives <- s$objectives %||% list()
  obj_tab <- NULL
  trace <- NULL
  if (length(objectives)) {
    ids <- vapply(objectives, function(o) as.character(o$id %||% ""), character(1))
    texts <- vapply(objectives, function(o) as.character(o$text %||% ""), character(1))
    obj_tab <- data.frame(ID = ids, Objective = texts, stringsAsFactors = FALSE)
    rqs <- vapply(ids, function(id) {
      hit <- which(serves == id)
      if (!length(hit)) "none yet" else
        sframe_join_labels(vapply(hit, function(i) rq_label(plan[[i]], i), character(1)))
    }, character(1))
    trace <- data.frame(Objective = paste0(ids, ": ", texts), `Research questions` = unname(rqs),
                        stringsAsFactors = FALSE, check.names = FALSE)
  }
  # Measurement checks serve no objective by design and are not listed.
  unlinked <- which((!nzchar(serves) | is.na(serves)) & !startsWith(plan_labels, "Check"))
  list(
    problem = s$problem %||% NULL,
    problem_md = if (length(s$problem)) sframe_field_md(s$problem, keys),
    objectives = obj_tab,
    trace = trace,
    unlinked = if (length(unlinked) && length(objectives)) {
      sframe_join_labels(vapply(unlinked, function(i) rq_label(plan[[i]], i), character(1)))
    }
  )
}
