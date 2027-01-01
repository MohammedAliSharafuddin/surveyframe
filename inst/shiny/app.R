# inst/shiny/app.R
# SurveyStudio - build, edit, preview, and analyse surveyframe instruments.

`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}

tags <- shiny::tags
HTML <- shiny::HTML
fluidPage <- shiny::fluidPage
fluidRow <- shiny::fluidRow
column <- shiny::column
uiOutput <- shiny::uiOutput
renderUI <- shiny::renderUI
actionButton <- shiny::actionButton
checkboxInput <- shiny::checkboxInput
checkboxGroupInput <- shiny::checkboxGroupInput
dateInput <- shiny::dateInput
downloadButton <- shiny::downloadButton
downloadLink <- shiny::downloadLink
downloadHandler <- shiny::downloadHandler
fileInput <- shiny::fileInput
numericInput <- shiny::numericInput
observe <- shiny::observe
observeEvent <- shiny::observeEvent
invalidateLater <- shiny::invalidateLater
radioButtons <- shiny::radioButtons
reactive <- shiny::reactive
reactiveValues <- shiny::reactiveValues
req <- shiny::req
selectInput <- shiny::selectInput
showNotification <- shiny::showNotification
shinyApp <- shiny::shinyApp
tagList <- shiny::tagList
textAreaInput <- shiny::textAreaInput
textInput <- shiny::textInput
updateCheckboxGroupInput <- shiny::updateCheckboxGroupInput
updateSelectInput <- shiny::updateSelectInput
updateTextAreaInput <- shiny::updateTextAreaInput
updateTextInput <- shiny::updateTextInput
updateNumericInput <- shiny::updateNumericInput
selectizeInput <- shiny::selectizeInput
updateSelectizeInput <- shiny::updateSelectizeInput
plotOutput <- shiny::plotOutput
reactiveVal <- shiny::reactiveVal
actionLink <- shiny::actionLink
textOutput <- shiny::textOutput
renderText <- shiny::renderText
debounce <- shiny::debounce
isolate <- shiny::isolate
modalButton <- shiny::modalButton
modalDialog <- shiny::modalDialog
outputOptions <- shiny::outputOptions
removeModal <- shiny::removeModal
removeNotification <- shiny::removeNotification
showModal <- shiny::showModal
updateActionButton <- shiny::updateActionButton
updateCheckboxInput <- shiny::updateCheckboxInput
updateRadioButtons <- shiny::updateRadioButtons

builder_empty_state <- sframe_builder_empty_state
builder_state_from_instrument <- sframe_builder_state_from_instrument
builder_validate_draft <- sframe_builder_validate_draft

status_badge <- function(ok, label_ok = "Ready", label_no = "Pending") {
  if (ok) {
    tags$span(class = "badge badge-ok", label_ok)
  } else {
    tags$span(class = "badge badge-wait", label_no)
  }
}

trim_or_null <- function(x) {
  x <- trimws(x %||% "")
  if (nzchar(x)) x else NULL
}

parse_lines <- function(text) {
  if (is.null(text) || !nzchar(text)) {
    return(character(0))
  }
  values <- trimws(unlist(strsplit(text, "\n", fixed = TRUE), use.names = FALSE))
  values[nzchar(values)]
}

# Hypothesis helpers for the plan editor. Placeholders are examples only and
# are never saved. Only text the researcher wrote becomes a hypothesis.
studio_old_hypothesis_text <- c(
  null = "No effect or association is present.",
  alternative = "An effect or association is present."
)

studio_hypothesis_placeholder <- function(method, which = c("null", "alternative")) {
  which <- match.arg(which)
  ex <- if (grepl("^t_test", method %||% "")) {
    c(null = "The mean of [outcome] does not differ between [group A] and [group B].",
      alternative = "The mean of [outcome] differs between [group A] and [group B].")
  } else if (grepl("correlation", method %||% "")) {
    c(null = "[X] and [Y] are not correlated.",
      alternative = "[X] and [Y] are correlated.")
  } else if (grepl("^(anova|kruskal)", method %||% "")) {
    c(null = "The mean of [outcome] is the same in every [group].",
      alternative = "The mean of [outcome] differs in at least one [group].")
  } else if (grepl("chi", method %||% "")) {
    c(null = "[X] and [Y] are independent.",
      alternative = "[X] and [Y] are associated.")
  } else {
    c(null = "Write what you expect if there is no effect.",
      alternative = "Write what you expect if there is an effect.")
  }
  unname(ex[[which]])
}

studio_build_hypotheses <- function(null, alternative) {
  out <- list()
  n <- trim_or_null(null)
  a <- trim_or_null(alternative)
  if (!is.null(n)) out$null <- n
  if (!is.null(a)) out$alternative <- a
  if (length(out) > 0) out else NULL
}

studio_block_hypothesis <- function(block, which = c("null", "alternative")) {
  which <- match.arg(which)
  text <- trimws(as.character(block$hypotheses[[which]] %||% "")[1])
  if (is.na(text) || identical(text, studio_old_hypothesis_text[[which]])) "" else text
}
# The interpretation a saved block already holds. One identical to the
# decision rule came from the old single-box editor, so it counts as unwritten.
studio_saved_interpretation <- function(block) {
  text <- trimws(as.character(block$interpretation %||% "")[1])
  rule <- trimws(as.character(block$decision_rule %||% "")[1])
  if (is.na(text) || identical(text, rule)) "" else text
}
# end studio plan helpers

parse_csv <- function(text) {
  if (is.null(text) || !nzchar(trimws(text))) {
    return(character(0))
  }
  values <- trimws(unlist(strsplit(text, ",", fixed = TRUE), use.names = FALSE))
  values[nzchar(values)]
}

parse_choice_values <- function(text) {
  values <- parse_lines(text)
  if (length(values) == 0) {
    return(values)
  }
  utils::type.convert(values, as.is = TRUE)
}

parse_branch_value <- function(text, operator) {
  raw <- trimws(text %||% "")
  if (!nzchar(raw)) {
    return(NULL)
  }
  if (identical(operator, "%in%")) {
    values <- parse_csv(raw)
    if (length(values) == 0) {
      return(NULL)
    }
    return(utils::type.convert(values, as.is = TRUE))
  }
  utils::type.convert(raw, as.is = TRUE)
}

parse_check_values <- function(text) {
  values <- parse_csv(text %||% "")
  if (length(values) == 0) {
    return(NULL)
  }
  utils::type.convert(values, as.is = TRUE)
}

sframe_upload_ext <- function(upload) {
  tolower(tools::file_ext(upload$name %||% ""))
}

# What Open Questionnaire says when a chosen file does not open: it names the
# file the researcher chose, not the temporary copy shiny reads, and tells a
# file that is not an instrument (a .png, a .csv) from an instrument whose
# hash does not match, where both read "Integrity check failed" before.
studio_open_error_message <- function(e, upload) {
  name <- upload$name %||% "The chosen file"
  msg <- conditionMessage(e)
  if (!is.null(upload$datapath)) {
    for (p in unique(c(upload$datapath, normalizePath(upload$datapath, mustWork = FALSE),
                       sframe_show_path(upload$datapath)))) {
      msg <- gsub(p, name, msg, fixed = TRUE)
    }
  }
  ext <- tolower(tools::file_ext(name))
  not_instrument <- !identical(ext, "sframe") ||
    grepl("^(Unsupported file type|Upload a \\.sframe|Uploaded \\.sframe file must)", msg) ||
    grepl("parse error|lexical error|not valid JSON|premature EOF", msg, ignore.case = TRUE)
  if (not_instrument) {
    return(paste0(name, " is not a questionnaire file. Open a .sframe file, ",
                  "as SurveyBuilder, SurveyStudio or write_sframe() saves it."))
  }
  if (grepl("Integrity check failed", msg, fixed = TRUE)) {
    return(paste0("Integrity check failed for ", name, ". The file may have ",
                  "been modified after it was written."))
  }
  paste0(name, " could not be opened: ", msg)
}

sframe_validate_upload <- function(upload, extensions, max_size = 10 * 1024^2) {
  if (is.null(upload) || is.null(upload$datapath) || !file.exists(upload$datapath)) {
    stop("No file was uploaded. Select a .sframe file and try again.", call. = FALSE)
  }

  ext <- sframe_upload_ext(upload)
  if (!ext %in% extensions) {
    stop(
      paste0(
        "Unsupported file type '.", ext, "'. Expected: .",
        paste(extensions, collapse = ", ."), "."
      ),
      call. = FALSE
    )
  }

  size <- file.info(upload$datapath)$size
  if (is.na(size) || size <= 0 || size > max_size) {
    stop("Uploaded file is empty or too large.", call. = FALSE)
  }

  con <- file(upload$datapath, open = "rb")
  on.exit(close(con), add = TRUE)
  bytes <- readBin(con, what = "raw", n = min(size, 512))
  if (length(bytes) == 0 || any(bytes == as.raw(0))) {
    stop("Upload a .sframe or JSON text file.", call. = FALSE)
  }

  text_start <- sub("^\ufeff", "", rawToChar(bytes))
  if (identical(ext, "sframe") && !startsWith(trimws(text_start), "{")) {
    stop("Uploaded .sframe file must contain JSON.", call. = FALSE)
  }

  normalizePath(upload$datapath, mustWork = TRUE)
}

format_value <- function(x) {
  if (is.null(x) || length(x) == 0) {
    return("")
  }
  paste(as.character(x), collapse = ", ")
}

upsert_component <- function(components, component) {
  if (length(components) == 0) {
    return(list(component))
  }

  ids <- vapply(components, function(x) x$id, character(1))
  idx <- match(component$id, ids)
  if (is.na(idx)) {
    c(components, list(component))
  } else {
    components[[idx]] <- component
    components
  }
}

remove_component <- function(components, id) {
  if (length(components) == 0) {
    return(components)
  }
  Filter(function(component) !identical(component$id, id), components)
}

drop_item_from_builder <- function(builder, item_id) {
  # A scale lists a matrix by the columns of its rows, so those go too.
  gone <- c(item_id, sframe_matrix_row_columns(sframe_scale_entry_item(builder$items, item_id)))
  builder$items <- remove_component(builder$items, item_id)

  if (length(builder$scales) > 0) {
    builder$scales <- Filter(function(scale) length(scale$items) > 0, lapply(builder$scales, function(scale) {
      scale$items <- setdiff(scale$items %||% character(0), gone)
      scale$reverse_items <- intersect(scale$reverse_items %||% character(0), scale$items)
      scale
    }))
  }

  if (length(builder$branching) > 0) {
    builder$branching <- Filter(function(rule) {
      !identical(rule$item_id, item_id) && !identical(rule$depends_on, item_id)
    }, builder$branching)
  }

  if (length(builder$checks) > 0) {
    builder$checks <- Filter(function(check) !identical(check$item_id, item_id), builder$checks)
  }

  builder
}

optional_choices <- function(ids, none_label = "(None)") {
  choices <- stats::setNames(ids, ids)
  c(stats::setNames("", none_label), choices)
}

# A table that may be wider than its card scrolls sideways inside a region a
# keyboard can focus, with a name for assistive technology (WCAG 2.1.1). The
# table itself was the scroll box at 390 px, with nothing in it to focus.
# "Field (2018)" or "Smith & Jones (2020)" or "Lee et al. (2019)" for a
# CSL reference, as the References screen lists it.
studio_ref_short <- function(r) {
  who <- vapply(r$author %||% list(), function(a) a$family %||% a$literal %||% "", character(1))
  who <- if (length(who) > 2) paste(who[1], "et al.") else paste(who, collapse = " & ")
  year <- tryCatch(r$issued[["date-parts"]][[1]][[1]], error = function(e) NULL) %||%
    r$issued$literal %||% "n.d."
  paste0(if (nzchar(who)) who else "No author", " (", year, ")")
}

studio_scroll <- function(table, label) {
  tags$div(class = "sf-scroll", tabindex = "0", role = "region",
           `aria-label` = label, table)
}

table_card <- function(title, headers, rows, empty_label, wide = FALSE) {
  tags$div(class = "card",
    tags$div(class = "card-title", title),
    if (length(rows) == 0) {
      tags$p(class = "hint", empty_label)
    } else {
      studio_scroll(tags$table(class = if (wide) "sf-table sf-table-wide" else "sf-table",
        tags$thead(tags$tr(do.call(tagList, lapply(headers, tags$th)))),
        tags$tbody(rows)
      ), title)
    }
  )
}

# The Check screen's list of who was flagged and why, and what the plan's
# exclusion rule does with them. `apply` is the session's switch: Analyse and
# Report leave out the excluded respondents while it is on.
studio_exclusion_card <- function(qr, instrument, apply) {
  flags <- qr$flags
  has_rule <- isTRUE((qr$summary$n_excluded %||% 0L) > 0)
  has_quality_rq <- any(vapply(instrument$analysis_plan %||% list(), function(b)
    identical(tryCatch(sframe_analysis_method(b), error = function(e) ""), "quality"),
    logical(1)))
  rows <- if (!is.null(flags) && nrow(flags) > 0) lapply(seq_len(nrow(flags)), function(k) {
    tags$tr(tags$td(flags$respondent[k]), tags$td(flags$check[k]),
            tags$td(flags$reason[k]), tags$td(if (isTRUE(flags$excluded[k])) "Yes" else "No"))
  })
  n <- qr$summary$n_respondents
  n_ex <- qr$summary$n_excluded %||% 0L
  tags$div(class = "card",
    tags$div(class = "card-title", "Who was flagged, and why"),
    if (length(rows) == 0) tags$p(class = "hint", "No respondent was flagged.")
    else studio_scroll(tags$table(class = "sf-table sf-table-wide",
      tags$thead(tags$tr(tags$th("Respondent"), tags$th("Check"), tags$th("Reason"),
                         tags$th("Excluded by the plan"))),
      tags$tbody(rows)), "Who was flagged, and why"),
    if (has_rule) tagList(
      checkboxInput("apply_exclusions", "Apply the plan's exclusions",
                    value = !isFALSE(apply)),
      tags$p(class = "hint", if (!isFALSE(apply)) sprintf(
        "Analyse and Report leave out the %s marked Excluded and use the remaining %s. Untick to see the results with everyone, for this session only.",
        sframe_count_noun(n_ex, "respondent"), sframe_count_noun(n - n_ex, "respondent"))
        else sprintf("Analyse and Report use all %s. The plan's exclusions are switched off for this session.",
                     sframe_count_noun(n, "respondent"))))
    else if (length(rows) > 0) tags$p(class = "hint", if (has_quality_rq)
      "The plan excludes no one, so Analyse and Report use every respondent. To exclude flagged respondents, choose which flags exclude on the plan's data quality question, on the Plan screen."
      else "The plan has no data quality question, so Analyse and Report use every respondent. Add a Quality report research question on the Plan screen to set the cut-offs and which flags exclude.")
  )
}

# Explore's progress against the plan: the `n` responses received so far
# against the study's planned sample size, with a bar, and the stopping rule
# the preregistration declares. It reads study$sampling$planned_n and
# study$preregistration$stopping_rule, and says where to set either when
# it is missing. The count is every response, before exclusions and filters.
studio_stopping_card <- function(n, instrument) {
  study <- instrument$study %||% list()
  planned <- suppressWarnings(as.numeric(study$sampling$planned_n %||% NA_real_))[1]
  if (length(planned) == 0 || !is.finite(planned) || planned < 1) planned <- NA_real_
  rule <- trimws(paste(as.character(study$preregistration$stopping_rule %||% ""), collapse = " "))
  where <- "on the Design screen, in Survey settings under Study."

  progress <- if (is.na(planned)) {
    tagList(
      tags$p(class = "dash-progress-count", sprintf("%s so far.", sframe_count_noun(n, "response"))),
      tags$p(class = "hint", paste("No planned sample size is set. Set it", where)))
  } else {
    planned <- as.integer(round(planned))
    pct <- round(100 * n / planned)
    tagList(
      tags$p(class = "dash-progress-count",
        sprintf("%d of %d planned responses (%d%%)", n, planned, pct)),
      tags$div(class = "dash-progress", role = "progressbar",
        `aria-label` = "Responses against the planned sample size",
        `aria-valuemin` = "0", `aria-valuemax` = planned, `aria-valuenow` = min(n, planned),
        `aria-valuetext` = sprintf("%d of %d planned responses", n, planned),
        tags$div(class = "dash-progress-fill", style = sprintf("width: %d%%", min(pct, 100L)))),
      tags$p(class = "hint", paste0(
        if (n >= planned) "The planned sample size is reached. " else "",
        "The count holds every response received, before the plan's exclusions and the filters.")))
  }

  tags$div(class = "card", id = "dash_stopping",
    tags$div(class = "card-title", "Sample size and stopping rule"),
    progress,
    if (nzchar(rule)) tags$p(class = "dash-stopping-rule", paste0("Stopping rule: ", rule))
    else tags$p(class = "hint", paste("No stopping rule is declared. Declare it", where)))
}

analysis_role <- function(id, label, min = 1, max = 1, levels = "any") {
  list(id = id, label = label, min = min, max = max, levels = levels)
}

analysis_registry <- local({
  role <- analysis_role
  list(
    frequency = list(
      family = "descriptive", label = "Frequency table",
      roles = list(role("variable", "Variables", max = 99, levels = c("nominal", "ordinal", "likert"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "Counts, percentages, valid percentages, and missing values.",
      refs = character(0)
    ),
    descriptives = list(
      family = "descriptive", label = "Descriptives",
      roles = list(
        role("variables", "Variables", max = 99, levels = c("continuous", "scale", "ordinal", "likert")),
        role("split_by", "Split by", min = 0, max = 1, levels = c("nominal", "ordinal"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "N, valid N, missing N, mean, SD, median, IQR, range, skewness, kurtosis, SE, and CI.",
      refs = character(0)
    ),
    missing_data = list(
      family = "data_quality", label = "Missing values",
      roles = list(role("variables", "Variables", min = 0, max = 99, levels = "any")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "Item missingness, respondent missingness, missing patterns, and deletion summary.",
      refs = character(0)
    ),
    quality = list(
      family = "data_quality", label = "Quality report",
      roles = list(role("variables", "Variables", min = 0, max = 99, levels = "any")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "Attention checks, response quality flags, and quality summary.",
      refs = character(0)
    ),
    scale_descriptives = list(
      family = "descriptive", label = "Scale descriptives",
      roles = list(role("scales", "Scale scores", min = 0, max = 99, levels = "scale")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "Scale means, variability, missingness, and confidence intervals.",
      refs = character(0)
    ),
    crosstab = list(
      family = "categorical", label = "Cross-tab",
      roles = list(
        role("row", "Row variable", levels = c("nominal", "ordinal")),
        role("column", "Column variable", levels = c("nominal", "ordinal"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = TRUE,
      assumptions = "Expected cell counts",
      output = "Cross-tabulation with association measures when run.",
      refs = "field_2018"
    ),
    chi_square = list(
      family = "categorical", label = "Chi-square",
      roles = list(
        role("row", "Variable X", levels = c("nominal", "ordinal")),
        role("column", "Variable Y", levels = c("nominal", "ordinal"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Expected-count check",
      output = "Chi-square, p value, Cram\u00e9r's V or phi.",
      refs = c("field_2018", "cohen_1988")
    ),
    fisher_exact = list(
      family = "categorical", label = "Fisher's exact",
      roles = list(
        role("row", "Variable X", levels = c("nominal", "ordinal")),
        role("column", "Variable Y", levels = c("nominal", "ordinal"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Sparse-table handling",
      output = "Fisher's exact p value and odds ratio for 2 x 2 tables.",
      refs = "field_2018"
    ),
    mcnemar = list(
      family = "related_samples", label = "McNemar",
      roles = list(
        role("before", "Before or condition 1", levels = "nominal"),
        role("after", "After or condition 2", levels = "nominal")
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = FALSE,
      assumptions = "Paired binary categories",
      output = "McNemar chi-square and p value.",
      refs = "field_2018"
    ),
    cochran_q = list(
      family = "related_samples", label = "Cochran's Q",
      roles = list(role("measures", "Binary repeated measures", min = 2, max = 99, levels = "nominal")),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = FALSE,
      assumptions = "Related binary measures",
      output = "Cochran's Q and pairwise McNemar plan.",
      refs = "field_2018"
    ),
    mann_whitney = list(
      family = "group_comparison", label = "Mann-Whitney U",
      roles = list(
        role("group", "Grouping variable", levels = c("nominal", "ordinal")),
        role("outcome", "Outcome variable", levels = c("ordinal", "continuous", "scale", "likert"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Exactly two groups",
      output = "U statistic, p value, and rank-biserial effect size.",
      refs = c("mann_1947", "cohen_1988")
    ),
    t_test_ind = list(
      family = "group_comparison", label = "Independent t-test",
      roles = list(
        role("group", "Grouping variable", levels = "nominal"),
        role("outcome", "Outcome variable", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Normality", "Equal variance"),
      output = "t, df, p value, and Cohen's d.",
      refs = c("field_2018", "cohen_1988")
    ),
    t_test_pair = list(
      family = "related_samples", label = "Paired t-test",
      roles = list(
        role("before", "Measure 1", levels = c("continuous", "scale")),
        role("after", "Measure 2", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Normality of differences",
      output = "Paired t, df, p value, and dz.",
      refs = "field_2018"
    ),
    wilcoxon_pair = list(
      family = "related_samples", label = "Wilcoxon signed-rank",
      roles = list(
        role("before", "Measure 1", levels = c("ordinal", "continuous", "scale", "likert")),
        role("after", "Measure 2", levels = c("ordinal", "continuous", "scale", "likert"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Paired ordinal or continuous measures",
      output = "V, p value, and r effect size.",
      refs = "cohen_1988"
    ),
    kruskal_wallis = list(
      family = "group_comparison", label = "Kruskal-Wallis",
      roles = list(
        role("group", "Grouping variable", levels = c("nominal", "ordinal")),
        role("outcome", "Outcome variable", levels = c("ordinal", "continuous", "scale", "likert"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Independent groups",
      output = "H, p value, eta-squared, and pairwise plan.",
      refs = c("kruskal_1952", "cohen_1988")
    ),
    anova_one = list(
      family = "group_comparison", label = "One-way ANOVA",
      roles = list(
        role("group", "Grouping variable", levels = "nominal"),
        role("outcome", "Outcome variable", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Normality", "Homogeneity of variance"),
      output = "F, p value, eta-squared, and post-hoc plan.",
      refs = c("field_2018", "cohen_1988")
    ),
    anova_two = list(
      family = "group_comparison", label = "Two-way ANOVA",
      roles = list(
        role("factor1", "Factor 1", levels = "nominal"),
        role("factor2", "Factor 2", levels = "nominal"),
        role("outcome", "Outcome", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Interaction interpretation", "Homogeneity of variance"),
      output = "Main effects, interaction, and partial eta-squared.",
      refs = c("field_2018", "cohen_1988")
    ),
    ancova = list(
      family = "group_comparison", label = "ANCOVA",
      roles = list(
        role("group", "Group", levels = "nominal"),
        role("covariates", "Covariates", min = 1, max = 99, levels = c("continuous", "scale")),
        role("outcome", "Outcome", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Homogeneity of regression slopes",
      output = "Adjusted group effects and slope warning.",
      refs = "field_2018"
    ),
    repeated_anova = list(
      family = "related_samples", label = "Repeated-measures ANOVA",
      roles = list(role("measures", "Repeated measures", min = 2, max = 99, levels = c("continuous", "scale"))),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Within-subject design",
      output = "Within-subject ANOVA summary.",
      refs = "field_2018"
    ),
    friedman = list(
      family = "related_samples", label = "Friedman",
      roles = list(role("measures", "Repeated ordinal measures", min = 2, max = 99, levels = c("ordinal", "continuous", "scale", "likert"))),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = FALSE,
      assumptions = "Related measures",
      output = "Friedman chi-square and p value.",
      refs = "field_2018"
    ),
    correlation_pearson = list(
      family = "association", label = "Pearson correlation",
      roles = list(
        role("x", "Variable X", levels = c("continuous", "scale")),
        role("y", "Variable Y", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Linearity", "Bivariate normality"),
      output = "r, p value, and confidence interval where feasible.",
      refs = c("field_2018", "cohen_1988")
    ),
    correlation_spearman = list(
      family = "association", label = "Spearman correlation",
      roles = list(
        role("x", "Variable X", levels = c("ordinal", "continuous", "scale", "likert")),
        role("y", "Variable Y", levels = c("ordinal", "continuous", "scale", "likert"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Monotonic association",
      output = "rho and p value.",
      refs = c("spearman_1904", "cohen_1988")
    ),
    correlation_kendall = list(
      family = "association", label = "Kendall tau",
      roles = list(
        role("x", "Variable X", levels = c("ordinal", "likert")),
        role("y", "Variable Y", levels = c("ordinal", "likert"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Ordinal association",
      output = "tau and p value.",
      refs = "kendall_1938"
    ),
    partial_correlation = list(
      family = "association", label = "Partial correlation",
      roles = list(
        role("x", "Variable X", levels = c("continuous", "scale")),
        role("y", "Variable Y", levels = c("continuous", "scale")),
        role("controls", "Control variables", min = 1, max = 99, levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Linear control model",
      output = "Partial r and p value.",
      refs = "field_2018"
    ),
    regression_linear = list(
      family = "regression", label = "Linear regression",
      roles = list(
        role("dependent", "Dependent variable", levels = c("continuous", "scale")),
        role("predictors", "Predictors", min = 1, max = 99, levels = c("nominal", "ordinal", "continuous", "scale", "likert"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Residual normality", "VIF", "Cook distance"),
      output = "Model fit, coefficients, and assumptions.",
      refs = "field_2018"
    ),
    regression_logistic_binary = list(
      family = "regression", label = "Binary logistic",
      roles = list(
        role("dependent", "Binary outcome", levels = "nominal"),
        role("predictors", "Predictors", min = 1, max = 99, levels = c("nominal", "ordinal", "continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Sparse cells", "Separation warning"),
      output = "Odds ratios, pseudo R-squared, and classification table.",
      refs = "hosmer_2013"
    ),
    regression_logistic_ordinal = list(
      family = "regression", label = "Ordinal logistic",
      roles = list(
        role("dependent", "Ordinal outcome", levels = c("ordinal", "likert")),
        role("predictors", "Predictors", min = 1, max = 99, levels = c("nominal", "ordinal", "continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Ordered outcome",
      output = "MASS::polr model plan, odds ratios, and fit table.",
      refs = "hosmer_2013"
    ),
    regression_logistic_multinomial = list(
      family = "regression", label = "Multinomial logistic",
      roles = list(
        role("dependent", "Nominal outcome", levels = "nominal"),
        role("predictors", "Predictors", min = 1, max = 99, levels = c("nominal", "ordinal", "continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Reference category",
      output = "nnet::multinom plan, odds ratios, and classification table.",
      refs = "hosmer_2013"
    ),
    firth_logistic = list(
      family = "regression", label = "Firth penalised logistic",
      roles = list(
        role("dependent", "Binary outcome", levels = "nominal"),
        role("predictors", "Predictors", min = 1, max = 99, levels = c("nominal", "ordinal", "continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Small sample", "Separation warning"),
      output = "Penalised odds ratios with profile-likelihood confidence intervals. Requires the logistf package.",
      refs = c("firth_1993", "heinze_2002")
    ),
    mediation = list(
      family = "regression", label = "Mediation",
      roles = list(
        role("predictor", "Predictor", levels = c("continuous", "scale", "nominal")),
        role("mediator", "Mediator", levels = c("continuous", "scale")),
        role("outcome", "Outcome", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = c("Regression assumptions", "Bootstrap CI"),
      output = "Direct, indirect, total effects, and bootstrap CI.",
      refs = "macKinnon_2008"
    ),
    moderation = list(
      family = "regression", label = "Moderation",
      roles = list(
        role("predictor", "Predictor", levels = c("continuous", "scale")),
        role("moderator", "Moderator", levels = c("continuous", "scale")),
        role("outcome", "Outcome", levels = c("continuous", "scale"))
      ),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Interaction model",
      output = "Interaction coefficient and conditional effects.",
      refs = "aiken_1991"
    ),
    reliability_alpha = list(
      family = "measurement", label = "Reliability alpha",
      roles = list(role("items", "Scale items", min = 2, max = 99, levels = c("ordinal", "likert", "continuous"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "Alpha, item-total correlations, and alpha if deleted.",
      refs = "cronbach_1951"
    ),
    reliability_omega = list(
      family = "measurement", label = "Reliability omega",
      roles = list(role("items", "Scale items", min = 2, max = 99, levels = c("ordinal", "likert", "continuous"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "Omega estimate when the optional psych package is available.",
      refs = "cronbach_1951"
    ),
    item_diagnostics = list(
      family = "measurement", label = "Item diagnostics",
      roles = list(role("items", "Items", min = 1, max = 99, levels = c("ordinal", "likert", "continuous"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = character(0),
      output = "Item distributions, item-total correlations, and floor or ceiling checks.",
      refs = "field_2018"
    ),
    efa_readiness = list(
      family = "measurement", label = "EFA readiness",
      roles = list(role("items", "Items", min = 3, max = 99, levels = c("ordinal", "likert", "continuous"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("KMO", "Bartlett test"),
      output = "KMO, Bartlett, and parallel-analysis planning.",
      refs = "field_2018"
    ),
    efa_solution = list(
      family = "measurement", label = "EFA solution",
      roles = list(role("items", "Items", min = 3, max = 99, levels = c("ordinal", "likert", "continuous"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Factor retention", "Cross-loadings"),
      output = "Loadings, communalities, uniqueness, and cross-loading flags.",
      refs = "field_2018"
    ),
    cfa_lavaan_syntax = list(
      family = "model", label = "CFA lavaan syntax",
      roles = list(role("model", "Saved model", min = 0, max = 1, levels = "model")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = "Construct indicators",
      output = "lavaan measurement model syntax.",
      refs = "field_2018"
    ),
    sem_lavaan_syntax = list(
      family = "model", label = "CB-SEM lavaan syntax",
      roles = list(role("model", "Saved model", levels = "model")),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Measurement and structural paths",
      output = "lavaan measurement, structural, indirect, and total-effect syntax.",
      refs = "field_2018"
    ),
    seminr_syntax = list(
      family = "model", label = "PLS-SEM seminr syntax",
      roles = list(role("model", "Saved model", levels = "model")),
      show_alpha = TRUE, show_hypotheses = TRUE, show_effect_size = TRUE,
      assumptions = "Construct modes and bootstrapping",
      output = "seminr measurement, structural, bootstrap, reliability, AVE, and HTMT syntax.",
      refs = "field_2018"
    ),
    pca = list(
      family = "measurement", label = "Principal component analysis",
      roles = list(role("items", "Items", min = 3, max = 99, levels = c("ordinal", "likert", "continuous"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Suitability (KMO, Bartlett)", "Number of components by the declared rule"),
      output = "Eigenvalues, variance kept, retained components and loadings, with the KMO check.",
      refs = "horn_1965"
    ),
    efa = list(
      family = "measurement", label = "EFA with declared checks",
      roles = list(role("items", "Items", min = 3, max = 99, levels = c("ordinal", "likert", "continuous"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Suitability (KMO, Bartlett)", "Number of factors by the declared rule", "Loading and cross-loading thresholds"),
      output = "Pattern and structure matrices, communalities, factor correlations, and each loading against its threshold.",
      refs = "horn_1965"
    ),
    cfa_fit = list(
      family = "model", label = "CFA fitted",
      roles = list(role("model", "Saved model", levels = "model")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Estimator (MLR for Likert items, WLSMV when ordered)", "Fit cutoffs", "Loading, CR, AVE and HTMT thresholds"),
      output = "Global fit, loadings, composite reliability, AVE, HTMT and Fornell-Larcker, each against its threshold.",
      refs = c("hu_1999", "fornell_1981", "henseler_2015")
    ),
    sem_fit = list(
      family = "model", label = "CB-SEM fitted",
      roles = list(role("model", "Saved model", levels = "model")),
      show_alpha = FALSE, show_hypotheses = TRUE, show_effect_size = FALSE,
      assumptions = c("Measurement model checked first", "Fit cutoffs", "Bootstrap for indirect effects"),
      output = "The measurement checks, then paths, R squared, indirect effects with bootstrap intervals and global fit.",
      refs = c("hu_1999", "fornell_1981", "henseler_2015")
    ),
    pls_sem_fit = list(
      family = "model", label = "PLS-SEM fitted",
      roles = list(role("model", "Saved model", levels = "model")),
      show_alpha = FALSE, show_hypotheses = TRUE, show_effect_size = FALSE,
      assumptions = c("Measurement mode per construct", "Bootstrap", "No global fit test"),
      output = "Loadings or weights by mode, reliability, HTMT, VIF, paths with bootstrap intervals, R squared, f squared and PLSpredict.",
      refs = "henseler_2015"
    ),
    invariance = list(
      family = "model", label = "Measurement invariance",
      roles = list(role("model", "Saved model", levels = "model"), role("group", "Grouping variable", levels = c("nominal", "binary", "ordinal"))),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("At least 2 groups", "A drop in CFI of no more than .01 per level"),
      output = "Configural, metric and scalar fit, and each level against the one before.",
      refs = "cheung_2002"
    ),
    cmv = list(
      family = "model", label = "Common method variance",
      roles = list(role("model", "Saved model", levels = "model")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("First factor share under .50", "Full collinearity VIF under 3.3"),
      output = "The share of the first unrotated component and the full collinearity VIF of each construct.",
      refs = "kock_2015"
    ),
    topsis = list(
      family = "decision", label = "TOPSIS",
      roles = list(
        role("performance_items", "Performance matrix items (one per criterion)", min = 1, max = 99, levels = "matrix"),
        role("weights_item", "Weights item", levels = c("pairwise_saaty", "criteria_weight"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Weights sum to 1 (renormalised if not)", "Criteria labelled benefit or cost"),
      output = "Ranking table (alternative, score, rank) by closeness to the ideal solution.",
      refs = "hwang_1981"
    ),
    vikor = list(
      family = "decision", label = "VIKOR",
      roles = list(
        role("performance_items", "Performance matrix items (one per criterion)", min = 1, max = 99, levels = "matrix"),
        role("weights_item", "Weights item", levels = c("pairwise_saaty", "criteria_weight"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Weights sum to 1 (renormalised if not)", "Criteria labelled benefit or cost"),
      output = "Compromise ranking (S, R, Q) with acceptable-advantage and acceptable-stability checks.",
      refs = character(0)
    ),
    moora = list(
      family = "decision", label = "MOORA",
      roles = list(
        role("performance_items", "Performance matrix items (one per criterion)", min = 1, max = 99, levels = "matrix"),
        role("weights_item", "Weights item", levels = c("pairwise_saaty", "criteria_weight"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Weights sum to 1 (renormalised if not)", "Criteria labelled benefit or cost"),
      output = "Ranking table (alternative, score, rank) by the ratio system.",
      refs = character(0)
    ),
    smart = list(
      family = "decision", label = "SMART",
      roles = list(
        role("performance_items", "Performance matrix items (one per criterion)", min = 1, max = 99, levels = "matrix"),
        role("weights_item", "Weights item", levels = c("pairwise_saaty", "criteria_weight"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Weights sum to 1 (renormalised if not)", "Criteria labelled benefit or cost"),
      output = "Ranking table (alternative, score, rank) by normalised weighted value.",
      refs = character(0)
    ),
    waspas = list(
      family = "decision", label = "WASPAS",
      roles = list(
        role("performance_items", "Performance matrix items (one per criterion)", min = 1, max = 99, levels = "matrix"),
        role("weights_item", "Weights item", levels = c("pairwise_saaty", "criteria_weight"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Weights sum to 1 (renormalised if not)", "Criteria labelled benefit or cost"),
      output = "Ranking table (alternative, score, rank) by the WSM/WPM blend.",
      refs = character(0)
    ),
    promethee = list(
      family = "decision", label = "PROMETHEE II",
      roles = list(
        role("performance_items", "Performance matrix items (one per criterion)", min = 1, max = 99, levels = "matrix"),
        role("weights_item", "Weights item", levels = c("pairwise_saaty", "criteria_weight"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Weights sum to 1 (renormalised if not)", "Criteria labelled benefit or cost"),
      output = "Ranking table (alternative, score, rank) by net preference flow.",
      refs = character(0)
    ),
    electre = list(
      family = "decision", label = "ELECTRE I",
      roles = list(
        role("performance_items", "Performance matrix items (one per criterion)", min = 1, max = 99, levels = "matrix"),
        role("weights_item", "Weights item", levels = c("pairwise_saaty", "criteria_weight"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Weights sum to 1 (renormalised if not)", "Criteria labelled benefit or cost"),
      output = "Outranking relation and best-effort ranking (ELECTRE I does not always produce a total order).",
      refs = character(0)
    ),
    ahp = list(
      family = "decision", label = "AHP",
      roles = list(role("pairwise", "Pairwise comparison item", levels = "pairwise_saaty")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Reciprocal pairwise matrix", "Consistency ratio below 0.10 recommended"),
      output = "Criterion weights and consistency ratio.",
      refs = c("saaty_1980", "saaty_1987")
    ),
    anp = list(
      family = "decision", label = "ANP",
      roles = list(role("pairwise", "Pairwise comparison item", levels = "pairwise_saaty")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = c("Reciprocal pairwise matrix", "Supermatrix must converge"),
      output = "Limiting priority weights from the supermatrix.",
      refs = character(0)
    ),
    dematel = list(
      family = "decision", label = "DEMATEL",
      roles = list(role("pairwise", "Influence comparison item", levels = "pairwise_influence")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      assumptions = "Directed 0-4 influence matrix",
      output = "Cause-effect table (prominence, relation, cause or effect group) and influence map.",
      refs = character(0)
    ),
    term_freq = list(
      family = "text", label = "Term frequency",
      roles = list(
        role("item", "Text item", levels = "text"),
        role("group", "Group by", min = 0, max = 1, levels = c("nominal", "ordinal"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_wordcloud = TRUE, show_top_n = TRUE, default_top_n = 30L,
      assumptions = "At least 10 usable responses",
      output = "Top terms by frequency, optionally split by a group variable, and a bar chart or word cloud.",
      refs = character(0)
    ),
    co_occurrence = list(
      family = "text", label = "Co-occurrence",
      roles = list(role("item", "Text item", levels = "text")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_top_n = TRUE, default_top_n = 20L,
      assumptions = c("At least 10 usable responses", "At least 1 co-occurring term pair"),
      output = "Pairwise within-response co-occurrence counts on the top terms, and a heatmap.",
      refs = character(0)
    ),
    ngram_freq = list(
      family = "text", label = "N-gram frequency",
      roles = list(role("item", "Text item", levels = "text")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_ngram_n = TRUE, show_top_n = TRUE, default_top_n = 30L,
      assumptions = "At least 10 usable responses",
      output = "Top bigrams or trigrams by frequency, and a bar chart.",
      refs = character(0)
    ),
    term_context = list(
      family = "text", label = "Keyword in context",
      roles = list(role("item", "Text item", levels = "text")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_term = TRUE,
      assumptions = c("At least 10 usable responses"),
      output = "A keyword-in-context concordance table (before/match/after) for a chosen term.",
      refs = character(0)
    ),
    co_occurrence_network = list(
      family = "text", label = "Co-occurrence network",
      roles = list(role("item", "Text item", levels = "text")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_top_n = TRUE, default_top_n = 20L, show_seed = TRUE,
      assumptions = c("At least 10 usable responses",
                      "At least 5 distinct terms with 1 co-occurrence edge",
                      "Requires the optional igraph package"),
      output = "A Louvain-clustered, force-directed term co-occurrence network (node table plus edge list).",
      refs = c("blondel_2008", "fruchterman_1991")
    ),
    tidy_sentiment = list(
      family = "text", label = "Sentiment",
      roles = list(
        role("item", "Text item", levels = "text"),
        role("group", "Group by", min = 0, max = 1, levels = c("nominal", "ordinal"))
      ),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_wordcloud = TRUE,
      assumptions = c("At least 10 usable responses", "Requires the optional tidytext package"),
      output = paste("Positive/negative sentiment counts and proportion positive (bing lexicon),",
                     "optionally split by a group variable, and a diverging bar chart or a",
                     "positive/negative comparison cloud (options$wordcloud = TRUE)."),
      refs = character(0)
    ),
    quanteda_dfm = list(
      family = "text", label = "Document-feature matrix",
      roles = list(role("item", "Text item", levels = "text")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_top_n = TRUE, default_top_n = 30L,
      assumptions = c("At least 10 usable responses", "Requires the optional quanteda package"),
      output = "Document-feature matrix summary: feature count, sparsity, and top features.",
      refs = character(0)
    ),
    topic_model_lda = list(
      family = "text", label = "Topic model (LDA)",
      roles = list(role("item", "Text item", levels = "text")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_k = TRUE, default_k = 4L, show_seed = TRUE,
      assumptions = c("At least 10 usable responses", "Enough documents to support k topics",
                      "Requires the optional tidytext and topicmodels packages"),
      output = "Top terms per topic (LDA, Gibbs-free VEM) as a ranked table, and a faceted bar chart.",
      refs = character(0)
    ),
    stm_topics = list(
      family = "text", label = "Topic model (STM)",
      roles = list(role("item", "Text item", levels = "text")),
      show_alpha = FALSE, show_hypotheses = FALSE, show_effect_size = FALSE,
      show_k = TRUE, default_k = 3L, show_seed = TRUE,
      assumptions = c("At least 10 usable responses", "Enough documents to support k topics",
                      "Requires the optional stm and tidytext packages"),
      output = "Top terms per topic (structural topic model) as a ranked table, and a faceted bar chart.",
      refs = character(0)
    )
  )
})

analysis_method_choices <- function() {
  stats::setNames(names(analysis_registry), vapply(analysis_registry, function(x) x$label, character(1)))
}

studio_level_meta <- function(item = NULL, scale = NULL, ordered = FALSE) {
  if (!is.null(scale)) {
    return(list(level = "scale", code = "SCL", type = "scale score"))
  }
  type <- item$type %||% "text"
  if (identical(type, "likert")) {
    return(list(level = "likert", code = "LIK", type = type))
  }
  # A single-choice item on a set declared ordered is ordinal (0.4.3).
  if (identical(type, "single_choice") && isTRUE(ordered)) {
    return(list(level = "ordinal", code = "ORD", type = type))
  }
  if (type %in% c("single_choice", "multiple_choice")) {
    return(list(level = "nominal", code = "NOM", type = type))
  }
  if (identical(type, "ranking")) {
    return(list(level = "ordinal", code = "ORD", type = type))
  }
  if (type %in% c("numeric", "slider", "rating")) {
    return(list(level = "continuous", code = "CON", type = type))
  }
  if (type %in% c("text", "textarea")) {
    return(list(level = "text", code = "TXT", type = type))
  }
  # Decision-family items. The 2 comparison scales get separate levels because
  # they are not interchangeable: AHP and ANP read reciprocal Saaty importance,
  # DEMATEL reads a directed 0-4 influence matrix, and a weights source must
  # express importance rather than influence. The builder's varLevel() and
  # validate_sframe() enforce the same split.
  if (identical(type, "pairwise_comparison")) {
    influence <- identical(item$comparison_scale %||% "saaty", "influence")
    return(list(
      level = if (influence) "pairwise_influence" else "pairwise_saaty",
      code  = "PWC",
      type  = if (influence) "influence matrix" else "pairwise comparison"
    ))
  }
  if (identical(type, "criteria_weight")) {
    return(list(level = "criteria_weight", code = "WGT", type = "criteria weights"))
  }
  # A matrix item is how the rated performance matrix gets collected: one
  # matrix item per criterion, rows are the alternatives. That is what the 7
  # ranking methods read through their performance_items role, which declares
  # levels = "matrix". Without this branch a matrix item fell through to
  # "identifier", so nothing ever carried the level the role wanted and the
  # dropdown was empty for all 7 methods, leaving the whole rated-matrix path
  # unwirable here. Same failure shape as the decision item types before A6.
  if (identical(type, "matrix")) {
    return(list(level = "matrix", code = "MTX", type = type))
  }
  list(level = "identifier", code = "ID", type = type)
}

studio_variable_catalog <- function(instrument) {
  if (is.null(instrument)) {
    return(list())
  }
  # Display-only items are not response variables and must not appear as
  # analysis variables or role choices.
  question_items <- Filter(
    function(item) !(item$type %in% c("section_break", "text_block")),
    instrument$items %||% list()
  )
  item_rows <- lapply(question_items, function(item) {
    meta <- studio_level_meta(item = item,
                              ordered = sframe_choice_set_ordered(instrument, item$choice_set))
    scale_membership <- item$scale_id %||% ""
    if (!nzchar(scale_membership) && length(instrument$scales %||% list()) > 0) {
      hits <- vapply(instrument$scales, function(scale) item$id %in% (scale$items %||% character(0)), logical(1))
      scale_membership <- paste(vapply(instrument$scales[hits], function(scale) scale$id, character(1)), collapse = ", ")
    }
    list(
      id = item$id,
      label = item$label %||% item$id,
      kind = "item",
      level = meta$level,
      code = meta$code,
      type = meta$type,
      choice_set = item$choice_set %||% "",
      scale = scale_membership,
      required = isTRUE(item$required)
    )
  })
  scale_rows <- lapply(instrument$scales %||% list(), function(scale) {
    meta <- studio_level_meta(scale = scale)
    list(
      id = scale$id,
      label = scale$label %||% scale$id,
      kind = "scale",
      level = meta$level,
      code = meta$code,
      type = meta$type,
      choice_set = "",
      scale = scale$id,
      required = FALSE
    )
  })
  c(item_rows, scale_rows)
}

studio_role_choices <- function(role, catalog, models) {
  if ("model" %in% (role$levels %||% character(0))) {
    ids <- vapply(models %||% list(), function(model) model$id %||% "", character(1))
    labels <- vapply(models %||% list(), function(model) {
      paste0(model$id %||% "", " (", model$type %||% "model", ")")
    }, character(1))
    return(stats::setNames(ids[nzchar(ids)], labels[nzchar(ids)]))
  }
  keep <- vapply(catalog, function(v) {
    "any" %in% role$levels || v$level %in% role$levels || v$kind %in% role$levels
  }, logical(1))
  vars <- catalog[keep]
  ids <- vapply(vars, function(v) v$id, character(1))
  # A variable reads by its label, with its id in brackets, as the
  # registration and the plan print it.
  labels <- vapply(vars, function(v) {
    lab <- trimws(substr(v$label %||% "", 1, 48))
    if (nzchar(lab) && !identical(lab, v$id)) paste0(lab, " (", v$id, ")") else v$id
  }, character(1))
  stats::setNames(ids, labels)
}

studio_flatten_roles <- function(roles) {
  vals <- unlist(roles, use.names = FALSE)
  unique(vals[nzchar(vals)])
}

studio_validate_plan_roles <- function(method, roles) {
  reg <- analysis_registry[[method]] %||% list(roles = list())
  messages <- character(0)
  for (role in reg$roles %||% list()) {
    vals <- roles[[role$id]] %||% character(0)
    vals <- vals[nzchar(vals)]
    n <- length(vals)
    if (n < role$min) {
      messages <- c(messages, paste0("Select ", role$min, " ", tolower(role$label), "."))
    }
    if (!is.null(role$max) && n > role$max) {
      messages <- c(messages, paste0(role$label, " allows at most ", sframe_count_noun(role$max, "selection"), "."))
    }
  }
  guidance <- switch(
    method,
    frequency = "Select one variable for the frequency table.",
    mann_whitney = "Mann-Whitney U requires one grouping variable and one ordinal or continuous outcome.",
    chi_square = "Chi-square requires categorical variables.",
    fisher_exact = "Fisher's exact test is intended for sparse categorical tables.",
    correlation_pearson = "Pearson correlation requires continuous or scale-score variables.",
    correlation_spearman = "Spearman is safer for ordinal or Likert variables.",
    correlation_kendall = "Kendall's tau is safer for ordinal or Likert variables.",
    regression_linear = "Regression requires one dependent variable and at least one predictor.",
    reliability_alpha = "Reliability requires at least two items in a scale.",
    efa_readiness = "EFA readiness usually requires at least three indicators.",
    efa_solution = "EFA solution usually requires at least three indicators.",
    cfa_lavaan_syntax = "CFA requires a saved model or construct plan. Justify any construct with fewer than three indicators.",
    sem_lavaan_syntax = "CB-SEM requires a saved model with measurement and structural paths.",
    seminr_syntax = "PLS-SEM requires at least one construct and one structural path.",
    pca = "Principal component analysis needs at least three items.",
    efa = "Exploratory factor analysis needs at least three items.",
    cfa_fit = "A fitted CFA needs a saved CFA or CB-SEM model. Each construct needs 3 or more indicators to be identified on its own.",
    sem_fit = "A fitted CB-SEM needs a saved CB-SEM model with at least one structural path.",
    pls_sem_fit = "A fitted PLS-SEM needs a saved PLS-SEM model with at least one structural path.",
    invariance = "Measurement invariance needs a saved CFA or CB-SEM model and a grouping variable with at least 2 groups.",
    cmv = "Common method variance checks need a saved model with at least 2 constructs.",
    topsis = ,
    vikor = ,
    moora = ,
    smart = ,
    waspas = ,
    promethee = ,
    electre = "Needs a performance matrix (either supplied directly or one matrix item per criterion) and a weights item or supplied weights.",
    ahp = ,
    anp = "Needs a pairwise comparison item (Saaty 1-9 scale) or a supplied reciprocal matrix.",
    dematel = "Needs a pairwise comparison item using the influence (0-4) scale, or a supplied directed matrix.",
    "Review compatibility before saving."
  )
  list(valid = length(messages) == 0, messages = messages, guidance = guidance)
}

studio_next_plan_id <- function(plan) {
  paste0("RQ", length(plan %||% list()) + 1L)
}

# Deterministic Shiny input id for a plan block's Export-screen
# interpretation field. The queue index keeps ids unique even when two
# sanitised block ids collide.
studio_interp_input_id <- function(i, block_id, key = "") {
  # The questionnaire's lasting key in the id, so another questionnaire's
  # boxes never pass their text on to this one's.
  paste0("rpt_interp_", i, "_", studio_safe_id(block_id, prefix = "rq"),
         if (nzchar(key)) paste0("_", key))
}

# The lines of text above and below a chart's plot.
studio_plot_lines <- function(gg) {
  labs <- sframe_plot_labs(gg)
  sum(vapply(labs[intersect(c("title", "subtitle", "caption", "x"), names(labs))], function(v)
    if (is.character(v) && length(v) == 1L && !is.na(v)) lengths(strsplit(v, "\n", fixed = TRUE)) else 0L, integer(1)))
}

# A chart fitted to a page, fitted again to a narrower width in inches.
studio_refit_plot <- function(gg, width, height) {
  if (!inherits(gg, "ggplot")) return(gg)
  labs <- sframe_plot_labs(gg)
  labs <- labs[intersect(c("title", "subtitle", "caption", "x", "y"), names(labs))]
  labs <- Filter(function(v) is.character(v) && length(v) == 1L && !is.na(v) && grepl("\n", v, fixed = TRUE), labs)
  labs <- lapply(labs, function(v) gsub("\n", " ", v, fixed = TRUE))
  if (length(labs)) gg <- gg + do.call(ggplot2::labs, labs)
  sframe_fit_plot(gg, width, height)
}

# Embed a ggplot as a base64 PNG tag so result cards can carry their charts
# inside renderUI without registering one dynamic plot output per research
# question. Same sizing as the report's HTML fallback.
# Drawn at `width` inches, the width of the pane it sits in, so a chart is
# laid out again for a narrow window rather than shrunk, at 150 dpi.
studio_ggplot_img <- function(gg, alt = "result chart", width = NULL) {
  if (is.null(gg) || !requireNamespace("ggplot2", quietly = TRUE)) {
    return(NULL)
  }
  # The size from what the chart draws (sframe_plot_size()), so many
  # categories widen it and many horizontal bars lengthen it.
  sz <- sframe_plot_size(gg)
  # The column the chart sits in caps its width. Its height stays as the
  # data asks, so a long list of horizontal bars keeps room for each bar.
  height <- sz[["height"]]
  width <- if (is.null(width)) sz[["width"]] else min(width, sz[["width"]])
  # A chart's text is wrapped for a 6.5 inch page. Drawn narrower, on a
  # phone, it is wrapped again for that width, or its title, result line and
  # axis title run off the right edge. The breaks made for the page go first.
  if (width < 6.5) {
    before <- studio_plot_lines(gg)
    gg <- studio_refit_plot(gg, width, height)
    # The lines the text gained add height, so the plot itself keeps its own.
    height <- min(12, height + 0.2 * max(0, studio_plot_lines(gg) - before))
  }
  tmp <- tempfile(fileext = ".png")
  ok <- tryCatch({
    ggplot2::ggsave(tmp, gg, width = width, height = height, dpi = 150, bg = "white")
    TRUE
  }, error = function(e) FALSE)
  if (!isTRUE(ok) || !file.exists(tmp)) {
    return(NULL)
  }
  raw <- readBin(tmp, "raw", file.info(tmp)$size)
  unlink(tmp)
  # Drawn at 150 dpi for sharpness, shown at its size in inches (96 px
  # each), so a 7.2-inch chart is 690 px wide and never fills a wide screen.
  tags$img(alt = alt, class = "sf-chart",
           style = sprintf("width:%dpx;max-width:100%%;height:auto", round(width * 96)),
           src = paste0("data:image/png;base64,", openssl::base64_encode(raw)))
}

# Render a result's $table data frame as the same APA-styled table used
# elsewhere in the studio, so the results canvas shows the actual numbers
# instead of just the prose APA string.
studio_result_table_tag <- function(tbl, label = "Result table") {
  if (!is.data.frame(tbl) || nrow(tbl) == 0) {
    return(NULL)
  }
  # A Code column of words (first_time) is an internal id; the report drops
  # it, and so does Studio.
  # Named rows, as a cross-tab's, become its first column there too.
  tbl <- sframe_report_result_table(tbl)
  # The cells and headings as both report engines print them (APA 7): p as
  # .032 or <.001, a bounded value such as r without its leading zero, other
  # numbers to 2 decimals, and the headings' symbols in italics.
  tbl <- sframe_apa_cells(tbl)
  # The 1 HTML renderer every report engine shares, so Studio shows the same
  # headings, spanning groups, indented rows and marks as the report. The
  # notes sit under the table in studio_table_block().
  spec <- attr(tbl, "sframe_table_spec")
  spec$note <- NULL
  spec$notes <- NULL
  attr(tbl, "sframe_table_spec") <- spec
  html <- sframe_tbl_html(tbl, class = "sf-table sf-result-table")
  # A result table keeps its natural width, as an APA table does, and does
  # not stretch across a wide screen.
  studio_scroll(HTML(html), label)
}

# The note under a result's main table.
studio_result_note <- function(result) {
  note <- sframe_result_table_note(result)
  # A fitted model keeps its notes (the estimator, the PLS modes, a bootstrap
  # that could not run) on its main table, where the reports print them.
  # Studio drops a table's own notes to place them here, so they are added.
  if (!is.null(result$family)) {
    general <- attr(result$table, "sframe_format")$notes$general
    general <- general[!is.na(general) & nzchar(general)]
    note <- paste(c(if (nzchar(note)) note, general), collapse = " ")
  }
  note
}

# A result's table, then the table the report sets beside it, such as a
# cross-tab's counts with the declared row percentages, under its caption,
# as both report engines show it.
studio_result_tables <- function(result, label) {
  sups <- tryCatch(sframe_result_supplements(result), error = function(e) list())
  # Each table and its note sit in 1 block as wide as the table, so the note
  # wraps at the table's edge, as an APA table note does, and not at the
  # card's.
  tagList(
    studio_table_block(studio_result_table_tag(result$table, label),
                       note = studio_result_note(result)),
    lapply(sups, function(sup) studio_table_block(studio_result_table_tag(sup$table, paste(label, sup$caption %||% "")),
                                                  caption = sup$caption, note = sup$note)),
    studio_about_method(result),
    studio_steps_panel(result, label)
  )
}

# An MCDA result's "About this method" line: the method explained in a
# tooltip, and its page on surveyframe.org. The report cites the page in its
# place. NULL for any other result.
studio_about_method <- function(result) {
  about <- sframe_decision_about(result$test)
  url <- result$docs_url %||% sframe_decision_method_url(result$test)
  if (!nzchar(about) || is.na(url)) return(NULL)
  tags$p(class = "hint sf-about-method",
         tags$span(class = "sf-about-tip", title = about, tabindex = "0",
                   `aria-label` = paste("About this method.", about),
                   "About this method"),
         " ",
         tags$a(href = url, target = "_blank", rel = "noopener", "Method page"))
}

# Each panel's tabs need ids no other panel on the page shares.
studio_steps_ids <- new.env(parent = emptyenv())
studio_steps_ids$n <- 0L

# An MCDA result's calculation steps: a closed panel with 1 tab per step,
# each its table and its 1-line note, and the steps as 1 long CSV (step,
# row, column and value) to download. NULL for a result with no steps.
studio_steps_panel <- function(result, label) {
  steps <- result$steps
  if (!is.list(steps) || !length(steps)) return(NULL)
  studio_steps_ids$n <- studio_steps_ids$n + 1L
  base <- sprintf("sf-steps-%d", studio_steps_ids$n)
  ids <- sprintf("%s-%d", base, seq_along(steps))
  tabs <- tags$ul(class = "nav nav-tabs sf-steps-tabs", role = "tablist",
    lapply(seq_along(steps), function(k) {
      tags$li(class = if (k == 1) "active", role = "presentation",
              tags$a(href = paste0("#", ids[k]), `data-toggle` = "tab", role = "tab",
                     `aria-controls` = ids[k], steps[[k]]$title))
    }))
  panes <- tags$div(class = "tab-content sf-steps-content",
    lapply(seq_along(steps), function(k) {
      s <- steps[[k]]
      tags$div(class = paste("tab-pane", if (k == 1) "active"), id = ids[k], role = "tabpanel",
               studio_table_block(studio_result_table_tag(sframe_step_display(s$table),
                                                          paste(label, s$title)),
                                  note = s$note %||% ""))
    }))
  long <- sframe_decision_steps_long(steps)
  con <- textConnection("csv_lines", "w", local = TRUE)
  utils::write.csv(long, con, row.names = FALSE)
  close(con)
  csv <- paste(csv_lines, collapse = "\n")
  file <- paste0(gsub("[^A-Za-z0-9]+", "_", sub(" result table$", "", label)), "_steps.csv")
  tags$details(class = "result-canvas-block sf-steps-panel",
    tags$summary("Calculation steps"),
    tabs, panes,
    tags$a(class = "btn btn-default btn-sm sf-steps-csv", download = file,
           href = paste0("data:text/csv;charset=utf-8,", utils::URLencode(csv, reserved = TRUE)),
           "Download steps (.csv)"))
}

# The method a result was planned with, in the words of the Plan cards. A
# result that switched to its pre-declared alternative keeps the planned
# result in `planned`.
studio_planned_method_words <- function(result) {
  planned <- result$planned %||% result
  method <- result$assumption_switch$planned %||% result$test %||% result$method %||% ""
  sframe_block_method_words(list(method = method,
                                 options = list(var_equal = isTRUE(planned$var_equal))))
}

# The assumption checks a result ran, 1 row each: what was checked, where,
# its statistic, p and verdict. The rows come from `result$assumptions`
# (R/assumption_checks.R), with equal variances as the planned test treats
# them: Welch's t test does not assume them, and a one-way ANOVA tests them
# with Brown-Forsythe's test. NULL for a result without checks.
studio_assumption_block <- function(result) {
  chk <- result$assumptions
  if (!is.list(chk) || !is.data.frame(chk$checks) || nrow(chk$checks) == 0) return(NULL)
  planned <- result$planned %||% result
  method <- result$assumption_switch$planned %||% result$test %||% ""
  checks <- chk$checks
  names_shown <- c(normality = "Normality (Shapiro-Wilk)", n30 = "n of 30 or more",
                   outliers = "No outliers", expected = "Expected counts of 5 or more",
                   epv = "10 events per predictor",
                   vif = "Variance inflation (VIF)", cooks = "Cook's distance")
  # Normality kept with Shapiro-Wilk's p under .05 is never called met.
  mild <- checks$check == "normality" & checks$where %in% (chk$mild %||% character(0))
  verdict <- ifelse(is.na(checks$met), "Not tested",
             ifelse(mild, "Mild departure", ifelse(checks$met, "Met", "Not met")))
  rows <- data.frame(
    check = unname(ifelse(checks$check %in% names(names_shown), names_shown[checks$check], checks$check)),
    where = checks$where,
    statistic = ifelse(is.na(checks$statistic), "", checks$statistic),
    p = ifelse(is.na(checks$p), "", sub("^= ", "", checks$p)),
    verdict = verdict, stringsAsFactors = FALSE)
  if (identical(method, "t_test_ind")) {
    rows <- rbind(rows, data.frame(check = "Equal variances", where = "the groups", statistic = "",
      p = "", verdict = if (isTRUE(planned$var_equal)) "Assumed, as the plan declares"
                        else "Not needed for Welch's t test", stringsAsFactors = FALSE))
  }
  bf <- planned$brown_forsythe
  if (identical(method, "anova_one") && is.list(bf) && length(bf$p) && !is.na(bf$p)) {
    rows <- rbind(rows, data.frame(check = "Equal variances (Brown-Forsythe)", where = "the groups",
      statistic = sprintf("F(%d, %d) = %.2f", as.integer(bf$df1), as.integer(bf$df2), bf$F),
      p = sub("^= ", "", sframe_p_string(bf$p)),
      verdict = if (bf$p < 0.05) "Not met" else "Met", stringsAsFactors = FALSE))
  }
  # A question's wording keeps a readable width on a phone, as in the tables
  # sframe_tbl_html() draws.
  where_class <- if (any(nchar(rows$where) > 24L)) "sf-text"
  body <- lapply(seq_len(nrow(rows)), function(k) tags$tr(
    tags$td(rows$check[k]), tags$td(class = where_class, rows$where[k]),
    tags$td(HTML(sframe_apa_html(rows$statistic[k]))),
    tags$td(class = "num", rows$p[k]), tags$td(rows$verdict[k])))
  alt <- result$options[["if_assumptions_fail"]]
  tags$div(class = "sf-checks",
    tags$div(class = "sf-checks-title", "Assumption checks"),
    studio_scroll(tags$table(class = "sf-table sf-result-table",
      tags$thead(tags$tr(tags$th("Check"), tags$th("Checked in"), tags$th("Statistic"),
                         tags$th(class = "num", tags$em("p")), tags$th("Verdict"))),
      tags$tbody(body)), "Assumption checks"),
    # A linear regression's note gives the VIF and Cook's distance values.
    if (identical(method, "regression_linear")) studio_assumption_note(result),
    if (is.null(result$assumption_switch) && is.character(alt) && length(alt) == 1 && nzchar(alt))
      tags$p(class = "hint", sprintf(
        "The pre-declared alternative, %s, was not needed because the checks are met.",
        sframe_method_label(alt))))
}

# A result that switched to its pre-declared alternative: why, then the
# reported and the planned results side by side. NULL without a switch.
studio_switch_block <- function(result) {
  sw <- result$assumption_switch
  if (!is.list(sw) || is.null(sw$reported)) return(NULL)
  planned_words <- studio_planned_method_words(result)
  side <- function(label, apa) tags$div(class = "sf-switch-side",
    tags$div(class = "sf-switch-label", label),
    tags$p(if (nzchar(apa %||% "")) HTML(sframe_apa_html(apa)) else "No result."))
  tags$div(class = "sf-switch",
    tags$div(class = "sf-checks-title", "Pre-declared fallback"),
    tags$p(sprintf("The plan's test was %s. Its pre-declared alternative, %s, is reported in its place because %s.",
                   planned_words, sframe_method_label(sw$reported),
                   sw$reason %||% "an assumption check failed")),
    tags$div(class = "sf-switch-pair",
      side(paste("Reported:", sframe_method_words(sw$reported)), result$apa),
      side(paste("Planned:", planned_words), result$planned$apa)))
}

# A Run result card's badges, result, tables, syntax and assumption checks.
# A result that switched to its pre-declared alternative shows the reported
# and the planned results side by side in place of the single result line.
studio_run_result_body <- function(i, result) {
  switched <- studio_switch_block(result)
  tagList(
    tags$div(
      tags$span(class = "vbadge", sframe_method_words(result$test %||% result$method %||% "")),
      if (!is.null(switched)) {
        tags$span(class = "vbadge", paste("Fallback for", studio_planned_method_words(result)))
      },
      if (!is.null(result$effect_label)) {
        tags$span(class = "vbadge", paste(result$effect_label, "effect"))
      }
    ),
    if (!is.null(result$error)) {
      tags$p(class = "hint", paste("Error:", result$error))
    } else {
      tagList(
        # The APA line set as the HTML report sets it: italic symbols,
        # d and r with their subscripts, where the card printed d_z.
        switched %||%
          tags$p(tags$strong("Result: "),
                 if (nzchar(result$apa %||% "")) HTML(sframe_apa_html(result$apa))
                 else "See the matching section of the report."),
        # A risky model choice, said beside the result. It changes nothing in
        # the model.
        if (length(result$risks))
          tags$div(class = "plan-msg sf-model-risks",
                   lapply(result$risks, function(w) tags$p(tags$strong("Warning: "), w))),
        studio_result_tables(result,
                             paste(studio_rq_heading(result$plan_label %||% i, result$block_id), "result table")),
        # A CFA/SEM/PLS-SEM syntax block has no table or chart: its
        # whole output is the generated syntax text.
        if (!is.null(result$syntax)) tags$pre(class = "sf-code", result$syntax),
        studio_assumption_block(result)
      )
    }
  )
}

# A result's assumption check, as the report prints it in its note: which
# checks are met or failed, and for a linear regression its VIF and Cook's
# distance. NULL for a result with no check.
studio_assumption_note <- function(result) {
  s <- as.character(result$assumptions$sentence %||% "")[1]
  if (is.na(s) || !nzchar(s)) return(NULL)
  tags$p(class = "hint sf-assumption-note", HTML(sframe_apa_html(s)))
}

# A table with its caption above and its note below, the note opening with
# an italic "Note." as both report engines print it.
# A numbered step on the Collect screen. The number shows in a round badge,
# and any fields or buttons the step needs sit under its text.
studio_collect_step <- function(n, text, ...) {
  tags$li(class = "sf-step",
    tags$span(class = "sf-step-n", `aria-hidden` = "true", as.character(n)),
    tags$div(class = "sf-step-body", tags$p(text), ...))
}

# What a Host test reply means, in plain words. `res` is the page's report:
# ok is FALSE when the web app could not be reached, and reply is the
# collector's own answer. `access` is whether the survey asks for an access
# code, which the script has to know how to check. A script that asks while
# the survey does not would refuse every answer.
studio_host_verdict <- function(res, access = FALSE) {
  if (!isTRUE(res$ok)) {
    return(list(pass = FALSE, text = paste(
      "Studio could not reach the web app. Check that the address ends in /exec",
      "and that Who has access is set to Anyone, then send the test again.")))
  }
  reply <- res$reply %||% list()
  if (!identical(as.character(reply$status %||% "")[1], "ok") || !isTRUE(reply$test)) {
    msg <- as.character(reply$message %||% "")[1]
    return(list(pass = FALSE, text = paste0(
      "The web app replied, but not as the surveyframe collector does",
      if (nzchar(msg)) paste0(": ", msg) else ".",
      " Deploy the collector from step 2 again and send the test again.")))
  }
  if (!isTRUE(reply$literal)) {
    return(list(pass = FALSE, text = paste(
      "The test reached the Sheet, but the Google Sheets API service is missing,",
      "so answers would change as they are stored. Add it as in step 3, deploy",
      "again and send the test again.")))
  }
  missing <- as.character(unlist(reply$missing %||% list()))
  if (length(missing)) {
    return(list(pass = FALSE, text = paste0(
      "The Sheet already holds responses, and its header has no column for ",
      paste(missing, collapse = ", "),
      ". Use a new Sheet for this version of the survey, or add these columns at the right of the header.")))
  }
  code <- as.character(reply$access %||% "")[1]
  if (isTRUE(access) && !code %in% c("on", "off", "short")) {
    return(list(pass = FALSE, text = paste(
      "The test reached the Sheet, but its script is an older one that cannot check an access code.",
      "Download the Apps Script in step 1 again, paste it over the old one and deploy a new version,",
      "then send the test again.")))
  }
  if (!isTRUE(access) && code %in% c("on", "short")) {
    return(list(pass = FALSE, text = paste(
      "The test reached the Sheet, but its script asks for an access code and this survey does not,",
      "so every answer would be refused. Delete the script property ACCESS_CODE, or switch the access code on below.")))
  }
  list(pass = TRUE, text = paste(c(
    "The test passed. The answer is on the Sheet's Test tab. Collect now offers",
    "the survey file to host and a box for its link.",
    if (isTRUE(access)) switch(code,
      on = "The script asks for the access code.",
      short = "The script asks for the access code, but the code is short enough to guess. Use 8 characters or more, with letters and digits.",
      off = "The script has no access code yet, so anyone with the link can answer until you add ACCESS_CODE.")),
    collapse = " "))
}

# A Copy button. It copies the value of a text field, or the text of the
# file a download link serves.
studio_copy_button <- function(label, input = NULL, href = NULL) {
  tags$button(type = "button", class = "btn sf-tertiary sf-copy",
              `data-copy-input` = input, `data-copy-href` = href,
              title = label, `aria-label` = label, "Copy")
}

# A table whose cells print as they are, under the headings given, as the
# report prints the codebook. A column of numbers sits to the right. It is
# no result table, so on a phone one of 5 columns or fewer reads as cards
# and a wider one scrolls sideways.
studio_plain_table <- function(df, headings, label) {
  if (!is.data.frame(df) || nrow(df) == 0) return(NULL)
  num <- vapply(df, is.numeric, logical(1))
  cell <- function(x) if (is.na(x)) "" else as.character(x)
  studio_scroll(tags$table(class = "sf-table sf-table-wide",
    tags$thead(tags$tr(lapply(seq_along(df), function(j)
      tags$th(class = if (num[j]) "num", headings[j])))),
    tags$tbody(lapply(seq_len(nrow(df)), function(r) tags$tr(lapply(seq_along(df), function(j)
      tags$td(class = if (num[j]) "num", cell(df[[j]][r]))))))), label)
}

# Little's MCAR test as a sentence, from sframe_mcar_test(): the statistic
# and its reading, or why it was not run.
studio_mcar_sentence <- function(mcar) {
  if (!isTRUE(mcar$available)) {
    return(mcar$warning %||% "Little's MCAR test was not run.")
  }
  sprintf("Little's MCAR test gave \u03c7\u00b2(%s) = %.2f, p %s. %s",
          format(round(as.numeric(mcar$df))), as.numeric(mcar$statistic),
          sframe_p_string(as.numeric(mcar$p_value)), mcar$interpretation %||% "")
}

studio_table_block <- function(table, caption = NULL, note = NULL) {
  has <- function(x) length(x) && !is.na(x[1]) && nzchar(x[1])
  tags$div(class = "sf-table-block",
    if (has(caption)) tags$p(class = "hint sf-table-caption", caption),
    table,
    if (has(note)) tags$p(class = "hint sf-table-note", tags$em("Note."), " ", note))
}

# The chart(s) attached to one analysis-plan result: the main chart, plus a
# regression's four diagnostic panels stacked beneath it, matching the
# report's table-plus-plot pairing.
# A result card's heading. "RQ 4" when the block id only repeats the
# number ("RQ4", "rq 4"), which printed as "RQ 4: RQ4", and when it is a
# code the builder made up, 7 lower-case letters and digits such as
# 00iknzg. An id the researcher wrote, such as H2a, is shown.
# `i` is the label sframe_plan_labels() gives the question, so Analyse,
# Interpret and the report number it alike, or its number.
studio_rq_heading <- function(i, block_id) {
  label <- if (is.character(i)) i else sprintf("RQ %d", i)
  id <- trimws(if (is.null(block_id)) "" else as.character(block_id))
  if (!nzchar(id) ||
      identical(gsub("[^0-9A-Z]", "", toupper(id)), gsub("[^0-9A-Z]", "", toupper(label))) ||
      (grepl("^[0-9a-z]{7}$", id) && grepl("[0-9]", id))) {
    return(label)
  }
  sprintf("%s: %s", label, id)
}

studio_result_plot_tags <- function(result, width = NULL) {
  plot_tags <- list(studio_ggplot_img(result$plot, width = width),
                    # What the chart was drawn from, as the report's figure note says it.
                    if (length(result$figure_note) && nzchar(result$figure_note))
                      tags$p(class = "hint sf-figure-note", result$figure_note))
  if (is.list(result$diagnostic_plots)) {
    plot_tags <- c(plot_tags,
      lapply(result$diagnostic_plots, studio_ggplot_img, alt = "regression diagnostic", width = width))
  }
  Filter(Negate(is.null), plot_tags)
}

# The canvas's "Copy result" button: a JASP/jamovi output canvas lets you
# copy one output block without generating a whole report, so the same
# affordance belongs here. The click handler (window.studioCopyResultBlock,
# defined once in the page's <script> block) builds the clipboard content
# client-side from the block's live DOM, including the current
# interpretation text, the table, and the chart image, not just an APA
# string, so it survives a paste into Word or LibreOffice as a rich block.
studio_copy_result_btn <- function() {
  tags$button(
    type = "button", class = "btn sf-tertiary studio-copy-btn",
    onclick = "studioCopyResultBlock(this)",
    "Copy result"
  )
}

studio_safe_id <- function(x, prefix = "M") {
  x <- gsub("[^A-Za-z0-9_]", "_", trimws(x %||% ""))
  if (!nzchar(x)) {
    x <- prefix
  }
  if (!grepl("^[A-Za-z]", x)) {
    x <- paste0(prefix, "_", x)
  }
  x
}

studio_parse_paths <- function(text) {
  lines <- parse_lines(text %||% "")
  Filter(Negate(is.null), lapply(lines, function(line) {
    parts <- trimws(strsplit(line, "->", fixed = TRUE)[[1]])
    if (length(parts) != 2 || any(!nzchar(parts))) {
      return(NULL)
    }
    sframe_path(parts[1], parts[2])
  }))
}

studio_parse_covariances <- function(text) {
  lines <- parse_lines(text %||% "")
  Filter(Negate(is.null), lapply(lines, function(line) {
    parts <- trimws(strsplit(line, "~~", fixed = TRUE)[[1]])
    if (length(parts) != 2 || any(!nzchar(parts))) {
      return(NULL)
    }
    sframe_covariance(parts[1], parts[2])
  }))
}

studio_parse_indirect <- function(text) {
  lines <- parse_lines(text %||% "")
  Filter(Negate(is.null), lapply(lines, function(line) {
    parts <- trimws(strsplit(line, "->", fixed = TRUE)[[1]])
    if (length(parts) < 3 || any(!nzchar(parts))) {
      return(NULL)
    }
    sframe_indirect_effect(parts[1], parts[2:(length(parts) - 1)], parts[length(parts)])
  }))
}

INITIAL_INSTRUMENT <- shiny::getShinyOption("surveyframe_instrument", NULL)
INITIAL_RESPONSES <- shiny::getShinyOption("surveyframe_responses", NULL)
INITIAL_SCREEN <- shiny::getShinyOption("surveyframe_initial_screen", "auto")
# The folder Save to Studio writes to, from launch_studio(path = ).
STUDIO_PATH <- shiny::getShinyOption("surveyframe_path", NULL) %||% getwd()
# The demo SurveyStudio opened with, from launch_studio(demo = ), or NULL.
INITIAL_DEMO <- shiny::getShinyOption("surveyframe_demo", NULL)
# The demos the first screen offers, two_group first as the place to start.
STUDIO_DEMO_CHOICES <- tryCatch({
  d <- as.data.frame(sframe_list_demos())
  d <- d[order(d$name != "two_group"), , drop = FALSE]
  labels <- ifelse(d$name == "two_group", paste0("Start here: ", d$teaches), d$teaches)
  stats::setNames(as.character(d$name), paste0(labels, " (", d$name, ")"))
}, error = function(e) c("Start here: Two groups on one outcome (two_group)" = "two_group"))

if (is.null(INITIAL_SCREEN) || !nzchar(INITIAL_SCREEN)) {
  INITIAL_SCREEN <- "auto"
}

initial_builder <- if (inherits(INITIAL_INSTRUMENT, "sframe")) {
  builder_state_from_instrument(INITIAL_INSTRUMENT)
} else {
  builder_empty_state()
}

initial_tab <- INITIAL_SCREEN
if (identical(initial_tab, "data")) {
  initial_tab <- "responses"
}
if (identical(initial_tab, "auto")) {
  initial_tab <- if (!is.null(INITIAL_RESPONSES)) {
    "dashboard"
  } else if (inherits(INITIAL_INSTRUMENT, "sframe")) {
    "preview"
  } else {
    "open"
  }
}
# launch_studio() has already checked the screen.
if (!initial_tab %in% sframe_studio_screens()) {
  initial_tab <- if (inherits(INITIAL_INSTRUMENT, "sframe")) {
    "preview"
  } else {
    "design"
  }
}

tab_link_class <- function(tab) {
  if (identical(initial_tab, tab)) "active" else NULL
}

screen_class <- function(tab) {
  paste("screen", if (identical(initial_tab, tab)) "active")
}

# A 24 px line icon for a screen, drawn in the text colour. The icon is
# decoration: the entry's label names it for assistive technology.
STUDIO_ICON_PATHS <- c(
  open = "M3 6h6l2 2h10v11H3z",
  design = "M4 20l4-1L19 8l-3-3L5 16zM14 7l3 3",
  plan = "M9 6h11M9 12h11M9 18h11M4 6h1M4 12h1M4 18h1",
  host = "M4 4h16v16H4zM4 9h16M4 14h16M10 9v11",
  collect = "M3 13l3-8h12l3 8v6H3zM3 13h5l1 2h6l1-2h5",
  responses = "M3 5h18v14H3zM3 10h18M9 5v14",
  codebook = "M5 4h14v16H5zM9 4v16M12 9h4M12 13h4",
  quality = "M12 3l8 3v6c0 5-4 8-8 9c-4-1-8-4-8-9V6zM8 12l3 3l5-6",
  missing = "M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM14 14l5 5M19 14l-5 5",
  dashboard = "M5 20V11M12 20V4M19 20v-7",
  reliability = "M12 3a9 9 0 1 0 0.01 0zM12 8a4 4 0 1 0 0.01 0z",
  analysis = "M3 20h18M4 16l5-5l4 3l6-8",
  export = "M6 3h8l4 4v14H6zM14 3v4h4M9 12h6M9 16h6",
  references = "M5 4h12a2 2 0 0 1 2 2v14H7a2 2 0 0 1-2-2zM5 18a2 2 0 0 1 2-2h12",
  amendments = "M12 7v5l3 2M4.5 9a8 8 0 1 1-0.5 3M4 4v5h5"
)
studio_icon <- function(name) {
  tags$svg(class = "studio-icon", viewBox = "0 0 24 24", width = "20", height = "20",
           `aria-hidden` = "true", focusable = "false",
           tags$path(d = STUDIO_ICON_PATHS[[name]], fill = "none", stroke = "currentColor",
                     `stroke-width` = "2", `stroke-linecap` = "round",
                     `stroke-linejoin` = "round"))
}

studio_nav_entry <- function(tab, label) {
  tags$li(class = "studio-nav-item",
    tags$a(href = paste0("#", tab), `data-tab` = tab, class = tab_link_class(tab),
           title = label,
           `aria-current` = if (identical(initial_tab, tab)) "page",
           studio_icon(tab), tags$span(class = "nav-label", label)))
}

# The bottom tab bar under 900 px holds the 5 stages. A stage with more
# than 1 screen shows them as sub-tabs under the head row.
studio_tabbar_entry <- function(stage, label) {
  plan <- identical(stage, "plan")
  tags$a(href = paste0("#", stage), class = "studio-tab", `data-stage` = stage,
         `data-tab` = if (!plan) stage, `data-nav` = if (plan) "plan",
         studio_icon(stage), tags$span(class = "studio-tab-label", label))
}

# The open instrument's schema status, from validate_sframe() run on it now. The
# stored meta$validated is a cache only, which Studio never trusts: a valid demo
# read "Draft" from it and a changed file could read valid. Returns valid, a
# label, the problem count and a line naming the first problem, "" when valid.
studio_schema_status <- function(instr) {
  check <- tryCatch(validate_sframe(instr, strict = FALSE),
                    error = function(e) list(valid = FALSE, problems = conditionMessage(e)))
  problems <- as.character(check$problems %||% character(0))
  valid <- isTRUE(check$valid) && length(problems) == 0
  list(valid = valid,
       # Warnings that never fail the check, such as an AHP plan past 10
       # criteria, said before the survey is deployed.
       warnings = tryCatch(sframe_ahp_limit_notes(instr), error = function(e) character(0)),
       label = if (valid) "Schema valid" else "Fix in Design",
       n = length(problems),
       detail = if (valid) "" else paste0(
         sframe_count_noun(max(length(problems), 1L), "problem"),
         ". The first: ", if (length(problems)) problems[1] else "the questionnaire could not be checked."))
}

studio_nav_heading <- function(label) {
  # A group heading folds its entries (item 12a), so it is a button.
  # No whitespace around the button, so the heading's text is its label.
  tags$li(class = "studio-nav-heading", `data-group` = gsub("[^a-z]+", "-", tolower(label)),
    tags$button(type = "button", class = "studio-nav-fold", `aria-expanded` = "true", label), .noWS = c("after-begin", "before-end"))
}

# The Report screen's local tabs: a tab button and its pane. The
# panes are hidden, never redrawn, so their inputs keep their values.
# A screen's 1 primary action (item 12e): a link to its next step, drawn
# with the shared .sf-primary level in inst/builder/design_tokens.css.
# An output that says it is working until its first value arrives. Quality
# and Missing data took 6 to 8 seconds to appear in the browser build, with
# nothing on the screen meanwhile (finding 91). The first value, even an
# empty one, replaces the line.
# Reads responses and keeps what the reader said about absent columns, which
# a Shiny observer would lose. With refuse = TRUE an absent question column
# stops the load, as the strict column check on Responses promises.
studio_read_responses <- function(read, refuse = FALSE) {
  absent <- character(0)
  data <- withCallingHandlers(read(), sframe_missing_data_warning = function(w) {
    absent <<- c(absent, conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  if (refuse && length(absent) > 0) {
    stop(paste(c(absent, paste(
      "Add the missing columns to the file, or untick the strict column check",
      "to load it without them.")), collapse = "\n"), call. = FALSE)
  }
  list(data = data, absent = absent)
}

# The reader's advice on extra columns names R arguments. Studio's reader has
# a tick box for the same choice, so the message names that.
studio_import_message <- function(msg) {
  gsub("Declare them in meta_cols or set strict = FALSE.",
       "Remove the extra columns from the file, or untick the strict column check to keep them.",
       msg, fixed = TRUE)
}

studio_pending_output <- function(id, text) {
  htmltools::tagAppendChild(uiOutput(id),
    tags$p(class = "hint studio-pending", role = "status", text))
}

studio_next_primary <- function(tab, label) {
  tags$a(href = paste0("#", tab), `data-tab` = tab, class = "btn btn-primary sf-primary", label)
}
studio_primary_file <- function(tag) {
  htmltools::tagQuery(tag)$find(".btn")$addClass("btn-primary sf-primary")$allTags()
}

# A version token for a file under sfbuilder/, from the package version and
# the first 8 characters of the file's MD5, so a browser that cached an
# older builder or field_tools.js fetches the new one after an upgrade or an
# edit (item 12g).
studio_asset_token <- function(file) {
  path <- system.file("builder", file, package = "surveyframe")
  hash <- if (nzchar(path)) substr(unname(tools::md5sum(path)), 1L, 8L) else "0"
  paste0(utils::packageVersion("surveyframe"), "-", hash)
}
studio_asset_src <- function(file, query = NULL) {
  paste0("sfbuilder/", file, "?", paste(c(query, paste0("v=", studio_asset_token(file))),
                                        collapse = "&"))
}

# A colour from the shared design tokens (inst/builder/design_tokens.css),
# for the charts R draws, which cannot read a CSS variable. A token defined
# as another variable or a mix falls back to its plain hex value given here.
studio_token <- function(name, fallback) {
  path <- system.file("builder", "design_tokens.css", package = "surveyframe")
  css <- if (nzchar(path)) readLines(path, warn = FALSE) else character(0)
  hit <- regmatches(css, regexpr(paste0("^\\s*", name, ":\\s*#[0-9a-fA-F]{6}"), css))
  if (length(hit)) sub(".*(#[0-9a-fA-F]{6}).*", "\\1", hit[1]) else fallback
}
# The chart colours, from the tokens.
dash_theme <- studio_token("--sf-primary", "#0a6f6d")
dash_muted <- studio_token("--sf-text-3", "#5b6b80")
dash_danger <- studio_token("--sf-danger", "#dc2626")
dash_surface <- studio_token("--sf-surface", "#ffffff")

# The class of a tile's value: a long one takes a smaller size.
studio_stat_class <- function(v) {
  if (nchar(paste(as.character(v), collapse = " ")) > 10) "stat-val stat-val-long" else "stat-val"
}

studio_report_tab <- function(id, label, on = FALSE) {
  tags$button(type = "button", id = paste0("rtab-", id),
    class = paste("report-tab", if (on) "active"), role = "tab",
    `aria-selected` = if (on) "true" else "false",
    `aria-controls` = paste0("rpane-", id), `data-rtab` = id, label)
}
studio_report_pane <- function(id, on, ...) {
  tags$div(id = paste0("rpane-", id), class = paste("report-pane", if (on) "active"),
    role = "tabpanel", `aria-labelledby` = paste0("rtab-", id), ...)
}

ui <- fluidPage(
  # The interface is in English, so assistive technology reads it as such
  # (WCAG 3.1.1).
  lang = "en",
  tags$head(
    tags$title("SurveyStudio"),
    tags$script(src = studio_asset_src("field_tools.js")),
    tags$link(rel = "stylesheet", href = studio_asset_src("design_tokens.css")),
    tags$style(HTML("
      body { font-family: var(--sf-font);
             background: var(--sf-canvas); color: var(--sf-ink); margin: 0; }
      .studio-shell { display: flex; min-height: 100vh; }
      .studio-sidebar {
        width: 240px; min-width: 240px; background: var(--sf-nav);
        color: var(--sf-nav-text); padding: 0; display: flex; flex-direction: column;
        position: fixed; top: 0; bottom: 0; left: 0; overflow-y: auto; z-index: 100;
      }
      .studio-logo {
        padding: 24px 20px 16px; font-size: 18px; font-weight: 700;
        color: var(--sf-surface); letter-spacing: 0.02em; border-bottom: 1px solid var(--sf-nav-line);
      }
      .studio-logo span { color: var(--sf-primary-on-dark); }
      .studio-logo img { height: 22px; margin-right: 8px; vertical-align: middle; }
      .studio-nav { list-style: none; margin: 0; padding: 12px 0; flex: 1; }
      .studio-nav-wrap { flex: 1; display: flex; flex-direction: column; }
      .studio-nav-item a {
        display: flex; align-items: center; gap: 10px;
        padding: 10px 20px; color: var(--sf-nav-muted); text-decoration: none;
        font-size: 14px; border-left: 3px solid transparent;
        transition: background 0.15s, color 0.15s;
      }
      /* Only the open screen has the teal bar and white text. Hover is a
         lighter tint, so the entry under the mouse is never mistaken for
         the selected one. */
      .studio-nav-item a:hover { background: color-mix(in srgb, var(--sf-nav-hover) 45%, var(--sf-nav)); color: var(--sf-nav-text); }
      .studio-nav-item a.active {
        background: var(--sf-nav-hover); color: var(--sf-white); border-left-color: var(--sf-primary-on-dark);
        font-weight: 700;
      }
      /* A group heading is a label, with nothing to click. */
      .studio-nav-heading {
        padding: 10px 20px 0; font-size: 11px; font-weight: 600;
        letter-spacing: 0.08em; text-transform: uppercase; color: var(--sf-nav-muted);
        user-select: none;
      }
      /* 24 px tall, the WCAG 2.5.8 target size, with the
         heading's padding cut by as much so the sidebar keeps its height. */
      .studio-nav-fold { background: none; border: none; padding: 0; width: 100%; text-align: left;
        min-height: 24px; font: inherit; line-height: 24px; letter-spacing: inherit; text-transform: inherit; color: inherit; cursor: pointer; }
      .studio-nav-fold::after { content: '\\25BE'; float: right; }
      .studio-nav-fold[aria-expanded='false']::after { content: '\\25B8'; }
      .studio-nav-item.folded { display: none; }
      /* Item 12c: each screen is 1 panel, its title and context line 1
         compact row at the top of it, in place of a band above the cards. */
      .screen.active { background: var(--sf-surface); border-radius: 10px; box-shadow: var(--sf-shadow-1); padding: 16px 20px; }
      .screen .card { box-shadow: none; border: 1px solid var(--sf-border); }
      .screen-head { display: flex; align-items: center; gap: 12px; flex-wrap: wrap;
        padding-bottom: 10px; margin-bottom: 16px; border-bottom: 1px solid var(--sf-border); }
      .screen-head > :last-child:not(:first-child) { margin-left: auto; }
      .screen-head .hint { margin-top: 0; }
      /* Code, such as a citation key, in the ink colour on a light ground,
         not Bootstrap's pink. */
      .studio-main code { color: var(--sf-ink); background: var(--sf-canvas); border: 1px solid var(--sf-border); }
      .sf-stepper { list-style: none; margin: 12px 0 0; padding: 0; }
      .sf-step { display: flex; gap: 12px; align-items: flex-start; padding: 10px 0;
        border-top: 1px solid var(--sf-border); }
      .sf-step:first-child { border-top: 0; }
      .sf-step-n { flex: none; width: 28px; height: 28px; border-radius: 50%; display: inline-flex;
        align-items: center; justify-content: center; font-weight: 600;
        background: var(--sf-primary); color: var(--sf-white); }
      .sf-step-body { flex: 1; min-width: 0; }
      /* A download link Shiny has not bound yet carries .disabled, and it
         looked as active as a ready one (finding 95). */
      .studio-main a.btn.shiny-download-link.disabled,
      .studio-main a.btn.shiny-download-link[aria-disabled='true'] {
        background: var(--sf-text-3); border-color: var(--sf-text-3);
        color: var(--sf-white); opacity: 1; cursor: not-allowed; pointer-events: none; }
      .studio-main a.btn.sf-secondary.shiny-download-link.disabled,
      .studio-main a.btn.sf-secondary.shiny-download-link[aria-disabled='true'] {
        background: var(--sf-surface-2); border-color: var(--sf-border-strong); color: var(--sf-text-3); }
      .sf-step-body > p { margin: 3px 0 8px; }
      .sf-copy-row { display: flex; gap: 8px; align-items: flex-end; }
      .sf-copy-row > .form-group { flex: 1; min-width: 0; }
      .sf-copy-row > .sf-copy { margin-bottom: 15px; }
      .sf-share-link { margin-top: 12px; }
      .sf-access-code { display: flex; flex-wrap: wrap; gap: 8px; align-items: flex-end; margin: 0 0 8px; }
      .sf-access-code > label { flex: 1 1 220px; margin: 0; }
      .sf-access-code input { margin-top: 4px; }
      .sf-access-steps { padding-left: 20px; }
      .sf-access-steps > li { margin: 0 0 8px; }
      .sf-places { list-style: none; margin: 12px 0 0; padding: 0; }
      .sf-place { border-top: 1px solid var(--sf-border); padding: 12px 0; }
      .sf-place > p { margin: 0 0 8px; }
      .sf-place > .sf-copy-row > .sf-copy { margin-bottom: 0; }
      .design-actions { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; justify-content: flex-end; }
      .btn.sf-tertiary.design-hist { min-width: 36px; min-height: 36px; justify-content: center; font-size: 18px; text-decoration: none; color: var(--sf-text-2); }
      .design-tab-note { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 16px; }
      .design-tab-note p { flex: 1 1 100%; margin: 0 0 4px; }
      .design-tab-note[hidden], #design_tab_blocked[hidden] { display: none !important; }
      .btn.sf-tertiary.design-hist:hover:not(:disabled) { background: var(--sf-canvas); color: var(--sf-ink); }
      .btn.sf-tertiary.design-hist:disabled { color: var(--sf-border-strong); }
      .design-save-state { font-size: 12px; }
      .report-tabs { display: flex; gap: 4px; border-bottom: 1px solid var(--sf-border); margin-bottom: 16px; flex-wrap: wrap; }
      .report-tab { background: none; border: none; border-bottom: 3px solid transparent; padding: 8px 14px; font-weight: 600; color: var(--sf-text-2); }
      .report-tab.active { border-bottom-color: var(--sf-ink); color: var(--sf-ink); }
      .screen.screen-gated > :not(.screen-title):not(.screen-head):not(.screen-gate) { display: none !important; }
      .screen.screen-gated > .screen-head > :not(.screen-title) { display: none !important; }
      .report-pane { display: none; }
      .report-pane.active { display: block; }
      .flag-list { margin-top: 12px; border-top: 1px solid var(--sf-border); padding-top: 8px; }
      .flag-head { font-weight: 600; margin-bottom: 4px; }
      .flag-row { display: flex; gap: 12px; align-items: center; justify-content: space-between; padding: 4px 0; }
      .studio-status {
        padding: 16px 20px; font-size: 12px;
        border-top: 1px solid var(--sf-nav-line); color: var(--sf-nav-muted);
      }
      .studio-main {
        margin-left: 240px; flex: 1; padding: 32px;
        min-height: 100vh; box-sizing: border-box;
        min-width: 0;
      }
      /* Layout by window width. From 1280 px the side menu shows its
         labels. From 900 to 1279 px, and on Design and Plan at any width
         from 900 px, it is a 64 px strip of icons whose labels show on
         hover and focus. Below 900 px a bar of 5 stages sits at the
         bottom and the screens of a stage are tabs under the head row. */
      html { font-size: clamp(14px, 0.55rem + 0.35vw, 18px); }
      .studio-headrow { display: flex; align-items: center; gap: 12px; min-height: 48px;
        margin: -16px 0 16px; padding: 0 0 8px; border-bottom: 1px solid var(--sf-border); }
      .studio-head-stage { font-weight: 700; color: var(--sf-ink); white-space: nowrap;
        min-width: 0; overflow: hidden; text-overflow: ellipsis; }
      .studio-head-title { flex: 1; min-width: 0; color: var(--sf-text-2);
        white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
      .studio-plan-badge { flex: none; padding: 2px 8px; border-radius: 999px; font-size: 0.786rem;
        font-weight: 700; white-space: nowrap; border: 1px solid var(--sf-border); color: var(--sf-text-2); background: var(--sf-surface); }
      .studio-plan-badge.is-fixed, .studio-plan-badge.is-sealed, .studio-plan-badge.is-amended, .studio-plan-badge.is-changed { color: var(--sf-ink); border-color: var(--sf-ink); }
      .studio-head-copy { flex: none; font-size: 0.857rem; white-space: nowrap; color: var(--sf-text-2); }
      .studio-copy-note { margin-right: 6px; }
      .studio-head-copy a { color: inherit; text-decoration: underline; }
      @media (max-width: 1100px) { .studio-copy-note { display: none; } }
      @media (max-width: 760px) { .studio-head-copy, .studio-plan-badge { display: none; } }
      .studio-head-status { color: var(--sf-text-2); font-size: 0.857rem; white-space: nowrap;
        overflow: hidden; text-overflow: ellipsis; max-width: 30ch; }
      .studio-more { position: relative; flex: none; }
      .studio-more-btn { min-width: 36px; min-height: 36px; font-size: 1.286rem; line-height: 1; }
      .studio-more-menu { position: absolute; right: 0; top: 100%; z-index: 300; margin: 4px 0 0; padding: 6px 0;
        list-style: none; min-width: 220px; background: var(--sf-surface); border: 1px solid var(--sf-border);
        border-radius: 8px; box-shadow: var(--sf-shadow-2); }
      .studio-more-menu a, .studio-more-menu button { display: block; width: 100%; text-align: left;
        padding: 8px 16px; background: none; border: none; color: var(--sf-ink); text-decoration: none; }
      .studio-more-menu a:hover, .studio-more-menu button:hover,
      .studio-more-menu a:focus, .studio-more-menu button:focus { background: var(--sf-canvas); }
      .studio-icon { width: 20px; height: 20px; flex: none; }
      .studio-subtabs, .studio-tabbar { display: none; }
      .studio-subtabs { gap: 4px; margin: 0 0 12px; border-bottom: 1px solid var(--sf-border);
        overflow-x: auto; flex-wrap: nowrap; }
      .studio-subtabs a { padding: 8px 12px; white-space: nowrap; color: var(--sf-text-2); text-decoration: none;
        border-bottom: 3px solid transparent; font-weight: 600; }
      .studio-subtabs a.active { color: var(--sf-ink); border-bottom-color: var(--sf-ink); }
      .studio-tabbar { position: fixed; left: 0; right: 0; bottom: 0; z-index: 200;
        height: calc(56px + env(safe-area-inset-bottom)); padding-bottom: env(safe-area-inset-bottom);
        background: var(--sf-nav); box-shadow: var(--sf-shadow-2); }
      .studio-tab { flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center;
        gap: 2px; min-width: 0; color: var(--sf-nav-muted); text-decoration: none; font-size: 0.786rem; }
      .studio-tab:hover, .studio-tab:focus { color: var(--sf-nav-text); text-decoration: none; }
      .studio-tab.active { color: var(--sf-white); font-weight: 700; box-shadow: inset 0 3px 0 var(--sf-primary-on-dark); }
      .studio-tab-label { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; max-width: 100%; }
      /* On a narrow phone, 6 stages share the bar, so the names drop to
         10 px and the active one keeps its width to read in full. */
      @media (max-width: 420px) {
        .studio-tab { font-size: 0.714rem; letter-spacing: -0.01em; }
        .studio-tab.active { font-weight: 500; }
      }
      .report-tabs, .studio-subtabs { flex-wrap: nowrap; overflow-x: auto; scrollbar-width: none; }
      /* The row scrolls by touch, and its cut-off last tab shows there is
         more, so it draws no scroll bar over the active tab's line. */
      .report-tabs::-webkit-scrollbar, .studio-subtabs::-webkit-scrollbar { display: none; }
      /* A tab keeps its label's width, so a row of tabs scrolls and none
         squeezes under the next when touch sets a 44 px minimum. */
      .report-tab, .studio-subtabs a { flex: none; white-space: nowrap; }
      /* A row of tabs that scrolls fades at the edge where more tabs lie, so
         a tab cut at the edge reads as more to scroll to. A row that fits
         draws no fade. */
      .sf-more-r { -webkit-mask-image: linear-gradient(to right, black calc(100% - 40px), transparent);
        mask-image: linear-gradient(to right, black calc(100% - 40px), transparent); }
      .sf-more-l { -webkit-mask-image: linear-gradient(to left, black calc(100% - 40px), transparent);
        mask-image: linear-gradient(to left, black calc(100% - 40px), transparent); }
      .sf-more-l.sf-more-r { -webkit-mask-image: linear-gradient(to right, transparent, black 40px, black calc(100% - 40px), transparent);
        mask-image: linear-gradient(to right, transparent, black 40px, black calc(100% - 40px), transparent); }
      .studio-main .screen > p, .studio-main .hint, .studio-main .card p { max-width: 80ch; }
      .screen:not(#screen-design):not(#screen-export) { max-width: 1200px; margin-left: auto; margin-right: auto; }
      .studio-start { display: grid; grid-template-columns: 1fr; gap: 16px; margin-bottom: 20px; }
      .studio-start .card { margin-bottom: 0; }
      .studio-start .start-choice { min-width: 0; }
      .studio-start .start-choice select, .studio-start .start-choice .input-group { max-width: 100%; }
      /* The chosen file's name goes under the button at its card's full
         width. Beside the button it read No file s at 1366 px (finding 97). */
      #start_open .input-group { display: flex; flex-direction: column; align-items: stretch;
        gap: 6px; width: 100%; }
      #start_open .input-group-btn { display: block; width: auto; }
      #start_open .input-group-btn .btn,
      #start_open .input-group .form-control { border-radius: var(--sf-radius) !important; }
      #start_open .input-group .form-control { width: 100%; float: none; }
      /* A long question shows whole in Explore's item list, which ended at
         of the cour at 1366 px, and a date in the amendment log stays on 1
         line (finding 97). */
      .form-group:has(#dash_item_sel) { max-width: 760px; }
      .form-group:has(#dash_item_sel) .selectize-input > .item { white-space: normal; }
      #amendment_log_table td:first-child { white-space: nowrap; }
      @media (min-width: 600px) { .studio-start { grid-template-columns: repeat(2, minmax(0, 1fr)); } }
      @media (min-width: 1366px) { .studio-start { grid-template-columns: repeat(3, minmax(0, 1fr)); } }
      .start-loading:empty { display: none; }
      .sf-demo-banner { display: flex; align-items: center; justify-content: space-between; gap: 12px;
        padding: 8px 14px; margin: 0 0 12px; border-radius: 6px; background: var(--sf-canvas);
        border: 1px solid var(--sf-border-strong); color: var(--sf-ink); font-weight: 600; }
      .sf-demo-banner a, .sf-demo-banner a:hover, .sf-demo-banner a:focus { color: var(--sf-ink); text-decoration: underline; }
      /* From 1200 px the survey file and the read-back sit side by side,
         in view from the top. */
      @media (min-width: 1200px) {
        .collect-side { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
          gap: 16px; align-items: start; }
        #collect-places-card { grid-column: 1 / -1; }
      }
      .dl-long { display: none; }
      .dl-short { display: inline; }
      /* A dialog never runs past the window: its body scrolls and its
         footer stays in view. */
      .modal-dialog { max-height: calc(100dvh - 32px); }
      .modal-content { max-height: calc(100dvh - 32px); display: flex; flex-direction: column; }
      .modal-body { overflow-y: auto; min-height: 0; }
      @media (min-width: 1280px) {
        .dl-long { display: inline; }
        .dl-short { display: none; }
      }
      /* On a laptop window under 820 px tall the plan cue gives its line to
         the builder, which then fits below the Design head. */
      @media (min-width: 900px) and (max-height: 819px) {
        #screen-design .design-plan-cue { display: none; }
        #screen-design .screen-head { margin-bottom: 8px; }
        .studio-headrow { margin-bottom: 12px; }
      }
      /* The head row above already names the screen, so Design keeps its
         heading for screen readers alone and gives the line to the save
         state, which was cut short beside the buttons. */
      @media (min-width: 600px) {
        #screen-design .screen-title { position: absolute; width: 1px; height: 1px; padding: 0; margin: -1px;
          overflow: hidden; clip: rect(0, 0, 0, 0); white-space: nowrap; border: 0; }
        #screen-design .screen-head .design-save-state { flex: none; }
      }
      @media (min-width: 900px) {
        #screen-design .screen-head { flex-wrap: nowrap; }
        #screen-design .screen-head .design-save-state, #design_status { white-space: nowrap; overflow: hidden;
          text-overflow: ellipsis; min-width: 0; }
        #screen-design .design-actions { flex-wrap: nowrap; }
      }
      @media (min-width: 900px) and (max-width: 1279px) {
        .studio-shell .studio-sidebar { width: 64px; min-width: 64px; overflow-x: hidden; overflow-y: auto; scrollbar-width: thin; }
        .studio-shell .studio-main { margin-left: 64px; padding: 24px; }
      }
      @media (min-width: 900px) {
        .studio-shell.studio-strip .studio-sidebar { width: 64px; min-width: 64px; overflow-x: hidden; overflow-y: auto; scrollbar-width: thin; }
        .studio-shell.studio-strip .studio-main { margin-left: 64px; }
      }
      @media (min-width: 900px) and (max-width: 1279px) {
        .studio-sidebar .nav-label, .studio-sidebar .studio-nav-heading, .studio-sidebar .studio-status,
        .studio-sidebar .studio-logo-text { display: none; }
        .studio-sidebar .studio-nav-item a { position: relative; justify-content: center; padding: 12px 0; }
        .studio-sidebar .studio-nav-item a:hover .nav-label, .studio-sidebar .studio-nav-item a:focus .nav-label {
          display: block; position: fixed; left: 60px; top: var(--sf-tip-y, 50%); transform: translateY(-50%); white-space: nowrap;
          padding: 4px 10px; border-radius: 6px; background: var(--sf-nav); color: var(--sf-white);
          box-shadow: var(--sf-shadow-2); z-index: 400; }
        .studio-logo { padding: 16px 0; text-align: center; }
      }
      @media (min-width: 900px) {
        .studio-shell.studio-strip .studio-sidebar .nav-label, .studio-shell.studio-strip .studio-nav-heading,
        .studio-shell.studio-strip .studio-status, .studio-shell.studio-strip .studio-logo-text { display: none; }
        .studio-shell.studio-strip .studio-nav-item a { position: relative; justify-content: center; padding: 12px 0; }
        .studio-shell.studio-strip .studio-nav-item a:hover .nav-label,
        .studio-shell.studio-strip .studio-nav-item a:focus .nav-label {
          display: block; position: fixed; left: 60px; top: var(--sf-tip-y, 50%); transform: translateY(-50%); white-space: nowrap;
          padding: 4px 10px; border-radius: 6px; background: var(--sf-nav); color: var(--sf-white);
          box-shadow: var(--sf-shadow-2); z-index: 400; }
        .studio-shell.studio-strip .studio-logo { padding: 16px 0; text-align: center; }
      }
      @media (max-width: 899px) {
        .studio-sidebar { display: none; }
        .studio-main { margin-left: 0; padding: 12px 12px calc(72px + env(safe-area-inset-bottom)); width: 100%; }
        .studio-headrow { margin-top: -4px; }
        .studio-subtabs:not(:empty) { display: flex; }
        .studio-tabbar { display: flex; }
        .studio-main .row { margin-left: 0; margin-right: 0; }
        .studio-main .row > [class*='col-'] { width: 100%; float: none; padding-left: 0; padding-right: 0; }
        .opt-row, .stat-row, .screen-head, .flag-row { flex-direction: column; align-items: stretch; }
        .studio-main table { display: block; max-width: 100%; overflow-x: auto; }
        .studio-main .sf-scroll table { display: table; overflow: visible; }
        .studio-main pre, .studio-main .sf-code { max-width: 100%; overflow-x: auto; }
        .studio-main img, .studio-main iframe, .studio-main svg { max-width: 100%; }
        .studio-main .form-group, .studio-main .shiny-input-container { width: 100% !important; max-width: 100%; }
        .card { padding: 14px; }
        .modal-dialog { width: auto; margin: 8px; }
        /* A notification sits above the bottom bar, so the stages stay in reach. */
        #shiny-notification-panel { bottom: calc(64px + env(safe-area-inset-bottom)) !important; }
      }
      .studio-more-phone, .studio-more-demo, .studio-head-demo { display: none; }
      .studio-head-demo { flex: none; padding: 2px 8px; border-radius: 999px; font-size: 0.786rem; font-weight: 700;
        color: var(--sf-ink); background: var(--sf-canvas); border: 1px solid var(--sf-border-strong); white-space: nowrap; }
      /* A demo is never saved, so Design shows no Saved beside the demo
         badge or banner. Unsaved changes still shows after an edit. */
      .studio-main:has(#studio_demo_banner) #design_saved { display: none !important; }
      @media (max-width: 599px) {
        /* On a phone Design keeps 1 row above the builder: the save state,
           undo, redo, Download as an icon and Save to Studio. The head row
           already names the screen and the questionnaire, and Share this
           survey moves into More actions. */
        .screen.active { padding: 12px; }
        #screen-design .screen-title, #design_status, #design_share, #design_newtab, #screen-design .design-plan-cue { display: none; }
        #screen-design .screen-head { flex-direction: row; align-items: center; flex-wrap: nowrap; gap: 8px; margin-bottom: 8px; }
        /* The save state shows as a dot and 1 word, so a save gives a sign
           on a phone too. The full text stays for screen readers. */
        #screen-design .design-save-state { display: inline-flex; align-items: center; gap: 5px; flex: none;
          min-width: 60px; font-size: 0; white-space: nowrap; color: var(--sf-text-2); }
        #screen-design .design-save-state::before { content: ''; flex: none; width: 8px; height: 8px;
          border-radius: 50%; background: var(--sf-success-ink); }
        #design_unsaved.design-save-state::before { background: var(--sf-warning-ink); }
        #screen-design .design-save-state::after { content: attr(data-short); content: attr(data-short) / '';
          font-size: 12px; }
        #screen-design .design-actions { margin-left: auto; }
        #screen-design .design-actions { flex-wrap: nowrap; gap: 4px; }
        #design_sframe_dl .dl-long, #design_sframe_dl .dl-short { display: none; }
        /* The button reads Save, since with a wide system font the whole
           name ran off a 360 px window. A screen reader still reads it all. */
        #design_save { position: relative; }
        #design_save .save-long { position: absolute; width: 1px; height: 1px; overflow: hidden;
          clip: rect(0, 0, 0, 0); white-space: nowrap; }
        /* The builder runs the full width of the window, so its dialogs
           have the whole screen to fill. */
        #screen-design.screen.active { padding: 8px 0 0; margin: 0 -12px; border-radius: 0; box-shadow: none; }
        /* The page's own 15 px side padding gives way, so the main column,
           and with it the builder, spans the whole window. */
        body > .container-fluid { padding-left: 0; padding-right: 0; }
        #screen-design .screen-head { padding: 0 12px; }
        #design_frame { border-left: 0 !important; border-right: 0 !important; border-radius: 0 !important; }
        .studio-more-phone { display: list-item; }
        /* 1 head row above the content: the head row names the screen, a
           demo is a tag in it, Leave demo and Open Questionnaire are in
           More actions, and Design is in the bottom bar. */
        #studio_demo_banner, .studio-subtabs.studio-subtabs-design { display: none !important; }
        .studio-main:has(#studio_demo_banner) .studio-head-demo { display: inline-block; }
        .studio-main:has(#studio_demo_banner) .studio-more-demo { display: list-item; }
        /* On a narrow phone the badge shows Demo, so the title keeps its
           room. A screen reader still has the whole text. */
        @media (max-width: 480px) {
          .studio-head-demo { font-size: 0; }
          .studio-head-demo::before { content: 'Demo'; font-size: 0.786rem; }
          .studio-headrow { gap: 8px; }
          .studio-head-demo { padding: 2px 6px; }
        }
        .screen .screen-title { display: none; }
        .screen-head:has(> .screen-title:only-child) { display: none; }
        /* An address field takes the full width, with its Copy link under it. */
        .sf-copy-row { flex-wrap: wrap; }
        .sf-copy-row > .form-group { flex: 1 0 100%; }
        .sf-copy-row > .sf-copy { margin: -8px 0 12px; }
        #start_open .input-group { display: block; width: 100%; }
        #start_open .input-group-btn { display: block; width: 100%; overflow: visible; border-radius: 6px !important; }
        #start_open .input-group-btn .btn { width: 100%; border-radius: 6px !important; }
        #start_open .input-group .form-control { display: none; }
        /* A button stays inside its card, and a long label wraps. */
        .studio-main .card .btn { max-width: 100%; white-space: normal; }
        /* Explore's view tabs scroll in 1 row, like the other tabs. */
        .studio-main .studio-tabs .shiny-options-group { flex-wrap: nowrap; overflow-x: auto; scrollbar-width: none; }
        .studio-main .studio-tabs .shiny-options-group::-webkit-scrollbar { display: none; }
        .studio-main .studio-tabs .radio-inline { flex: none; white-space: nowrap; }
        /* Report: Download .sframe and the 2 exports stack at 1 width. */
        #screen-export .screen-head { flex-direction: column; align-items: stretch; }
        #screen-export .screen-head-actions, #screen-export .screen-head-actions > .shiny-html-output {
          display: flex; flex-direction: column; align-items: stretch; gap: 8px; width: 100%; }
        #screen-export .screen-head-actions .btn { width: 100%; max-width: none; align-self: stretch; justify-content: center; margin: 0; }
        /* A table and its note take the full width, so a note never runs
           1 word to a line beside a narrow table. */
        .studio-main .sf-table-block { width: auto; }
        /* A short table reads as stacked cards, each cell under its
           column's name. */
        .studio-main table.sf-stack, .studio-main table.sf-stack tbody,
        .studio-main table.sf-stack tr, .studio-main table.sf-stack td { display: block !important; width: 100% !important; }
        .studio-main table.sf-stack thead { display: none !important; }
        .studio-main table.sf-stack tr { border: 1px solid var(--sf-border); border-radius: 8px; padding: 8px 12px; margin-bottom: 8px; }
        .studio-main table.sf-stack td { border: 0; padding: 4px 0; text-align: left; }
        .studio-main table.sf-stack td[data-label]:not([data-label=''])::before {
          content: attr(data-label); display: block; font-size: 12px; font-weight: 600; color: var(--sf-text-2); }
        /* A result table breaks only between words, so its first column
           never reads 1 or 2 letters to a line. The table scrolls sideways
           in its own box. */
        .studio-main table.sf-result-table th, .studio-main table.sf-result-table td { word-break: normal; overflow-wrap: normal; }
        /* The Declared plan table keeps its columns and scrolls sideways in
           its card, with room for a long list of variables. */
        .studio-main #declared_plan_card .sf-scroll { overflow-x: auto; }
        .studio-main #declared_plan_card table { width: auto; max-width: none; }
        .studio-main #declared_plan_card th { white-space: nowrap; }
        .studio-main #declared_plan_card td { min-width: 8em; }
        .studio-main #declared_plan_card td:nth-child(3) { min-width: 14em; }
        /* Browse CSV file on Responses stays on 1 line. */
        .studio-main #screen-responses .btn-file { white-space: nowrap; }
        /* Tiles of figures sit 2 to a row. The base rules for the tiles
           come later in this sheet, so these name .studio-main to outweigh
           them. */
        .studio-main .stat-row { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px; }
        .studio-main .stat-box { min-width: 0; padding: 12px 8px; }
        .studio-main .stat-box .stat-val { font-size: 22px; }
        /* Tabs keep 10 px at each side, so more of a row shows at once. */
        .report-tab, .studio-subtabs a, .studio-main .studio-tabs .radio-inline span { padding-left: 10px; padding-right: 10px; }
        /* The screen's 1 primary action sits above the bottom bar, in reach
           of a thumb, and the content scrolls clear of it. */
        .studio-main { padding-bottom: var(--sf-dock-space, calc(144px + env(safe-area-inset-bottom))); }
        html { scroll-padding-bottom: var(--sf-dock-space, calc(144px + env(safe-area-inset-bottom))); }
        .screen.active .sf-dock {
          position: fixed; left: 12px; right: 12px; width: calc(100% - 24px) !important; max-width: none; z-index: 40;
          bottom: calc(76px + env(safe-area-inset-bottom)); min-height: 48px;
          display: flex; align-items: center; justify-content: center; margin: 0; box-shadow: var(--sf-shadow-1); }
        /* A greyed button in the bottom bar stays greyed and opaque, so the
           page never shows through it. */
        .studio-main .screen.active .sf-dock.disabled, .studio-main .screen.active .sf-dock[disabled], .studio-main .screen.active .sf-dock:disabled {
          opacity: 1; background: var(--sf-text-3); border-color: var(--sf-text-3);
          background: color-mix(in srgb, var(--sf-text-3) 65%, var(--sf-surface));
          border-color: color-mix(in srgb, var(--sf-text-3) 65%, var(--sf-surface)); }
        /* A notification also clears the docked action, so a press on it never lands on a notice. */
        #shiny-notification-panel { bottom: calc(132px + env(safe-area-inset-bottom)) !important; }
        .modal-dialog { margin: 0; max-height: 100dvh; height: 100dvh; }
        .modal-content { max-height: 100dvh; height: 100dvh; border-radius: 0; }
        .studio-head-status { display: none; }
      }
      /* On a touch screen every control is at least 44 px. */
      @media (pointer: coarse) {
        .studio-main button, .studio-main .btn, .studio-headrow button, .report-tab, .studio-subtabs a,
        .studio-tab, .studio-more-menu a, .studio-more-menu button, .modal button, .modal .btn {
          min-height: 44px; min-width: 44px; }
        .studio-main a.action-button, .sf-demo-banner a { display: inline-flex; align-items: center; min-height: 44px; }
      }
      .screen { display: none; }
      .screen.active { display: block; }
      .card {
        background: var(--sf-surface); border-radius: 8px;
        box-shadow: var(--sf-shadow-1);
        padding: 24px; margin-bottom: 20px;
      }
      .card-title {
        font-size: 16px; font-weight: 600; margin: 0 0 16px;
        color: var(--sf-ink);
      }
      .card-actions {
        display: flex; gap: 10px; flex-wrap: wrap; margin-top: 12px;
      }
      .badge {
        display: inline-block; padding: 3px 10px; border-radius: 12px;
        font-size: 12px; font-weight: 600;
      }
      .badge-ok { background: var(--sf-success-tint); color: var(--sf-success-ink); }
      .badge-wait { background: var(--sf-warning-tint); color: var(--sf-warning-ink); }
      .badge-warn { background: var(--sf-danger-tint); color: var(--sf-danger-ink); }
      /* A link inside running text is underlined, not told apart by colour
         alone (WCAG 1.4.1, axe link-in-text-block on Design). */
      .screen p a:not(.btn), .screen li a:not(.btn), .hint a:not(.btn) { text-decoration: underline; }
      .sf-error-card { border-left: 4px solid var(--sf-danger-ink); }
      /* The blank-CSV label is long; at 390 px it wraps inside the screen. */
      #download_sample_csv, #load_sample_btn { white-space: normal; max-width: 100%; height: auto; }
      .sf-error-card p { margin: 4px 0; overflow-wrap: anywhere; }
      .filter-bar { background: var(--sf-surface); border-radius: 10px; padding: 14px 16px; box-shadow: var(--sf-shadow-1); margin-bottom: 16px; }
      .filter-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(210px, 1fr)); gap: 12px; align-items: end; }
      .filter-grid label { font-size: 12px; font-weight: 600; color: var(--sf-text-2); }
      .filter-note { font-size: 11px; color: var(--sf-text-3); margin-top: 8px; }
      .filter-head { display: flex; align-items: center; justify-content: space-between; gap: 12px; flex-wrap: wrap; margin-bottom: 8px; }
      .filter-head .card-title { margin-bottom: 0; }
      .dash-actions { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; margin-bottom: 12px; }
      .filter-head .dash-actions { margin-bottom: 0; }
      .dash-actions .hint { margin-top: 0; }
      .stat-row { display: flex; gap: 16px; flex-wrap: wrap; margin-bottom: 16px; }
      .stat-box {
        flex: 1; min-width: 120px; background: var(--sf-surface-2); border-radius: 8px;
        padding: 16px; text-align: center;
      }
      .stat-box .stat-val { font-size: 28px; font-weight: 700; color: var(--sf-ink); }
      /* A value longer than a number, such as a version or a date range,
         takes a smaller size, so it stays inside its tile. */
      .stat-box .stat-val.stat-val-long { font-size: 13px; line-height: 1.4; padding-top: 6px; overflow-wrap: break-word; }
      /* The reason in the amendment log reads as a sentence, a few lines deep. */
      #amendment_log_table th:nth-child(3), #amendment_log_table td:nth-child(3) { min-width: 240px; }
      .stat-box:has(> .stat-val-long) { padding-left: 6px; padding-right: 6px; }
      .stat-box .stat-lbl { font-size: 12px; color: var(--sf-text-3); margin-top: 4px; }
      /* Explore's progress against the planned sample size: the count, a
         bar that fills to the planned size, and the stopping rule. */
      .dash-progress-count { font-size: 16px; font-weight: 600; color: var(--sf-ink); margin: 0 0 8px; }
      .dash-progress { height: 10px; background: var(--sf-surface-2); border: 1px solid var(--sf-border);
        border-radius: 999px; overflow: hidden; margin-bottom: 8px; }
      .dash-progress-fill { height: 100%; background: var(--sf-primary); }
      .dash-stopping-rule { margin: 8px 0 0; white-space: pre-line; overflow-wrap: anywhere; }
      table.sf-table { width: auto; max-width: 100%; border-collapse: collapse; font-size: 14px;
        display: block; overflow-x: auto; max-width: 100%; }
      /* The scroll region round a table: it scrolls, so the
         table inside it is a table again. */
      .sf-scroll { max-width: 100%; overflow-x: auto; }
      .sf-table-block { width: fit-content; max-width: 100%; }
      .sf-table-block > .sf-table-note, .sf-table-block > .sf-table-caption { width: 0; min-width: 100%; }
      .sf-scroll > table, .sf-scroll .shiny-html-output > table, .sf-scroll table.sf-table { display: table; overflow: visible; }
      .sf-scroll:focus-visible { outline: 2px solid var(--sf-primary); outline-offset: 2px; }
      /* Academic (APA) tables: horizontal rules only, no shading, no vertical lines */
      .sf-table th {
        background: none; text-align: left; padding: 8px 12px;
        font-weight: 700; color: var(--sf-ink);
        border-top: 2px solid var(--sf-ink); border-bottom: 1px solid var(--sf-ink);
      }
      .sf-table td { padding: 8px 12px; border: none; vertical-align: top; overflow-wrap: anywhere; }
      .sf-table tbody tr:last-child td { border-bottom: 2px solid var(--sf-ink); }
      /* A table of short ids beside long text, such as the saved analysis
         plans: words never break mid-word, so a narrow screen scrolls the
         table sideways and RQ1 stays on one line */
      .sf-table-wide td { overflow-wrap: break-word; min-width: 4em; }
      .sf-table-wide td:first-child { white-space: nowrap; min-width: 0; }
      /* Explore's view tabs look like the Report's local tabs:
         1 tab style in Studio, the open tab underlined, not shown by colour alone. */
      .studio-tabs .shiny-options-group {
        display: flex; gap: 4px; flex-wrap: wrap; border-bottom: 1px solid var(--sf-border);
        margin: 4px 0 16px;
      }
      .studio-tabs .control-label { display: none; }
      .studio-tabs .radio-inline { margin: 0; padding: 0; }
      .studio-tabs .radio-inline input[type=radio] {
        position: absolute; opacity: 0; pointer-events: none;
      }
      .studio-tabs .radio-inline span {
        display: inline-block; padding: 8px 14px; border-bottom: 3px solid transparent;
        font-weight: 600; color: var(--sf-text-2); cursor: pointer;
      }
      .studio-tabs .radio-inline:hover span { color: var(--sf-ink); }
      .studio-tabs .radio-inline input[type=radio]:checked + span {
        border-bottom-color: var(--sf-ink); color: var(--sf-ink);
      }
      .studio-tabs .radio-inline input[type=radio]:focus-visible + span,
      .report-tab:focus-visible { outline: var(--sf-focus-ring); outline-offset: var(--sf-focus-offset); }
      h2.screen-title {
        font-size: 18px; font-weight: 700; margin: 0; color: var(--sf-ink);
      }
      .hint { font-size: 13px; color: var(--sf-text-3); margin-top: 6px; }
      .problem-list { margin: 0; padding-left: 18px; }
      .problem-list li { margin-bottom: 6px; }
      .sf-code {
        white-space: pre-wrap; background: var(--sf-surface-2); border: 1px solid var(--sf-border);
        border-radius: 6px; padding: 12px; overflow-x: auto;
      }
      .role-card { border: 1px solid var(--sf-border); border-radius: 8px; padding: 12px; margin-bottom: 12px; }
      .role-card label { font-size: 13px; font-weight: 600; color: var(--sf-ink); }
      .vmeta { border-bottom: 1px solid var(--sf-border); padding: 10px 0; }
      .vmeta:last-child { border-bottom: none; }
      .vmeta-id { font-size: 13px; font-weight: 700; color: var(--sf-ink); }
      .vmeta-lbl { font-size: 12px; color: var(--sf-text-2); margin: 2px 0 5px; display: block; }
      .result-canvas-block .sf-table { margin: 10px 0; }
      table.sf-table th.num, table.sf-table td.num { text-align: right; }
      /* A number never breaks inside itself, such as 3.2 over 2: a table
         too wide for its box scrolls sideways in it. */
      table.sf-table td.num { white-space: nowrap; overflow-wrap: normal; }
      .studio-main img.sf-chart { display: block; margin: 8px 0; }
      .result-canvas-block img { margin: 8px 0; border: 1px solid var(--sf-border); border-radius: 6px; }
      .result-canvas-block textarea {
        min-height: 160px; resize: vertical; font-size: 14px; line-height: 1.5;
      }
      .studio-copy-btn { margin: 10px 0; font-size: 13px; }
      /* Every fold is a 24 px target at least (WCAG 2.5.8). */
      details > summary { min-height: 24px; }
      details.amend-import > summary { line-height: 24px; cursor: pointer; }
      /* A result card folds: the whole head is the control, with a chevron
         on the right that turns when the card opens. */
      details.result-canvas-block > summary { cursor: pointer; list-style: none; padding-right: 36px;
        position: relative; border-radius: 6px; }
      details.result-canvas-block > summary::-webkit-details-marker { display: none; }
      details.result-canvas-block > summary::after {
        content: ''; position: absolute; right: 8px; top: 6px; width: 9px; height: 9px;
        border-right: 2px solid var(--sf-ink); border-bottom: 2px solid var(--sf-ink);
        transform: rotate(45deg); transition: transform .15s;
      }
      details.result-canvas-block[open] > summary::after { transform: rotate(-135deg); top: 11px; }
      details.result-canvas-block > summary:focus { outline: none; }
      details.result-canvas-block > summary:focus-visible { outline: 2px solid var(--sf-ink); outline-offset: 6px; }
      details.result-canvas-block > summary .card-title { display: inline; margin: 0; }
      details.result-canvas-block > summary .hint { display: block; margin: 4px 0 0; }
      details.result-canvas-block[open] > summary { margin-bottom: 10px; }
      /* The Interpret card: the question, its result and whether it has an
         interpretation yet, with the action on the right. */
      .sf-interp-q { display: block; }
      .sf-interp-q .card-title { margin-right: 10px; }
      .sf-interp-text { color: var(--sf-ink); font-weight: 600; }
      .sf-interp-result { margin: 6px 0 0; color: var(--sf-text-2); font-size: 14px; }
      .sf-plan-running { margin: 0 0 12px; color: var(--sf-text-2); font-size: 14px; }
      .sf-result-pending { margin: 6px 0 0; }
      .sf-chart-slot { margin: 8px 0; }
      .sf-interp-head .hint { margin: 6px 0 0; }
      .sf-interp-more { margin: 10px 0 0; }
      .sf-interp-more > summary { font-size: 14px; font-weight: 600; color: var(--sf-primary-ink); }
      .sf-steps-panel { margin: 10px 0 0; }
      .sf-steps-panel > summary { font-size: 14px; font-weight: 600; color: var(--sf-primary-ink); cursor: pointer; }
      .sf-steps-tabs { display: flex; flex-wrap: nowrap; overflow-x: auto; overflow-y: hidden; margin-top: 8px; }
      .sf-steps-tabs > li { flex: 0 0 auto; margin-bottom: 0; }
      .sf-steps-content { padding-top: 8px; }
      .sf-steps-csv { margin-top: 8px; }
      .sf-about-tip { border-bottom: 1px dotted currentColor; cursor: help; }
      /* Writing an interpretation: the box and the report's reading side by
         side, stacked when the screen is narrow. */
      .sf-interp-write .form-group { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
        column-gap: 20px; align-items: stretch; margin-bottom: 0; }
      .sf-interp-write .form-group > * { grid-column: 1; }
      .sf-interp-write .form-group > .sfcp-pv { grid-column: 2; grid-row: 1 / span 4; margin: 0;
        padding: 12px 16px; font-size: 15px; line-height: 1.55; color: var(--sf-ink);
        background: var(--sf-surface-2); border-left: 3px solid var(--sf-primary-border);
        border-radius: 0 6px 6px 0; overflow-wrap: anywhere; }
      .sf-interp-write .sfcp-pv .sfcp-pv-l { font-size: 12px; font-weight: 600; text-transform: none;
        letter-spacing: 0; color: var(--sf-text-2); margin-bottom: 6px; }
      .sf-interp-write .sfcp-pv p { margin: 0 0 8px; }
      .sf-interp-write .sfcp-pv code { font-size: 13px; }
      @media (max-width: 900px) {
        .sf-interp-write .form-group { display: block; }
        .sf-interp-write .form-group > .sfcp-pv { margin-top: 8px; }
      }
      .sf-interp-foot { display: flex; align-items: center; justify-content: space-between;
        gap: 12px; margin-top: 10px; }
      .sf-interp-status { font-size: 13px; color: var(--sf-text-2); }
      .sf-interp-status::before { content: '\\25CB'; margin-right: 6px; }
      .sf-interp-status[data-written='true'] { color: var(--sf-ink); }
      .sf-interp-status[data-written='true']::before { content: '\\2713'; }
      .opt-row { display: flex; flex-wrap: wrap; column-gap: 20px; }
      .opt-row > div { flex: 1 1 220px; }
      .opt-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); column-gap: 12px; }
      .opt-grid .checkbox, .opt-grid .form-group { margin: 2px 0; }
      .opt-grid .rpt-off label { color: var(--sf-text-3); }
      .preview-actions { display: flex; align-items: center; gap: 12px; margin-bottom: 12px; flex-wrap: wrap; }
      iframe.rpt-preview { width: 100%; height: 75vh; border: 1px solid var(--sf-border); border-radius: var(--sf-radius); background: var(--sf-surface); }
      .opt-grid .rpt-why { display: block; margin: 0 0 4px 20px; font-size: 12px; }
      details.opt-more > summary { cursor: pointer; font-weight: 600; margin: 10px 0; list-style: none; }
      details.opt-more > summary::-webkit-details-marker { display: none; }
      details.opt-more > summary::before { content: '\\25B8 '; color: var(--sf-primary); }
      details.opt-more[open] > summary::before { content: '\\25BE '; }
      .vbadge {
        display: inline-block; border: 1px solid var(--sf-border); border-radius: 999px;
        padding: 2px 7px; margin: 2px 3px 2px 0; font-size: 11px;
        color: var(--sf-text-2); background: var(--sf-surface-2);
      }
      .sf-checks, .sf-switch { margin-top: 12px; }
      .sf-checks-title { font-weight: 600; font-size: 13px; margin-bottom: 6px; }
      .sf-switch-pair { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 12px; }
      .sf-switch-side {
        border: 1px solid var(--sf-border); border-radius: var(--sf-radius);
        padding: 10px; background: var(--sf-surface-2);
      }
      .sf-switch-side p { margin: 0; }
      .sf-switch-label { font-size: 12px; font-weight: 600; color: var(--sf-text-2); margin-bottom: 4px; }
      .plan-msg { border-radius: 6px; padding: 10px; background: var(--sf-warning-tint); color: var(--sf-warning-ink); }
      .sf-test-pass { border-radius: 6px; padding: 10px; background: var(--sf-success-tint); color: var(--sf-success-ink); }
      /* Date your plan: buttons in 1 even row, which stacks on a phone. */
      /* A line that says what Studio is working on stays readable while it
         works. Shiny fades the output, or each element in it when its spinners
         are on, so both are held. */
      .studio-main .shiny-html-output.recalculating:has(> .studio-pending),
      .studio-main .shiny-html-output.recalculating > .studio-pending { opacity: 1 !important; }
      /* A message over an open dialog sits at the top, clear of its buttons. */
      body.modal-open #shiny-notification-panel { top: 12px !important; bottom: auto !important; }
      @media (max-width: 899px) { .studio-main table.sf-table .sf-text { min-width: 11rem; } }
      .sf-plan-date-row { display: flex; flex-wrap: wrap; align-items: center; gap: 12px; margin: 16px 0; }
      .sf-plan-date-row .btn { margin: 0; }
      @media (max-width: 480px) {
        .sf-plan-date-row .btn { flex: 1 1 100%; justify-content: center; height: auto; padding-top: 10px; padding-bottom: 10px; line-height: 1.3; }
      }
      .sf-test-pass > .sf-plan-date-row, .plan-msg > .sf-plan-date-row { margin: 12px 0 2px; }
      .sf-test-pass > p, .plan-msg > p { margin: 0; }
      #plan-date-card .shiny-input-container { margin-bottom: 0; }
      /* A note beside a button is 1 box, so its lines do not overlap when it wraps. */
      span.plan-msg { display: inline-block; }
      .plan-msg.ok { background: var(--sf-success-tint); color: var(--sf-success-ink); }
      .plan-msg.neutral { background: var(--sf-surface-2); color: var(--sf-ink); }
      .design-warnings .plan-msg { margin: 0 0 8px; }
    "))
  ),
  tags$div(class = "studio-shell",
    tags$div(class = "studio-sidebar", id = "studio_sidebar",
      tags$div(class = "studio-logo",
        tags$img(src = "sfstudio/surveyframe-shiny-square-icon.png", alt = "surveyframe"),
        tags$span(class = "studio-logo-text", "Survey", tags$span("Studio", .noWS = "before"),
                  .noWS = c("after-begin", "before-end"))
      ),
      # The study's order, in groups under headings that cannot be clicked.
      # Plan is an entry, not a screen: it opens Design with the builder in
      # its Plan mode. The screen ids stay as they were for launch_studio().
      tags$nav(class = "studio-nav-wrap", `aria-label` = "Studio screens",
      tags$ul(class = "studio-nav",
        studio_nav_heading("Design and Plan"),
        studio_nav_entry("open", "Open Questionnaire"),
        studio_nav_entry("design", "Design"),
        tags$li(class = "studio-nav-item",
          tags$a(href = "#plan", `data-nav` = "plan", title = "Plan",
                 studio_icon("plan"), tags$span(class = "nav-label", "Plan"))),
        studio_nav_heading("Host and Collect"),
        studio_nav_entry("host", "Host"),
        studio_nav_entry("collect", "Collect"),
        studio_nav_heading("Responses"),
        studio_nav_entry("responses", "Responses"),
        studio_nav_entry("codebook", "Codebook"),
        studio_nav_entry("quality", "Quality"),
        studio_nav_entry("missing", "Missing data"),
        studio_nav_entry("dashboard", "Explore"),
        studio_nav_entry("reliability", "Reliability and validity"),
        studio_nav_entry("analysis", "Analyse"),
        studio_nav_heading("Report"),
        studio_nav_entry("export", "Report"),
        studio_nav_entry("references", "References"),
        studio_nav_entry("amendments", "Amendments")
      )),
      tags$div(class = "studio-status", uiOutput("sidebar_status"))
    ),
    tags$div(class = "studio-main",
      # The head row on every stage: the stage, the questionnaire title, the
      # save state and the More actions menu.
      tags$header(class = "studio-headrow", id = "studio_headrow",
        tags$span(class = "studio-head-stage", id = "studio_head_stage", "Open Questionnaire"),
        tags$span(class = "studio-head-title", id = "studio_head_title",
                  textOutput("studio_head_title", inline = TRUE)),
        uiOutput("studio_plan_badge", inline = TRUE),
        tags$span(class = "studio-head-demo", "Demo, not saved"),
        tags$span(class = "studio-head-status", id = "studio_head_status",
                  textOutput("studio_save_state", inline = TRUE)),
        tags$span(class = "studio-head-copy", uiOutput("studio_copy_state", inline = TRUE)),
        tags$div(class = "studio-more",
          tags$button(type = "button", id = "studio_more_btn", class = "btn sf-tertiary studio-more-btn",
                      `aria-label` = "More actions", title = "More actions",
                      `aria-haspopup` = "true", `aria-expanded` = "false",
                      `aria-controls` = "studio_more_menu", HTML("&#8943;")),
          tags$ul(class = "studio-more-menu", id = "studio_more_menu", role = "menu", hidden = NA,
            tags$li(role = "none", class = "studio-more-phone",
                    tags$a(role = "menuitem", href = "#collect", `data-tab` = "collect", "Share this survey")),
            tags$li(role = "none", class = "studio-more-demo",
                    tags$button(type = "button", role = "menuitem", id = "leave_demo_menu",
                                class = "action-button", "Leave demo")),
            tags$li(role = "none", tags$a(role = "menuitem", href = "#open", `data-tab` = "open",
                                          "Open Questionnaire")),
            tags$li(role = "none", tags$button(type = "button", role = "menuitem",
                                               class = "studio-more-new", "New questionnaire")),
            tags$li(role = "none", tags$button(type = "button", role = "menuitem", id = "seal_menu",
                                               class = "action-button", "Seal survey")),
            tags$li(role = "none", tags$a(role = "menuitem", href = "#references",
                                          `data-tab` = "references", "References")),
            tags$li(role = "none", tags$a(role = "menuitem", href = "#amendments",
                                          `data-tab` = "amendments", "Amendments")),
            # Quit SurveyStudio stops R. Under webR there is no R process to stop.
            if (!sframe_in_webr())
              tags$li(role = "none", tags$button(type = "button", role = "menuitem", id = "studio_quit",
                                                 title = "Stop SurveyStudio", "Quit SurveyStudio"))))),
      tags$nav(class = "studio-subtabs", id = "studio_subtabs", `aria-label` = "Screens in this stage"),
      uiOutput("demo_banner"),
      tags$nav(class = "studio-tabbar", id = "studio_tabbar", `aria-label` = "Stages",
        studio_tabbar_entry("design", "Design"),
        studio_tabbar_entry("plan", "Plan"),
        studio_tabbar_entry("host", "Host"),
        studio_tabbar_entry("collect", "Collect"),
        studio_tabbar_entry("responses", "Responses"),
        studio_tabbar_entry("export", "Report")),
      tags$script(HTML("
        // Screens are shown and hidden with CSS classes, which Shiny cannot
        // see. Shiny suspends an output while it is hidden, so the switch
        // fires the 'hidden' and 'shown' events Shiny listens for, and the
        // opened screen's outputs draw at once.
        // Plan is the Design screen with the builder in its Plan mode, and
        // the entry marked active is the one picked. Any other way to Design
        // opens the builder in Build mode.
        // Sidebar groups fold (item 12a). Each choice is kept in localStorage,
        // and the group holding the open screen always stays open.
        function studioGroupOf(a) { return $(a).closest('li').prevAll('.studio-nav-heading').first(); }
        function studioFold(h, open, save) {
          h = $(h);
          if (!open && h.nextUntil('.studio-nav-heading').find('a.active').length) open = true;
          h.find('.studio-nav-fold').attr('aria-expanded', open ? 'true' : 'false');
          h.nextUntil('.studio-nav-heading').toggleClass('folded', !open);
          if (save) try { localStorage.setItem('sfstudio-fold-' + h.data('group'), open ? '1' : '0'); } catch (e) {}
        }
        $(document).on('click', '.studio-nav-fold', function() {
          var h = $(this).closest('.studio-nav-heading');
          studioFold(h, $(this).attr('aria-expanded') !== 'true', true);
        });
        $(function() {
          $('.studio-nav-heading').each(function() {
            var v = null; try { v = localStorage.getItem('sfstudio-fold-' + $(this).data('group')); } catch (e) {}
            if (v === '0') studioFold(this, false, false);
          });
        });

        // Preview became Design's Try it:
        // the screen id still opens, as launch_studio(screen = 'preview')
        // and old links ask for it, and lands on Design with the whole
        // survey working.
        var studioDesignTry = false;
        function studioShowScreen(link, tab, nav, fromHistory) {
          if (tab === 'preview') { tab = 'design'; nav = null; studioDesignTry = true; }
          $('.studio-nav-item a').removeClass('active').removeAttr('aria-current');
          if (nav === 'plan') {
            $('.studio-nav-item a[data-nav=\"plan\"]').addClass('active').attr('aria-current', 'page');
          } else {
            $('.studio-nav-item a[data-tab=\"' + tab + '\"]').addClass('active').attr('aria-current', 'page');
          }
          $('.studio-nav-item a.active').each(function() { var h = studioGroupOf(this); if (h.length) studioFold(h, true, false); });
          if (tab === 'design') studioDesignSetMode(nav === 'plan' ? 'analyse' : 'build');
          if (tab === 'design' && studioDesignTry && nav !== 'plan') studioDesignPost({type: 'centre-mode', mode: 'try'});
          $('.screen.active').not('#screen-' + tab)
            .removeClass('active').trigger('hidden');
          $('#screen-' + tab).addClass('active').trigger('shown');
          studioLayoutFor(tab, nav);
          Shiny.setInputValue('current_tab', tab, {priority: 'event'});
          // Each screen is a fragment in the browser history, so Back and
          // Forward move between screens.
          var key = nav === 'plan' ? 'plan' : tab;
          if (!fromHistory && location.hash !== '#' + key)
            history.pushState({tab: tab, nav: nav || null}, '', '#' + key);
        }

        // A screen the researcher picks wins over the launch screen, which
        // the server sends after the first flush and can arrive late.
        var studioPicked = false;
        function studioLaunchScreen(tab) {
          if (studioPicked) return;
          if (tab === 'preview') { studioShowScreen(null, tab); return; }
          var link = $('[data-tab=\"' + tab + '\"]');
          if (link.length === 0) return;
          studioShowScreen(link, tab);
        }

        $(document).on('click', '[data-tab]', function(e) {
          e.preventDefault();
          studioPicked = true;
          studioShowScreen($(this), $(this).data('tab'));
        });
        // Each stage and the screens it holds, for the tab bar, the
        // sub-tabs under the head row and the stage name in the head row.
        var studioStages = {
          design: ['open', 'design'], plan: ['plan'], host: ['host'], collect: ['collect'],
          responses: ['responses', 'codebook', 'quality', 'missing', 'dashboard', 'reliability', 'analysis'],
          export: ['export', 'references', 'amendments']
        };
        function studioStageOf(key) {
          for (var st in studioStages) if (studioStages[st].indexOf(key) >= 0) return st;
          return null;
        }
        function studioNavLabel(key) {
          var a = key === 'plan' ? $('.studio-nav-item a[data-nav=\"plan\"]') : $('.studio-nav-item a[data-tab=\"' + key + '\"]');
          var t = a.find('.nav-label').text();
          if (!t && key === 'open') t = 'Open Questionnaire';
          return t || key;
        }
        // A row of tabs wider than the screen scrolls sideways. The open
        // tab is brought into view, centred, and a fade at an edge shows
        // that more tabs lie past it.
        function studioTabIntoView(strip, tab) {
          if (!strip) return;
          if (tab) {
            var ar = tab.getBoundingClientRect(), sr = strip.getBoundingClientRect();
            if (ar.left < sr.left || ar.right > sr.right) strip.scrollLeft += (ar.left - sr.left) - (sr.width - ar.width) / 2;
          }
          studioTabEdges(strip);
        }
        function studioTabEdges(strip) {
          var more = strip.scrollWidth - strip.clientWidth;
          $(strip).toggleClass('sf-more-l', more > 1 && strip.scrollLeft > 1)
            .toggleClass('sf-more-r', more > 1 && strip.scrollLeft < more - 1);
        }
        var studioTabStrips = '.studio-subtabs, .report-tabs, .studio-tabs .shiny-options-group';
        // The Report screen's tabs and Explore's view tabs on the open screen.
        function studioScreenTabsIntoView() {
          $('.screen.active .report-tabs').each(function() {
            studioTabIntoView(this, $(this).find('.report-tab.active')[0]); });
          $('.screen.active .studio-tabs .shiny-options-group').each(function() {
            studioTabIntoView(this, $(this).find('input:checked').closest('.radio-inline')[0]); });
        }
        document.addEventListener('scroll', function(e) {
          if (e.target && e.target.nodeType === 1 && $(e.target).is(studioTabStrips)) studioTabEdges(e.target);
        }, true);
        $(document).on('change', '.studio-tabs input[type=radio]', function() {
          var g = $(this).closest('.shiny-options-group')[0];
          setTimeout(function() { studioTabIntoView(g, $(g).find('input:checked').closest('.radio-inline')[0]); }, 0);
        });
        function studioLayoutFor(tab, nav) {
          var key = nav === 'plan' ? 'plan' : tab;
          var stage = studioStageOf(key);
          $('.studio-tab').removeClass('active').removeAttr('aria-current');
          if (stage) $('.studio-tab[data-stage=\"' + stage + '\"]').addClass('active').attr('aria-current', 'page');
          var sub = $('#studio_subtabs').empty().toggleClass('studio-subtabs-design', stage === 'design');
          var keys = stage ? studioStages[stage] : [];
          if (keys.length > 1) {
            keys.forEach(function(k) {
              var a = $('<a></a>').attr('href', '#' + k).attr('data-tab', k).text(studioNavLabel(k));
              if (k === key) a.addClass('active').attr('aria-current', 'page');
              sub.append(a);
            });
          }
          // The open tab is scrolled into view when a row of tabs is wider
          // than the screen, and so is the open tab of each row of tabs on
          // the screen.
          studioTabIntoView(sub[0], sub.find('a.active')[0]);
          studioScreenTabsIntoView();
          $('#studio_head_stage').text(studioNavLabel(key));
          $('.studio-shell').toggleClass('studio-strip', tab === 'design');
          studioSizeFrame();
        }
        // The icon strip scrolls in a short window, so an icon's label is
        // placed on the screen beside it, outside the strip.
        // Focus can scroll the strip after the event, and the strip can be
        // scrolled under the pointer, so the place is set again then.
        function studioTipPlace(a) {
          var r = a.getBoundingClientRect();
          a.style.setProperty('--sf-tip-y', (r.top + r.height / 2) + 'px');
        }
        $(document).on('mouseenter focusin', '.studio-sidebar .studio-nav-item a', function() {
          var a = this;
          studioTipPlace(a);
          requestAnimationFrame(function() { studioTipPlace(a); });
        });
        document.addEventListener('scroll', function(e) {
          if (!e.target || !e.target.classList || !e.target.classList.contains('studio-sidebar')) return;
          e.target.querySelectorAll('.studio-nav-item a:hover, .studio-nav-item a:focus').forEach(studioTipPlace);
        }, true);
        // The More menu in the head row.
        function studioMore(open) {
          var m = $('#studio_more_menu');
          if (open) m.removeAttr('hidden'); else m.attr('hidden', 'hidden');
          $('#studio_more_btn').attr('aria-expanded', open ? 'true' : 'false');
          if (open) m.find('a, button').first().focus();
        }
        $(document).on('click', '#studio_more_btn', function(e) {
          e.stopPropagation();
          studioMore($('#studio_more_menu').is('[hidden]'));
        });
        $(document).on('click', '#studio_more_menu a, #studio_more_menu button', function() { studioMore(false); });
        $(document).on('click', function(e) {
          if (!$(e.target).closest('.studio-more').length && !$('#studio_more_menu').is('[hidden]')) studioMore(false);
        });
        $(document).on('keydown', function(e) {
          if (e.key === 'Escape' && !$('#studio_more_menu').is('[hidden]')) { studioMore(false); $('#studio_more_btn').focus(); }
        });
        $(document).on('click', '.studio-more-new', function() {
          Shiny.setInputValue('start_new_btn', Date.now(), {priority: 'event'});
        });
        // The size class of the window, also sent to SurveyBuilder so its
        // layout follows Studio's window and not the frame's width.
        function studioSizeClass() {
          var w = window.innerWidth;
          return w < 600 ? 'phone' : w < 900 ? 'tablet' : w < 1280 ? 'laptop' : w < 1920 ? 'desktop' : 'large';
        }
        function studioSizeFrame() {
          var size = studioSizeClass();
          document.documentElement.setAttribute('data-size', size);
          var f = document.getElementById('design_frame');
          if (!f) return;
          try { f.contentWindow.postMessage({type: 'size', size: size}, location.origin); } catch (e) {}
          if (!$('#screen-design').hasClass('active')) return;
          // A frame with no box has not been laid out yet, and its top
          // would read as 0.
          var fr = f.getBoundingClientRect();
          if (!fr.width) return;
          var top = fr.top + window.scrollY;
          var bar = $('#studio_tabbar').is(':visible') ? $('#studio_tabbar').outerHeight() : 0;
          // The space the page keeps under the builder, its card's padding
          // and the main column's, so the page ends at the window's foot.
          // Measured from the boxes around the builder, none of whose sizes
          // depend on its own height.
          var scr = document.getElementById('screen-design');
          var main = document.querySelector('.studio-main');
          var below = scr.getBoundingClientRect().bottom - fr.bottom +
            parseFloat(getComputedStyle(scr).marginBottom || 0) +
            (main ? parseFloat(getComputedStyle(main).paddingBottom || 0) : 0) + 2;
          below = Math.max(below, 16);
          if (bar) below = 16;
          // A laptop window 768 px high left the editor about 330 px, too
          // short to edit in (finding 96). Wider than a phone, it keeps at
          // least 420 px where the window has room for that. A shorter
          // window, 573 px on a laptop, keeps the builder inside it, so the
          // page itself does not scroll.
          var room = window.innerHeight - top - bar - below;
          // A window shorter still, as a laptop at 125% with its toolbars,
          // gives the builder what is left down to 240 px, so the page does
          // not scroll around a builder that scrolls inside.
          var least = size === 'phone' ? 320 : room < 420 ? Math.max(240, Math.min(320, room)) : 420;
          var h = Math.max(room, least);
          f.style.height = h + 'px';
          // Anything else that still pushes the page past the window's foot
          // comes off the builder too.
          var over = document.documentElement.scrollHeight - window.innerHeight;
          var floor = least < 320 ? 200 : least;
          if (!bar && over > 0 && h > floor) f.style.height = Math.max(h - over, floor) + 'px';
        }
        var studioSizeTimer = null;
        window.addEventListener('resize', function() {
          clearTimeout(studioSizeTimer);
          studioSizeTimer = setTimeout(studioSizeFrame, 100);
        });
        $(function() {
          studioSizeFrame();
          $('#design_frame').on('load', studioSizeFrame);
          // The head above the builder grows when its outputs draw, which
          // can come after Design opens from the start screen, so the
          // builder is sized again whenever the head or the frame's width
          // changes. The height it sets does not depend on its own, so a
          // second pass sets the same value and the loop ends.
          if (window.ResizeObserver) {
            var ro = new ResizeObserver(function() {
              clearTimeout(studioSizeTimer);
              studioSizeTimer = setTimeout(studioSizeFrame, 50);
            });
            ['#studio_headrow', '#screen-design > .screen-head', '#design_warnings', '#design_frame'].forEach(function(q) {
              var e = document.querySelector(q);
              if (e) ro.observe(e);
            });
          }
        });
        $(document).on('shiny:connected', function() {
          Shiny.addCustomMessageHandler('studio-title', function(m) {
            document.title = m && m.title ? 'SurveyStudio | ' + m.title : 'SurveyStudio';
          });
          Shiny.addCustomMessageHandler('studio-loaded', function(m) {
            $('#demo_loading, #open_loading').text('');
          });
          // The Host test goes from the page to the web app, as a
          // respondent's answer does, and the reply comes back to Studio.
          Shiny.addCustomMessageHandler('sf_host_test', function(m) {
            var done = function(v) { v.url = m.url; Shiny.setInputValue('host_test_result', v, { priority: 'event' }); };
            fetch(m.url, { method: 'POST', redirect: 'follow',
                           headers: { 'Content-Type': 'text/plain;charset=utf-8' },
                           body: JSON.stringify(m.body) })
              .then(function(r) { return r.text(); })
              .then(function(t) {
                var reply;
                try { reply = JSON.parse(t); } catch (e) { reply = { status: 'error', message: 'The web app did not reply as the surveyframe collector does.' }; }
                done({ ok: true, reply: reply });
              })
              .catch(function(e) { done({ ok: false, error: String(e) }); });
          });
        });
        $(document).on('click', '[data-host-step]', function() {
          setTimeout(function() {
            var b = document.getElementById('host_test_btn');
            if (b) { b.scrollIntoView({block: 'center'}); b.focus({preventScroll: true}); }
          }, 350);
        });
        $(document).on('click', '#start_demo_btn', function() { $('#demo_loading').text('Loading the demo'); });
        $(document).on('change', '#instr_file', function() { $('#open_loading').text('Opening your file'); });
        function studioFromHash() {
          var key = location.hash.replace(/^#/, '');
          if (key === 'plan') return {tab: 'design', nav: 'plan'};
          if (key === 'preview') return {tab: 'preview', nav: null};
          return $('#screen-' + key).length ? {tab: key, nav: null} : null;
        }
        window.addEventListener('popstate', function(e) {
          var s = (e.state && e.state.tab) ? e.state : studioFromHash();
          if (s) studioShowScreen(null, s.tab, s.nav, true);
        });
        // Times are shown in the reader's own time zone.
        $(document).on('shiny:connected', function() {
          Shiny.setInputValue('sf_tz_offset', new Date().getTimezoneOffset());
        });
        // A fragment in the address opens that screen, as a pick does.
        $(document).on('shiny:connected', function() {
          var s = studioFromHash();
          if (s) { studioPicked = true; studioShowScreen(null, s.tab, s.nav, true); }
        });
        $(document).on('click', '[data-nav=\"plan\"]', function(e) {
          e.preventDefault();
          studioPicked = true;
          studioShowScreen($(this), 'design', 'plan');
        });

        // The Report screen's local tabs: arrows move between them, as a
        // tablist does, and a pane is only hidden, so its choices stay.
        function studioReportTab(id) {
          $('.report-tab').each(function() {
            var on = $(this).data('rtab') === id;
            $(this).toggleClass('active', on).attr('aria-selected', on ? 'true' : 'false')
              .attr('tabindex', on ? '0' : '-1');
          });
          $('.report-pane').each(function() { $(this).toggleClass('active', this.id === 'rpane-' + id); });
          studioTabIntoView($('.report-tabs')[0], $('.report-tab.active')[0]);
          $(window).trigger('resize');
        }
        $(document).on('click', '[data-rtab]', function() { studioReportTab($(this).data('rtab')); });
        // The server picks the tab that fits the data: Reproduce and register
        // before any responses, Interpret once they load.
        Shiny.addCustomMessageHandler('studio-report-tab', function(m) {
          if (m && m.tab) studioReportTab(m.tab);
        });
        $(document).on('keydown', '.report-tab', function(e) {
          if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return;
          var tabs = $('.report-tab'), k = tabs.index(this) + (e.key === 'ArrowRight' ? 1 : -1);
          var next = tabs.eq((k + tabs.length) % tabs.length);
          studioReportTab(next.data('rtab')); next.focus(); e.preventDefault();
        });
        // A PDF in the browser build: the server sends the report as a print
        // view, kept here as a page of its own, and the Open print view link
        // in the dialog opens it in a new tab, where it calls the browser's
        // print dialog. The link is pressed by the person, so no pop-up
        // blocker stops the tab.
        Shiny.addCustomMessageHandler('sf-print-view', function(m) {
          if (window.sfPrintUrl) URL.revokeObjectURL(window.sfPrintUrl);
          window.sfPrintUrl = URL.createObjectURL(new Blob([m.html], {type: 'text/html'}));
        });
        $(document).on('click', 'a.sf-print-open', function(e) {
          if (!window.sfPrintUrl) { e.preventDefault(); return; }
          this.href = window.sfPrintUrl;
        });

        // A gate that names the next stage replaces the screen's body, so no
        // editor sits live under it. A gate that only warns, such as
        // Preview's validation list, leaves the body shown.
        function studioGate(el) {
          if (!el) return;
          var scr = $(el).addClass('screen-gate').closest('.screen');
          scr.toggleClass('screen-gated', $(el).find('.next-stage').length > 0);
        }
        $(document).on('shiny:value', function(e) {
          if (/_gate$/.test(e.name)) setTimeout(function() { studioGate(document.getElementById(e.name)); }, 0);
        });
        // On a phone a table of 5 columns or fewer reads as stacked cards,
        // each cell under its column's name. A wider table keeps its rows
        // and scrolls sideways, and so does a result table, as an APA table
        // does: as cards it shrank to its widest cell.
        function studioStackTables() {
          $('.studio-main table').each(function() {
            var t = $(this);
            if (t.hasClass('sf-result-table')) return;
            var heads = t.find('thead th').map(function() { return $(this).text().trim(); }).get();
            if (!heads.length || heads.length > 5) return;
            t.addClass('sf-stack');
            t.find('tbody tr').each(function() {
              $(this).children('td').each(function(i) {
                if (!this.hasAttribute('data-label')) this.setAttribute('data-label', heads[i] || '');
              });
            });
          });
        }
        // The first primary action that shows on the open screen moves to
        // the bottom of a phone screen, so each screen has 1 such button.
        function studioDock() {
          $('.sf-dock').removeClass('sf-dock');
          document.documentElement.style.removeProperty('--sf-dock-space');
          if (!window.matchMedia('(max-width: 599px)').matches) return;
          var all = $('.screen.active .sf-primary').filter(function() {
            return this.id !== 'design_save' && !this.disabled &&
              this.getClientRects().length > 0 && !$(this).closest('.modal, #studio_start').length;
          });
          var pick = all.filter('[data-dock=first]').first();
          if (!pick.length) pick = all.first();
          pick.addClass('sf-dock');
          // The content below ends clear of the docked button, however
          // tall its label wraps: the space it keeps runs from the
          // button's top edge to the foot of the window, and 16 px more.
          if (pick.length) {
            var top = pick[0].getBoundingClientRect().top;
            document.documentElement.style.setProperty('--sf-dock-space',
              Math.ceil(window.innerHeight - top + 16) + 'px');
          }
        }
        function studioPhoneTidy() {
          studioStackTables(); studioDock();
          $(studioTabStrips).each(function() { studioTabEdges(this); });
        }
        $(document).on('shiny:value shiny:conditional', function() { setTimeout(studioPhoneTidy, 0); });
        $(document).on('click', '[data-tab]', function() { setTimeout(studioPhoneTidy, 50); });
        $(window).on('resize', function() { setTimeout(function() { studioDock(); studioScreenTabsIntoView(); }, 0); });
        $(function() { setTimeout(studioPhoneTidy, 0); });

        // The shared format toolbar and citation picker
        // on Studio's long text fields, shown on focus and hidden on blur. Each
        // field opts in with data-cite, its label. The
        // references are the open instrument's only, sent by the server, so a
        // report never cites a source the .sframe does not record.
        window.studioRefs = []; window.studioKnownKeys = []; window.studioPickers = {};
        Shiny.addCustomMessageHandler('studio-refs', function(m) {
          window.studioRefs = m.refs || []; window.studioKnownKeys = m.known || [];
          window.studioBuiltinRefs = m.builtin || [];
          if (window.SurveyframeCitationPicker) SurveyframeCitationPicker.updateReferences(window.studioRefs);
        });
        function studioAttachPickers(root) {
          var P = window.SurveyframeCitationPicker;
          if (!P || !root) return;
          $(root).find('textarea[data-cite]').each(function() {
            var old = window.studioPickers[this.id];
            if (old) { if (old.element === this) return; old.destroy(); }
            window.studioPickers[this.id] = P.attach(this, function() { return window.studioRefs; }, {
              label: $(this).attr('data-cite'),
              alwaysPreview: this.hasAttribute('data-preview-label'),
              previewLabel: $(this).attr('data-preview-label'),
              previewRefs: function() { return window.studioBuiltinRefs || []; },
              knownKeys: function() { return window.studioKnownKeys; },
              onManage: function() { $('.studio-nav-item [data-tab=\"references\"]').first().click(); }
            });
          });
        }
        $(document).on('shiny:value', function(e) {
          setTimeout(function() { studioAttachPickers(document.getElementById(e.name)); }, 0);
        });
        $(function() { studioAttachPickers(document.body); });
        // A box the server empties or fills (Clear saved interpretations)
        // fires jQuery's change, where the preview listened for typing only,
        // so How it reads in the report kept the cleared text.
        $(document).on('change', 'textarea[data-cite]', function() {
          var h = window.studioPickers[this.id];
          if (h && h.check) h.check();
        });
        // A dialog is not an output, so its fields attach when it opens.
        $(document).on('shown.bs.modal', function(e) { studioAttachPickers(e.target); });

        // A report section with nothing to show: its switch is off and
        // disabled, with the reason under it. m maps an input id to a reason,
        // or to null when the section can be shown.
        Shiny.addCustomMessageHandler('studio-rpt-sections', function(m) {
          Object.keys(m).forEach(function(id) {
            var box = document.getElementById(id);
            if (!box) return;
            var wrap = $(box).closest('.checkbox');
            wrap.find('.rpt-why').remove();
            var why = m[id];
            box.disabled = !!why;
            wrap.toggleClass('rpt-off', !!why);
            if (why) wrap.append($('<span class=\"hint rpt-why\"></span>').text(why));
          });
        });
        // The main pane's width, for charts drawn to fit it. A change under
        // 120 px is ignored: a scrollbar appearing when a research question
        // opens narrows the pane by about 15 px, and redrawing the charts
        // then rebuilt the list and closed the question again.
        $(function() {
          var main = document.querySelector('.studio-main');
          if (!main || !window.ResizeObserver) return;
          var last = 0;
          new ResizeObserver(function() {
            var px = main.clientWidth;
            if (px && Math.abs(px - last) >= 120 && window.Shiny && Shiny.setInputValue) {
              last = px;
              Shiny.setInputValue('sf_main_px', Math.round(px / 80) * 80);
            }
          }).observe(main);
        });
        // A research question left open stays open when its list is
        // rebuilt, as when results are recomputed.
        // A result's chart is drawn when its place is opened or scrolled
        // into view. The page asks once, and the server sends the chart
        // for every place that shows the same result.
        (function() {
          var seen = [];
          // Shiny sends 1 value of an input per tick, so asks made together
          // go 1 at a time and none is lost.
          var studioChartQueue = [], studioChartSending = false;
          function studioSendChartWant() {
            if (studioChartSending || !studioChartQueue.length) return;
            studioChartSending = true;
            var w = studioChartQueue.shift();
            Shiny.setInputValue('sf_chart_want', {k: w.k, gen: w.gen, at: Date.now()}, {priority: 'event'});
            setTimeout(function() { studioChartSending = false; studioSendChartWant(); }, 60);
          }
          function studioWantChart(slot) {
            if (!slot || slot.getAttribute('data-drawn') === 'true' ||
                slot.getAttribute('data-asked') === 'true') return;
            slot.setAttribute('data-asked', 'true');
            studioChartQueue.push({k: slot.getAttribute('data-k'), gen: slot.getAttribute('data-gen')});
            studioSendChartWant();
          }
          var io = ('IntersectionObserver' in window) ? new IntersectionObserver(function(entries) {
            entries.forEach(function(en) {
              if (en.isIntersecting) { io.unobserve(en.target); studioWantChart(en.target); }
            });
          }, {rootMargin: '200px'}) : null;
          function studioWatchCharts() {
            if (!io) return;
            document.querySelectorAll('.sf-chart-slot[data-drawn=false]').forEach(function(slot) {
              if (seen.indexOf(slot) >= 0) return;
              seen.push(slot);
              io.observe(slot);
            });
            seen = seen.filter(function(slot) { return document.body.contains(slot); });
          }
          function studioChartButton() {
            var b = document.createElement('button');
            b.type = 'button';
            b.className = 'btn sf-secondary sf-show-chart';
            b.textContent = 'Show chart';
            return b;
          }
          $(document).on('click', '.sf-show-chart', function() {
            studioWantChart(this.closest('.sf-chart-slot'));
          });
          $(document).on('shiny:value', function() { setTimeout(studioWatchCharts, 0); });
          Shiny.addCustomMessageHandler('sf-chart', function(m) {
            document.querySelectorAll('.sf-chart-slot').forEach(function(slot) {
              if (slot.getAttribute('data-k') !== String(m.k) ||
                  slot.getAttribute('data-gen') !== String(m.gen)) return;
              slot.innerHTML = m.html;
              slot.setAttribute('data-drawn', 'true');
              slot.removeAttribute('data-asked');
              if (io) io.unobserve(slot);
            });
          });
          Shiny.addCustomMessageHandler('sf-chart-reset', function(m) {
            var reopen = [];
            document.querySelectorAll('.sf-chart-slot[data-drawn=true]').forEach(function(slot) {
              if (slot.getAttribute('data-gen') === String(m.gen)) reopen.push(slot);
              slot.setAttribute('data-drawn', 'false');
              slot.removeAttribute('data-asked');
              slot.innerHTML = '';
              slot.appendChild(studioChartButton());
              seen = seen.filter(function(s) { return s !== slot; });
            });
            studioWatchCharts();
            // A chart the reader had open is drawn again at the new width,
            // where only the charts in view were, and the rest stayed shut.
            reopen.forEach(studioWantChart);
          });
        })();
        window.studioOpenRQ = {};
        document.addEventListener('toggle', function(e) {
          var d = e.target;
          if (d && d.matches && d.matches('details[data-rq]')) studioOpenRQ[d.getAttribute('data-rq')] = d.open;
        }, true);
        $(document).on('shiny:value', function(e) {
          if (/^sf_interp_more_/.test(e.name)) {
            setTimeout(function() {
              document.querySelectorAll('#' + e.name + ' details[data-rq]').forEach(function(d) {
                if (studioOpenRQ[d.getAttribute('data-rq')]) d.open = true;
              });
            }, 0);
            return;
          }
          if (e.name !== 'export_interpretations_ui') return;
          // A redraw keeps what is in each box, and the cursor, so text typed
          // since the server last heard it is never lost.
          var kept = {}, focus = null, act = document.activeElement;
          document.querySelectorAll('#export_interpretations_ui textarea[id]').forEach(function(t) {
            kept[t.id] = t.value;
            if (t === act) focus = {id: t.id, start: t.selectionStart, end: t.selectionEnd};
          });
          setTimeout(function() {
            document.querySelectorAll('#export_interpretations_ui details[data-rq]').forEach(function(d) {
              if (studioOpenRQ[d.getAttribute('data-rq')]) d.open = true;
            });
            Object.keys(kept).forEach(function(id) {
              var t = document.getElementById(id);
              if (!t || t.value === kept[id]) return;
              t.value = kept[id];
              t.dispatchEvent(new Event('input', {bubbles: true}));
            });
            if (focus) {
              var t = document.getElementById(focus.id);
              if (t) { t.focus(); try { t.setSelectionRange(focus.start, focus.end); } catch (err) {} }
            }
          }, 0);
        });
        // The Interpret card's status follows the text as it is typed.
        // Written waits for the text to be in the saved file: `kept` holds
        // what R last saved for each box, and until it matches the status
        // reads Saving.
        var studioInterpKept = {};
        function studioInterpStatus(card) {
          var ta = card.querySelector('textarea');
          var st = card.querySelector('.sf-interp-status');
          if (!ta || !st) return;
          var text = ta.value.trim();
          var kept = ta.id in studioInterpKept ? studioInterpKept[ta.id] : ta.defaultValue.trim();
          if (text && kept !== text) {
            st.setAttribute('data-written', 'saving');
            st.textContent = kept === false ? 'Not saved on this computer' : 'Saving';
            return;
          }
          var n = (text.match(/[.!?](\\s|$)/g) || []).length;
          if (text && n < 1) n = 1;
          st.setAttribute('data-written', text ? 'true' : 'false');
          st.textContent = text ? ('Written \\u00b7 ' + n + (n === 1 ? ' sentence' : ' sentences')) : 'Not written yet';
        }
        $(document).on('input change', '#export_interpretations_ui .sf-interp-card textarea', function() {
          if (studioInterpKept[this.id] === false) delete studioInterpKept[this.id];
          studioInterpStatus(this.closest('.sf-interp-card'));
        });
        Shiny.addCustomMessageHandler('studio-interp-kept', function(m) {
          document.querySelectorAll('#export_interpretations_ui .sf-interp-card').forEach(function(card) {
            var ta = card.querySelector('textarea');
            if (!ta || !(ta.id in m.text)) return;
            studioInterpKept[ta.id] = m.ok ? m.text[ta.id] : false;
            studioInterpStatus(card);
          });
        });
        Shiny.addCustomMessageHandler('surveyframe-launch-tab', studioLaunchScreen);

        // The Design screen holds the SurveyBuilder in an iframe on this
        // origin. Each side takes a message only from the other window, on
        // the same origin. Studio keeps the open instrument's text, for the
        // builder to ask for once it has loaded.
        var studioDesignText = null;
        // The builder mode Design should show, sent again once the builder
        // has loaded, since a click can come first.
        var studioDesignMode = 'build';
        function studioDesignSetMode(mode) {
          studioDesignMode = mode;
          // The head's title names the mode, as the sidebar entry does.
          $('#design_title').text(mode === 'analyse' ? 'Plan' : 'Design');
          studioDesignPost({type: 'mode', mode: mode});
        }
        $(document).on('click', '#design_undo, #design_redo, #design_save', function() {
          studioDesignPost({type: 'command', command: this.id.replace('design_', '')});
        });
        // The builder runs in the Design frame, or in a tab of its own opened
        // from the Design head. While that tab is open, it is the builder
        // Studio talks to, and the frame waits behind a note.
        var studioDesignWin = null, studioDesignWatch = null;
        function studioDesignTarget() {
          if (studioDesignWin && !studioDesignWin.closed) return studioDesignWin;
          var f = document.getElementById('design_frame');
          return f ? f.contentWindow : null;
        }
        function studioDesignPost(msg) {
          var t = studioDesignTarget();
          if (t) t.postMessage(msg, location.origin);
        }
        function studioDesignSendText() {
          if (studioDesignProblem) {
            studioDesignPost({type: 'sframe-blocked', message: studioDesignProblem});
          } else if (studioDesignText) {
            studioDesignPost({type: 'sframe', text: studioDesignText});
          }
          studioDesignPost({type: 'mode', mode: studioDesignMode});
          studioPlanStatePost();
          if (typeof studioBrowserMissing !== 'undefined' && studioBrowserMissing.length) studioDesignPost({type: 'browser-missing', pkgs: studioBrowserMissing});
        }
        // Whether the plan is a draft or fixed, for the builder: a draft's
        // edits come to Studio by themselves.
        var studioPlanState = null;
        function studioPlanStatePost() {
          if (!studioPlanState || !studioPlanState.settled) return;
          studioDesignPost({type: 'plan-state', fixed: studioPlanState.fixed === true, has_open: !!studioDesignText});
        }
        Shiny.addCustomMessageHandler('surveyframe-plan-state', function(m) {
          studioPlanState = m;
          studioPlanStatePost();
        });
        // The tab has closed: the frame comes back holding what Studio has
        // open, which includes every save made from the tab.
        function studioDesignBack() {
          if (studioDesignWatch) clearInterval(studioDesignWatch);
          studioDesignWatch = null;
          studioDesignWin = null;
          $('#design_tab_note').prop('hidden', true);
          $('#design_frame').show();
          studioBuilderDirty = false;
          Shiny.setInputValue('design_dirty', false);
          $('#design_unsaved').hide();
          $('#design_saved').show();
          $('#design_newtab').prop('disabled', false);
          studioDesignSendText();
          if (typeof studioSizeFrame === 'function') studioSizeFrame();
        }
        $(document).on('click', '#design_newtab', function() {
          if (studioDesignWin && !studioDesignWin.closed) { studioDesignWin.focus(); return; }
          var f = document.getElementById('design_frame');
          if (!f || studioBuilderDirty) return;
          var w = window.open(f.getAttribute('src') + '&window=tab', 'surveyframe_design');
          if (!w) { $('#design_tab_blocked').prop('hidden', false); return; }
          $('#design_tab_blocked').prop('hidden', true);
          studioDesignWin = w;
          $('#design_frame').hide();
          $('#design_tab_note').prop('hidden', false);
          studioDesignWatch = setInterval(function() {
            if (!studioDesignWin || studioDesignWin.closed) studioDesignBack();
          }, 700);
        });
        $(document).on('click', '#design_tab_back', function() {
          if (studioDesignWin && !studioDesignWin.closed) studioDesignWin.close();
          else studioDesignBack();
        });
        $(document).on('click', '#design_tab_focus', function() {
          if (studioDesignWin && !studioDesignWin.closed) studioDesignWin.focus();
        });
        window.addEventListener('message', function(e) {
          var src = studioDesignTarget();
          if (!src || e.source !== src || e.origin !== location.origin) return;
          var d = e.data || {};
          if (d.type === 'need-sframe') {
            studioBlankSent = false;
            if (studioDesignProblem) {
              studioDesignPost({type: 'sframe-blocked', message: studioDesignProblem});
            } else if (studioDesignText) {
              studioDesignPost({type: 'sframe', text: studioDesignText});
            }
            studioDesignPost({type: 'mode', mode: studioDesignMode});
            studioPlanStatePost();
            if (typeof studioBrowserMissing !== 'undefined' && studioBrowserMissing.length) studioDesignPost({type: 'browser-missing', pkgs: studioBrowserMissing});
            if (studioDesignTry) studioDesignPost({type: 'centre-mode', mode: 'try'});
          } else if (d.type === 'centre-mode') {
            studioDesignTry = d.mode === 'try';
          } else if (d.type === 'sample-size') {
            Shiny.setInputValue('builder_sample_size', d, {priority: 'event'});
          } else if (d.type === 'sframe' && typeof d.text === 'string') {
            Shiny.setInputValue(d.auto === true ? 'builder_draft' : 'builder_sframe', d.text, {priority: 'event'});
          } else if (d.type === 'sframe-amend') {
            // The own tab answered the amendment question. null is Cancel.
            Shiny.setInputValue('builder_amend_answer',
              {answer: (d.answer && typeof d.answer === 'object') ? d.answer : null, at: Date.now()},
              {priority: 'event'});
          } else if (d.type === 'dirty') {
            studioBuilderDirty = d.dirty === true;
            if (!studioBlankSent || d.dirty !== true) Shiny.setInputValue('design_dirty', d.dirty === true);
            $('#design_unsaved').toggle(d.dirty === true);
            $('#design_saved').toggle(d.dirty !== true);
            // Unsaved edits in the frame would not reach a new tab, so the
            // tab opens once they are saved.
            if (!studioDesignWin) $('#design_newtab').prop('disabled', d.dirty === true);
          } else if (d.type === 'state') {
            if (d.items === 0) studioBlankSent = false;
            if (typeof d.items === 'number' && !studioBlankSent) Shiny.setInputValue('design_has_draft', d.items > 0);
            $('#design_undo').prop('disabled', d.undo !== true);
            $('#design_redo').prop('disabled', d.redo !== true);
            $('#design_save').prop('disabled', d.saveDisabled === true);
            if (d.dirty !== true && typeof d.label === 'string' && d.label) {
              $('#design_saved').text(d.label);
              // The phone shows only the short word, so an empty new
              // questionnaire reads No changes there too, never Saved.
              $('#design_saved').attr('data-short', d.label === 'No changes' ? 'No changes' : 'Saved');
            }
          } else if (d.type === 'goto' && (d.screen === 'host' || d.screen === 'collect' || d.screen === 'references')) {
            // The builder's Google Sheets and References tabs and the picker's
            // Manage references open Studio's own screen.
            studioPicked = true;
            studioShowScreen(null, d.screen);
          } else if (d.type === 'goto' && d.screen === 'plan') {
            // The builder's canvas offers Plan as the next step,
            // and the sidebar's Plan entry picks the mode.
            studioPicked = true;
            $('.studio-nav a[data-nav=\"plan\"]').click();
          }
        });
        // An instrument Studio cannot send leaves the builder unable to save,
        // so nothing it holds replaces that instrument and its history.
        var studioDesignProblem = null;
        Shiny.addCustomMessageHandler('surveyframe-design-sframe', function(m) {
          studioDesignText = m.text || null;
          if (studioDesignText) studioBlankSent = false;
          studioDesignProblem = m.problem || null;
          if (studioDesignProblem) {
            studioDesignPost({type: 'sframe-blocked', message: studioDesignProblem});
          } else if (!m.from_builder && studioDesignText) {
            studioDesignPost({type: 'sframe', text: studioDesignText});
          } else if (studioDesignText) {
            // The builder holds this content. Its references can still be
            // newer here, since they are added on the References screen.
            try { studioDesignPost({type: 'references', refs: JSON.parse(studioDesignText).references || []}); } catch (e) {}
          }
        });
        // Studio dropped the open questionnaire, so the builder starts blank.
        // studioBlankSent is true until the builder reports that it has.
        var studioBlankSent = false;
        Shiny.addCustomMessageHandler('surveyframe-design-blank', function(m) {
          studioDesignText = null;
          studioDesignProblem = null;
          // The builder answers later, on a slow phone by a second or more.
          // Until it does, its last report is about the dropped questionnaire,
          // and Start a new questionnaire warned of changes that did not exist.
          studioBlankSent = true;
          Shiny.setInputValue('design_dirty', false);
          Shiny.setInputValue('design_has_draft', false);
          studioDesignPost({type: 'blank'});
        });
        // Packages the browser build lacks, for the builder's method notes.
        var studioBrowserMissing = [];
        Shiny.addCustomMessageHandler('surveyframe-browser-missing', function(m) {
          studioBrowserMissing = (m && m.pkgs) || [];
          studioDesignPost({type: 'browser-missing', pkgs: studioBrowserMissing});
        });
        Shiny.addCustomMessageHandler('surveyframe-sample-size', function(m) {
          m.type = 'sample-size-result'; studioDesignPost(m);
        });
        // Changes that are in no written file: the builder's unsaved edits,
        // or a save that stayed in this session. Leaving the page then
        // asks first: tab close, reload and Quit SurveyStudio.
        var studioWritten = true, studioBuilderDirty = false, studioQuitting = false;
        window.studioUnwritten = function() {
          return !studioWritten || studioBuilderDirty ||
            !!document.querySelector('.sf-interp-status[data-written=\"saving\"]');
        };
        Shiny.addCustomMessageHandler('surveyframe-written', function(m) {
          studioWritten = m.written === true;
        });
        window.addEventListener('beforeunload', function(e) {
          if (studioQuitting || !window.studioUnwritten()) return;
          e.preventDefault();
          e.returnValue = '';
        });
        $(document).on('click', '#studio_quit', function() {
          Shiny.setInputValue('studio_quit', {unwritten: window.studioUnwritten(), at: Date.now()}, {priority: 'event'});
        });
        Shiny.addCustomMessageHandler('surveyframe-stopped', function(m) {
          studioQuitting = true;
          if (studioDesignWin && !studioDesignWin.closed) studioDesignWin.close();
          document.title = 'SurveyStudio has stopped';
          document.body.innerHTML = '<main style=\"max-width: 36em; margin: 15vh auto; padding: 0 24px; font-family: system-ui, sans-serif;\">' +
            '<h1 style=\"font-size: 24px;\">SurveyStudio has stopped</h1>' +
            '<p>R is no longer serving SurveyStudio. You can close this tab.</p></main>';
        });
        // A save from the builder in its own tab that needs an amendment:
        // the tab asks the question as well, so its user need not come back.
        Shiny.addCustomMessageHandler('surveyframe-amend-needed', function(m) {
          if (studioDesignWin && !studioDesignWin.closed) {
            studioDesignWin.postMessage({type: 'amend-needed', info: m}, location.origin);
          }
        });
        Shiny.addCustomMessageHandler('surveyframe-design-saved', function(m) {
          studioDesignPost({type: 'sframe-saved', ok: m.ok, message: m.message, label: m.label || '', created_at: m.created_at || '', auto: m.auto === true});
        });

        Shiny.addCustomMessageHandler('surveyframe-switch-tab', function(tab) {
          if (tab === 'preview') { studioShowScreen(null, tab); return; }
          var link = $('[data-tab=\"' + tab + '\"]');
          if (link.length === 0) return;
          studioShowScreen(link, tab);
        });

        // Copies a whole result-canvas block (title, badges, APA line,
        // table, chart, decision rule, and the interpretation as currently
        // typed) as one rich-text unit, so pasting into Word/LibreOffice/
        // Google Docs brings the table and chart image over instead of a
        // flat text dump. Built client-side from the live DOM (not from a
        // string baked in at render time) so the interpretation textarea's
        // current value is included even though it was typed after the
        // page loaded.
        // Copy buttons on Collect: a field's value, or the text of the file
        // that a download link serves.
        $(document).on('click', '.sf-copy', function() {
          var btn = this, label = btn.textContent;
          var done = function() {
            btn.textContent = 'Copied';
            setTimeout(function() { btn.textContent = label; }, 1400);
          };
          var field = btn.getAttribute('data-copy-input');
          if (field) {
            var el = field === '__access' ? document.querySelector('.sf-access-code input') : document.getElementById(field);
            var value = el ? (el.value || '').trim() : '';
            if (value && navigator.clipboard) navigator.clipboard.writeText(value).then(done);
            return;
          }
          var link = document.getElementById(btn.getAttribute('data-copy-href') || '');
          var href = link ? link.getAttribute('href') : '';
          if (!href || href === '#' || !navigator.clipboard) return;
          var text = fetch(href).then(function(r) { return r.text(); });
          if (window.ClipboardItem && navigator.clipboard.write) {
            var blob = text.then(function(t) { return new Blob([t], {type: 'text/plain'}); });
            navigator.clipboard.write([new ClipboardItem({'text/plain': blob})]).then(done, function() {
              text.then(function(t) { return navigator.clipboard.writeText(t); }).then(done);
            });
          } else {
            text.then(function(t) { return navigator.clipboard.writeText(t); }).then(done);
          }
        });
        // An access code made in the page: 12 letters and digits that are
        // not easily mistaken for each other. Nothing here reaches R.
        function studioCodeStrong(v) {
          v = v.replace(/[\\s-]/g, '');
          return v.length >= 8 && /[a-z]/i.test(v) && /[0-9]/.test(v);
        }
        $(document).on('click', '.sf-access-make', function() {
          var set = 'ACDEFGHJKMNPQRTUVWXY34679', out = '';
          while (!studioCodeStrong(out)) {
            out = '';
            while (out.length < 12) {
              var r = crypto.getRandomValues(new Uint8Array(1))[0];
              if (r < 250) out += set.charAt(r % 25);
            }
          }
          $('.sf-access-code input').val(out.replace(/(.{4})(?=.)/g, '$1-')).trigger('input');
        });
        $(document).on('input', '.sf-access-code input', function() {
          $('.sf-access-weak').text(!this.value || studioCodeStrong(this.value) ? '' :
            'This code is short enough to guess. Use 8 characters or more, with letters and digits.');
        });
        window.studioCopyResultBlock = function(btn) {
          var block = btn.closest('.result-canvas-block');
          if (!block) return;
          var clone = block.cloneNode(true);
          var cloneBtn = clone.querySelector('.studio-copy-btn');
          if (cloneBtn) cloneBtn.remove();
          var ta = block.querySelector('textarea');
          var taClone = clone.querySelector('textarea');
          if (ta && taClone) {
            var div = document.createElement('div');
            div.style.whiteSpace = 'pre-wrap';
            div.textContent = ta.value || '';
            taClone.parentNode.replaceChild(div, taClone);
          }
          var html = '<div>' + clone.innerHTML + '</div>';
          var text = clone.textContent || '';
          var restore = function() {
            var t = btn.textContent;
            btn.textContent = 'Copied';
            setTimeout(function() { btn.textContent = t; }, 1400);
          };
          if (window.ClipboardItem && navigator.clipboard && navigator.clipboard.write) {
            var item = new ClipboardItem({
              'text/html': new Blob([html], {type: 'text/html'}),
              'text/plain': new Blob([text], {type: 'text/plain'})
            });
            navigator.clipboard.write([item]).then(restore, function() {
              navigator.clipboard.writeText(text).then(restore);
            });
          } else {
            navigator.clipboard.writeText(text).then(restore);
          }
        };
      ")),
      # The browser build answers every request from its service worker. A
      # fetch of a download address returns the file, but Chrome cancelled
      # the same address pressed as a link, so no file arrived. In the
      # browser build, whose app runs under an app_ address, Studio fetches
      # a pressed download itself and saves the file from memory.
      tags$script(HTML("
        function sfDownloadName(res, fallback) {
          var cd = res.headers.get('content-disposition') || '';
          var parts = cd.split(';');
          var plain = '', coded = '';
          for (var i = 0; i < parts.length; i++) {
            var p = parts[i].trim();
            var eq = p.indexOf('=');
            if (eq < 0) continue;
            var key = p.slice(0, eq).trim().toLowerCase();
            var val = p.slice(eq + 1).trim().replace(/^\"|\"$/g, '');
            if (key === 'filename*') coded = val.slice(val.indexOf(\"''\") + 2);
            if (key === 'filename') plain = val;
          }
          if (coded) { try { return decodeURIComponent(coded); } catch (e) {} }
          return plain || fallback;
        }
        function sfSaveDownload(a) {
          a.classList.add('sf-downloading');
          a.setAttribute('aria-busy', 'true');
          return fetch(a.href).then(function(res) {
            if (!res.ok) throw new Error('the app answered ' + res.status);
            var name = sfDownloadName(res, a.id || 'download');
            return res.blob().then(function(blob) {
              var url = URL.createObjectURL(blob);
              var t = document.createElement('a');
              t.href = url;
              t.download = name;
              t.style.display = 'none';
              document.body.appendChild(t);
              t.click();
              setTimeout(function() { URL.revokeObjectURL(url); t.remove(); }, 60000);
            });
          }).catch(function(err) {
            if (window.Shiny && Shiny.notifications) {
              Shiny.notifications.show({type: 'error', duration: 8000,
                html: 'The file did not download (' + err.message + '). Press the button again.'});
            }
          }).then(function() {
            a.classList.remove('sf-downloading');
            a.removeAttribute('aria-busy');
          });
        }
        if (location.pathname.indexOf('/app_') >= 0) {
          document.addEventListener('click', function(ev) {
            var a = ev.target && ev.target.closest && ev.target.closest('a.shiny-download-link');
            if (!a) return;
            var href = a.getAttribute('href');
            if (!href || href === '#' || a.classList.contains('disabled')) return;
            ev.preventDefault();
            ev.stopPropagation();
            if (a.classList.contains('sf-downloading')) return;
            sfSaveDownload(a);
          }, true);
        }
      ")),

      # Design (0.4.3): the SurveyBuilder, served from this origin, in an
      # iframe. A save in it becomes the open instrument.
      tags$div(id = "screen-design", class = screen_class("design"),
        tags$div(class = "screen-head",
          tags$h2(class = "screen-title", id = "design_title", "Design"),
          uiOutput("design_status", inline = TRUE),
          # The builder reports its save state, undo and redo,
          # and this row holds them, with Save to Studio at the far right.
          # data-short is the word a phone shows beside a dot, in place of
          # the full text, which screen readers still read.
          tags$span(id = "design_saved", class = "hint design-save-state", `data-short` = "Saved",
                    "Saved"),
          tags$span(id = "design_unsaved", class = "hint design-save-state", `data-short` = "Unsaved",
                    style = "display: none;", "Unsaved changes"),
          tags$div(class = "design-actions",
            # Preview is Design's Try it now,
            # so the step to Collect it offered sits here, before undo, and
            # Save to Studio stays at the far right.
            tags$a(href = "#collect", `data-tab` = "collect", id = "design_share",
                   class = "btn sf-secondary", "Share this survey"),
            # The builder as a page of its own, which a screen reader or a
            # browser automation tool reads without entering a frame.
            tags$button(type = "button", id = "design_newtab", class = "btn sf-tertiary design-newtab",
              title = "Open in new tab: the editor in a new browser tab. Save to Studio first.",
              "Open in new tab"),
            tags$button(type = "button", id = "design_undo", class = "btn sf-tertiary design-hist",
              title = "Undo (Ctrl+Z)", `aria-label` = "Undo", disabled = NA, HTML("&#8630;")),
            tags$button(type = "button", id = "design_redo", class = "btn sf-tertiary design-hist",
              title = "Redo (Ctrl+Y)", `aria-label` = "Redo", disabled = NA, HTML("&#8631;")),
            # Download .sframe writes the file through the browser, the
            # step that keeps a save made in this session only.
            uiOutput("design_dl_ui", inline = TRUE),
            tags$button(type = "button", id = "design_save", class = "btn btn-primary sf-primary",
              title = "Save to Studio (Ctrl+S): make this survey the questionnaire Studio has open",
              HTML("Save<span class=\"save-long\"> to Studio</span>")))),
        # What a respondent may skip, as validate_sframe() notes it: no
        # required question, or an optional screening question. Below the
        # head row, so the whole sentence shows on every window size.
        uiOutput("design_warnings"),
        # The cue to the pre-analysis plan: the
        # plan is written here, and exported from the Report screen.
        tags$p(class = "hint design-plan-cue",
          "Plan complete? Save to Studio, then ",
          tags$a(href = "#export", `data-tab` = "export", "export it as a pre-analysis plan"),
          " for OSF, Zenodo or your ethics committee."),
        tags$p(id = "design_tab_blocked", class = "hint", hidden = NA,
          "The browser blocked the new tab. Allow pop-ups for this address, then try again."),
        tags$div(id = "design_tab_note", class = "card design-tab-note", hidden = NA,
          tags$p("The editor is open in its own tab. Save to Studio there, and the questionnaire here follows."),
          tags$button(type = "button", id = "design_tab_focus", class = "btn sf-secondary",
                      "Switch to the editor tab"),
          tags$button(type = "button", id = "design_tab_back", class = "btn sf-tertiary",
                      "Close it and edit here")),
        tags$iframe(id = "design_frame", title = "SurveyBuilder: questionnaire editor",
          src = studio_asset_src("survey_builder.html", "host=studio"),
          style = paste("width: 100%; height: calc(100vh - 150px); min-height: 200px;",
                        "border: 1px solid var(--sf-border); border-radius: 8px; background: var(--sf-surface);"))
      ),

      tags$div(id = "screen-open", class = screen_class("open"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Open Questionnaire")),
        # The first screen: 3 ways to start.
        tags$div(class = "studio-start", id = "studio_start",
          tags$div(class = "card start-choice", id = "start_open",
            tags$div(class = "card-title", "Open a saved file"),
            tags$p(class = "hint", "A .sframe file you saved before."),
            studio_primary_file(fileInput("instr_file", NULL,
                      accept = ".sframe",
                      buttonLabel = "Browse .sframe file",
                      placeholder = "No file selected")),
            tags$p(class = "hint start-loading", id = "open_loading", role = "status")),
          tags$div(class = "card start-choice", id = "start_new",
            tags$div(class = "card-title", "Start a new questionnaire"),
            tags$p(class = "hint", "Build it question by question in Design."),
            actionButton("start_new_btn", "Start a new questionnaire", class = "btn-outline sf-secondary")),
          tags$div(class = "card start-choice", id = "start_demo",
            tags$div(class = "card-title", "Try a demo"),
            tags$p(class = "hint", "A finished study with its responses, to explore every screen."),
            selectInput("start_demo_pick", "Demo", choices = STUDIO_DEMO_CHOICES,
                        selected = "two_group", selectize = FALSE, width = "100%"),
            actionButton("start_demo_btn", "Open the demo", class = "btn-outline sf-secondary"),
            tags$p(class = "hint start-loading", id = "demo_loading", role = "status"))),
        if (sframe_in_webr()) tags$p(class = "hint", id = "open_browser_note",
          "Your work is kept in this browser, on this computer, 1 questionnaire at a time. Press Download a copy to keep it for good, to open it on another computer or to send it to a supervisor."),
        tags$div(class = "card",
          tags$div(class = "card-title", "The open questionnaire"),
          uiOutput("open_refused"),
          uiOutput("open_status"),
          uiOutput("open_keeps")
        ),
        uiOutput("instrument_summary_card")
      ),

      tags$div(id = "screen-amendments", class = screen_class("amendments"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Amendments")),
        uiOutput("amend_gate"),
        tags$div(class = "card",
          tags$div(class = "card-title", "Change the questionnaire"),
          tags$p(class = "hint",
            "Studio keeps the open questionnaire as the earlier version. Edit it in Design and save, and Studio asks what changed and why before it records the amendment."),
          actionButton("amend_edit_design", "Edit in Design", class = "btn-primary sf-primary"),
          tags$details(class = "amend-import",
            tags$summary("Import an externally revised version"),
            tags$p(class = "hint",
              "A revised .sframe file made outside Studio. Studio shows what it changes, then asks for the amendment details."),
            fileInput("amend_revised_file", NULL,
                      accept = ".sframe",
                      buttonLabel = "Browse revised .sframe file",
                      placeholder = "No file selected")
          )
        ),
        tags$div(class = "card",
          tags$div(class = "card-title", "Amendment log"),
          uiOutput("amendment_version_line"),
          tags$p(class = "hint",
            "Every amendment to this questionnaire, oldest first. It is saved in the questionnaire file when you download the .sframe."),
          tags$p(class = "hint", id = "amend_fingerprint_note",
            "A content fingerprint leaves out the file hash, the amendments and the references, so it never equals the file hash of the questionnaire."),
          tags$p(class = "hint", id = "amend_put_back_note",
            "An item dropped under a result can be put back there while this session lasts. After the file is opened again, put the item back in Design, which records it as an amendment."),
          studio_scroll(shiny::tableOutput("amendment_log_table"), "Amendment log")
        )
      ),

      # References (0.4.3): the works the instrument cites, carried in the
      # .sframe file and listed once at the end of the report.
      tags$div(id = "screen-references", class = screen_class("references"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "References")),
        uiOutput("refs_gate"),
        uiOutput("refs_table"),
        tags$div(class = "card",
          tags$div(class = "card-title", "Add references"),
          tags$p(class = "hint",
            "Paste BibTeX from Google Scholar (Cite, then BibTeX), Zotero, Mendeley or a journal page. Citing a source needs no amendment, and each change applies to the open questionnaire at once. Download the .sframe to keep the references in the file."),
          textAreaInput("refs_bibtex", "BibTeX", rows = 6, width = "100%",
            placeholder = "@article{key, author = {Family, Given}, title = {...}, journal = {...}, year = {...}}"),
          selectizeInput("refs_cited_by", "Where is this source used?", choices = NULL, multiple = TRUE,
            options = list(placeholder = "The questionnaire as a whole")),
          tags$p(class = "hint", "Stored in the reference's cited_by field in the .sframe file."),
          actionButton("refs_add_btn", "Add to the questionnaire", class = "btn-primary sf-primary")
        ),
        # A key or a place chosen in haste can be changed.
        shiny::conditionalPanel("output.refs_any",
          tags$div(class = "card", id = "refs-edit-card",
            tags$div(class = "card-title", "Edit a reference"),
            tags$p(class = "hint",
              "Change a reference's key or where it is used. Each citation of the old key in the study, the plan and your interpretations changes with it."),
            selectizeInput("refs_edit_id", "Reference to edit", choices = NULL,
              options = list(placeholder = "Type a key, an author or a year")),
            shiny::conditionalPanel("(input.refs_edit_id || '') !== ''",
              textInput("refs_edit_key", "Key", width = "100%"),
              selectizeInput("refs_edit_cited_by", "Where is this source used?", choices = NULL, multiple = TRUE,
                options = list(placeholder = "The questionnaire as a whole")),
              actionButton("refs_edit_btn", "Save the reference", class = "btn-outline sf-secondary")),
            uiOutput("refs_edit_undo_ui"))),
        # Only an added reference can be removed. The list searches key,
        # author and year as the researcher types, and says so when nothing has been added.
        tags$div(class = "card",
          tags$div(class = "card-title", "Remove a reference"),
          uiOutput("refs_remove_note"),
          selectizeInput("refs_remove_id", "Reference to remove", choices = NULL,
            options = list(placeholder = "Type a key, an author or a year")),
          actionButton("refs_remove_btn", "Remove reference")
        ),
        # The works cited automatically come last, so the long list does not
        # push the Add button out of view (item 12e).
        uiOutput("refs_auto")
      ),


      # Collect (0.4.3): the Google Sheets collector, the survey file to
      # deploy, and the way on to reading the responses.
      tags$div(id = "screen-host", class = screen_class("host"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Host")),
        uiOutput("host_gate"),
        tags$div(class = "card",
          tags$div(class = "card-title", "The Google Sheet that receives the answers"),
          tags$p(class = "hint",
            "Responses go to a Google Sheet, through an Apps Script collector bound to it. The Sheet can belong to you or to your supervisor. Keep it private. The collector writes with the access of whoever deployed it, so the Sheet needs no sharing."),
          # A supervisor can hold the Sheet. The collector runs as its
          # deployer and the Host test posts to the web app address, so the
          # student collects with the address alone.
          tags$p(class = "hint", id = "host-supervisor-sheet",
            "If your supervisor owns it, download the Apps Script in step 1 with the URL left empty and send it to them. They make the Sheet, deploy the collector and give you the web app address, and you go on at step 7. You need no access to the Sheet to collect, and the test below needs only the address. For analysis, your supervisor sends you a CSV copy or gives you view access. This keeps you from editing the stored rows. It cannot stop a person sending invented answers through the survey."),
          tags$p(class = "hint", id = "collect-text-limit",
            "A Google Sheets cell holds at most 50,000 characters, so the survey caps each open answer at 50,000. A longer paste is cut in the form, where the respondent sees it, not later in the Sheet."),
          tags$p(class = "hint", id = "host-computer",
            "A computer is easiest for these steps, since they run in Google's Apps Script editor."),
          # The 8 steps of the sheet route, numbered. Step 6 is Google's
          # warning that the app is not verified, which a first-time user
          # meets with no other guidance.
          tags$ol(class = "sf-stepper",
            studio_collect_step(1,
              "Create a Google Sheet, paste its URL here and download the Apps Script.",
              # No Copy button: the address was just pasted from Google,
              # so copying it back would do nothing useful.
              textInput("collect_sheet_url", "Google Sheet URL", width = "100%",
                        placeholder = "https://docs.google.com/spreadsheets/d/YOUR_SHEET_ID"),
              tags$p(class = "hint", id = "collect_sheet_kept",
                if (sframe_in_webr()) "Remembered in this browser only. It is never put in the .sframe file, so a copy you share does not show where the answers are kept."
                else "Remembered on this computer only. It is never put in the .sframe file, so a copy you share does not show where the answers are kept."),
              downloadButton("collect_gs_dl", "Download Apps Script (.gs)", class = "btn-primary sf-primary")),
            studio_collect_step(2,
              "In the sheet, open Extensions, then Apps Script. Paste the whole file, replacing any code there.",
              studio_copy_button("Copy the Apps Script", href = "collect_gs_dl")),
            studio_collect_step(3,
              "In the editor, open Services and add the Google Sheets API, with the identifier Sheets."),
            studio_collect_step(4,
              "Click Deploy, then New deployment, and pick Web app."),
            studio_collect_step(5,
              "Set Who has access to Anyone. This lets the survey submit to the web app. It gives no one access to the sheet."),
            studio_collect_step(6,
              paste("Click Deploy, then Authorise access, and pick your Google account.",
                    "Google warns that it has not verified the app, because you wrote it yourself.",
                    "Choose Advanced, then Go to the project, then Allow.")),
            studio_collect_step(7,
              "Copy the web app URL and paste it here.",
              tags$div(class = "sf-copy-row",
                textInput("collect_endpoint", "Web app URL that receives the responses", width = "100%",
                          placeholder = "https://script.google.com/macros/s/YOUR_DEPLOYMENT/exec"),
                studio_copy_button("Copy the web app URL", input = "collect_endpoint")),
              tags$p(class = "hint", id = "collect_endpoint_kept",
                "Saved in the questionnaire with today's date. A new address needs no amendment. A .sframe file you share carries it."),
              uiOutput("host_storage_note")),
            studio_collect_step(8,
              "Send a test answer. The collector writes the survey's columns as the header, files the answer on a Test tab and replies. Once the test passes, Collect unlocks the survey file and a box for the link to share.",
              shiny::conditionalPanel("(input.collect_endpoint || '').trim() !== ''",
                actionButton("host_test_btn", "Send a test answer", class = "btn-primary sf-primary",
                             `data-dock` = "first")),
              uiOutput("host_test_status"))
          )
        ),
        # An access code for a closed group. The code lives in the Apps
        # Script alone: its box has no id, so Shiny never reads it and the
        # code never reaches R, a log or a file.
        tags$div(class = "card", id = "host-access-card",
          tags$div(class = "card-title", "An access code (optional)"),
          tags$p(class = "hint",
            "For a closed group, such as 1 class or 1 company. Respondents type 1 shared code before the first question, and the collector stores only the answers that come after a right code. An open survey leaves it off."),
          checkboxInput("access_on", "Ask respondents for an access code", FALSE),
          shiny::conditionalPanel("input.access_on === true",
            tags$div(class = "sf-access-code",
              tags$label("The code",
                tags$input(type = "text", class = "form-control", autocomplete = "off", spellcheck = "false",
                           maxlength = "100", placeholder = "Type a code or make one")),
              tags$button(type = "button", class = "btn btn-outline sf-secondary sf-access-make", "Make a code"),
              studio_copy_button("Copy the access code", input = "__access")),
            tags$p(class = "hint sf-access-weak", role = "status"),
            tags$p(class = "hint", id = "access-kept",
              "The code stays in this page until you leave it. SurveyStudio keeps no copy, so write it down where you will find it."),
            tags$ol(class = "sf-access-steps",
              tags$li("If the collector came from an earlier version of surveyframe, download the Apps Script in step 1 again and paste it over the old one. Then click Deploy, Manage deployments and Edit, and pick New version. The address stays the same."),
              tags$li("Send a test answer above, then download the survey file from Collect and put it on your host."),
              tags$li("In the Apps Script editor, open Project Settings. Under Script Properties, click Add script property. Type ACCESS_CODE as the property and the code as its value, and save."),
              tags$li("Send the test again. It says whether the script asks for a code.")),
            tags$p(class = "hint",
              "Keep this order when people are already answering. Once the script has a code, it refuses answers from a page that does not ask for one."),
            tags$p(class = "hint",
              "To change the code, edit the value of ACCESS_CODE. It works at once, and people who are already answering can finish. Record the day here."),
            actionButton("access_changed", "I changed the code today", class = "btn-outline sf-secondary"),
            tags$p(class = "hint", id = "access-limits",
              "A code keeps out people who have only the link. It does not show who answered, and a respondent can pass it on. Anyone who can edit the script can read it. 5 wrong tries stop a visit for 10 minutes, so the rest of a class is not held up. A script can open visit after visit, so use 8 characters or more with letters and digits."),
            tags$p(class = "hint", id = "access-routes",
              "This works with the survey file you host yourself. A survey run inside R, or on a platform that sends the answers itself, cannot check a code, so leave the switch off there.")),
          uiOutput("access_log")),
        # Seal survey fixes the plan. It is the last step before collection,
        # whichever way the answers are collected, and never blocks Collect.
        shiny::conditionalPanel("output.plan_date_open",
          tags$div(class = "card", id = "seal-card",
            tags$div(class = "card-title", "Seal your survey"),
            uiOutput("seal_body"))),
        # Dating the plan is optional and never blocks Collect. It is the last
        # step before collection, whichever way the answers are collected.
        shiny::conditionalPanel("output.plan_date_open",
          tags$div(class = "card", id = "plan-date-card",
            tags$div(class = "card-title", "Date your plan (optional)"),
            uiOutput("plan_date_body")))
      ),

      tags$div(id = "screen-collect", class = screen_class("collect"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Collect")),
        uiOutput("collect_gate"),
        # Responses need somewhere to go, so Collect points to Host until a
        # web app address is in.
        shiny::conditionalPanel("(input.collect_endpoint || '').trim() === ''",
          tags$div(class = "card sf-host-first",
            tags$div(class = "card-title", "Set up Host first"),
            tags$p(class = "hint",
              "Host connects a Google Sheet that receives the answers. Without it, the survey runs but stores nothing."),
            # The screen's 1 primary action until Host passes its test.
            tags$a(href = "#host", `data-tab` = "host", class = "btn btn-primary sf-primary", "Open Host"))),
        # With an address in, the link to share waits for a Host test that
        # has passed for that address.
        shiny::conditionalPanel("(input.collect_endpoint || '').trim() !== '' && !output.host_passed",
          tags$div(class = "card sf-test-first",
            tags$div(class = "card-title", "Send a test answer on Host"),
            uiOutput("collect_test_why"),
            tags$a(href = "#host", `data-tab` = "host", class = "btn btn-primary sf-primary",
                   `data-host-step` = "test", "Open Host"))),
        shiny::conditionalPanel("output.host_passed", uiOutput("collect_connected")),
        uiOutput("collect_plan_date_note"),
        tags$div(class = "collect-grid",
        tags$div(class = "collect-side",
        tags$div(class = "card",
          tags$div(class = "card-title", "1. The survey file"),
          tags$p(class = "hint",
            "One HTML file holds the whole survey. It is for hosting the survey yourself, on a web host such as GitHub Pages or Netlify. Respondents open the page where you put it, and each answer goes to your sheet through the web app from Host."),
          # The web app address receives responses. Respondents open the
          # page where the survey file is hosted, so that address is the
          # link to share, shown once the web app address is in.
          shiny::conditionalPanel("output.host_passed",
            tags$div(class = "sf-share-link",
              tags$p(class = "hint",
                "The web app URL receives the responses. Respondents open the page where you put the survey file, so paste that page's address here and share it."),
              tags$div(class = "sf-copy-row",
                textInput("collect_survey_link", "Survey link to share", width = "100%",
                          placeholder = "https://YOUR_HOST/survey.html"),
                studio_copy_button("Copy the survey link", input = "collect_survey_link")))),
          # The file is locked until the Host test passes, as the link to
          # share is. A file downloaded before then had no web app address,
          # so a survey shared that way stored nothing and went round the
          # test. The server refuses the download too.
          shiny::conditionalPanel("!output.host_passed",
            tags$div(class = "sf-survey-file-locked",
              tags$button(type = "button", id = "collect_survey_dl_locked",
                          class = "btn btn-outline sf-secondary", disabled = NA,
                          `aria-describedby` = "collect_survey_dl_why",
                          "Download survey (.html)"),
              tags$p(class = "hint", id = "collect_survey_dl_why",
                "The download opens once a test answer passes on Host. To look the survey over before then, use Try it on Design, which sends nothing."))),
          shiny::conditionalPanel("output.host_passed",
            downloadButton("collect_survey_dl", "Download survey (.html)",
                           class = "btn-outline sf-secondary"),
            uiOutput("collect_file_access"),
            tags$p(class = "hint",
              "Opened on your own computer, the file is an offline preview. Answers sent from it reach your sheet too."))
        ),
        tags$div(class = "card",
          tags$div(class = "card-title", "2. Read the responses"),
          if (sframe_in_webr())
            tags$p(class = "hint",
              "As responses arrive, download the sheet as a CSV file and load it on the Responses screen.")
          else
            tags$p(class = "hint",
              "As responses arrive, read them from the sheet on the Responses screen, which takes the sheet URL from Host."),
          # The screen's 1 primary action once Host has passed its test, and
          # secondary before then, when Open Host is.
          shiny::conditionalPanel("output.host_passed",
            tags$a(href = "#", `data-tab` = "responses", class = "btn btn-primary sf-primary",
                   "Open Responses")),
          shiny::conditionalPanel("!output.host_passed",
            tags$a(href = "#", `data-tab` = "responses", class = "btn btn-outline sf-secondary",
                   "Open Responses"))
        ),
        # 1 link per place the survey is shared. The list stays on this
        # computer with the Sheet's address, never in the .sframe file.
        tags$div(class = "card", id = "collect-places-card",
          tags$div(class = "card-title", "A link for each place (optional)"),
          tags$p(class = "hint",
            "To see how many responses each class, mailing list or post brings, give each place a short marker and share its own link. The marker is stored with the answers in the column sframe_place."),
          textInput("place_name", "Place", width = "100%", placeholder = "Monday morning class"),
          textInput("place_marker", "Marker", width = "100%", placeholder = "class-a"),
          tags$p(class = "hint", "1 to 20 lower-case letters, digits or hyphens, starting with a letter. Respondents see it in the link, so put no personal detail in it."),
          numericInput("place_people", "About how many people will get this link?", value = NA, min = 1, step = 1, width = "100%"),
          actionButton("place_add", "Add this place", class = "btn-outline sf-secondary"),
          uiOutput("place_problem"),
          uiOutput("collect_places_list"),
          tags$p(class = "hint", id = "collect-places-limits",
            "A forwarded link keeps its marker, so a count says which link was opened. A marker for a very small group can identify the people in it."),
          tags$p(class = "hint", id = "collect-places-kept",
            if (sframe_in_webr()) "The list is remembered in this browser only. It is never put in the .sframe file."
            else "The list is remembered on this computer only. It is never put in the .sframe file."))
        ))
      ),

      tags$div(id = "screen-responses", class = screen_class("responses"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Responses")),
        uiOutput("responses_gate"),
        # The planned workflow first (item 12f): the Google Sheet the survey
        # submits to, then a CSV file, then help for files from other tools.
        # In webR there is no googlesheets4, so the CSV file comes first.
        if (!sframe_in_webr())
          tags$div(class = "card",
            tags$div(class = "card-title", "Read responses from a deployed Google Sheet"),
            tags$p(class = "hint",
              "If the survey was deployed with the surveyframe Google Sheets collector, read the live responses straight from the sheet. This needs the googlesheets4 package and access to the sheet."),
            uiOutput("sheet_pkg_note"),
            textInput("sheet_url", "Google Sheet ID or URL",
                      placeholder = "https://docs.google.com/spreadsheets/d/YOUR_SHEET_ID"),
            fluidRow(
              column(4, textInput("sheet_tab", "Sheet tab", value = "Responses")),
              column(4, textInput("sheet_id_col", "Column holding each respondent's ID", value = "respondent_id")),
              column(4, textInput("sheet_time_col", "Column holding the time of each response", value = "submitted_at"))
            ),
            actionButton("load_sheet_btn", "Read from Google Sheet", class = "btn-primary sf-primary")
          ),
        tags$div(class = "card",
          tags$div(class = "card-title", "Response data"),
          # In webR Studio reads no sheet, so the sheet comes in as a CSV file.
          if (sframe_in_webr())
            tags$p(class = "hint",
              "To read a Google Sheet here, open it and choose File, then Download, then Comma-separated values (.csv), and load that file."),
          uiOutput("responses_sheet_link"),
          fileInput("resp_file", NULL,
                    accept = ".csv",
                    buttonLabel = "Browse CSV file",
                    placeholder = "No file selected"),
          fluidRow(
            column(4, textInput("resp_id_col", "Column holding each respondent's ID", placeholder = "e.g. respondent_id")),
            column(4, textInput("resp_time_col", "Column holding the time of each response", placeholder = "e.g. submitted_at")),
            column(4, checkboxInput("resp_strict", "Refuse a file with missing or unexpected columns (strict column check)", value = TRUE))
          ),
          actionButton("load_responses_btn", "Load responses", class = "btn-outline sf-secondary")
        ),
        # The reason a file was refused sits under the button that loads it.
        uiOutput("responses_error"),
        tags$div(class = "card",
          tags$div(class = "card-title", "Loading responses collected elsewhere"),
          tags$p(class = "hint",
            "Responses can come from the exported surveyframe survey or from another tool (Microsoft Forms, Qualtrics, Google Forms and similar). Export them to CSV, then:"),
          tags$ol(class = "hint", style = "margin: 0 0 12px; padding-left: 18px; line-height: 1.7",
            tags$li("Open the matching questionnaire with Open Questionnaire in the \u22ef More actions menu. Its file carries the analysis plan, so it is still required."),
            tags$li("Make sure the CSV column names match the question IDs in that questionnaire. The blank CSV below has a header row with every column it expects."),
            tags$li("Browse the CSV above, set the respondent ID and time columns if present, then click Load responses.")
          ),
          downloadButton("download_sample_csv", "Download a blank CSV for this questionnaire", class = "btn-outline sf-secondary"),
          actionButton("load_sample_btn", "Or load the bundled demo", class = "btn-outline sf-secondary"),
          tags$p(class = "hint",
            "This opens the Visitor experience survey demo with its responses, in place of the open questionnaire.")
        ),
        uiOutput("responses_summary_card"),
        uiOutput("responses_amend_card")
      ),

      # The codebook the report prints: the items, the scales and the plan.
      tags$div(id = "screen-codebook", class = screen_class("codebook"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Codebook"),
          studio_next_primary("quality", "Check data quality")),
        uiOutput("codebook_gate"),
        uiOutput("codebook_output")
      ),

      tags$div(id = "screen-quality", class = screen_class("quality"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Quality"),
          studio_next_primary("reliability", "Check reliability")),
        uiOutput("quality_gate"),
        uiOutput("responses_absent"),
        # The chart first, then the tables it summarises.
        # Each chart is placed only when it has something to draw, where it
        # left an empty 260 pixels (see the chart boxes in the server).
        uiOutput("studio_quality_chart_box"),
        studio_pending_output("quality_output", "Checking the responses. The first time can take a minute or two."),
        uiOutput("studio_missing_chart_box"),
        uiOutput("remove_response_card"),
        uiOutput("quality_amend_card")
      ),

      # The report's Missing Data section on a screen of its own: each item's
      # missingness, the respondents by how many items they left, the
      # patterns, the listwise n and Little's MCAR test.
      tags$div(id = "screen-missing", class = screen_class("missing"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Missing data"),
          studio_next_primary("reliability", "Check reliability")),
        uiOutput("missing_gate"),
        studio_pending_output("missing_output", "Working out the missing answers. This takes a few seconds the first time.")
      ),

      tags$div(id = "screen-reliability", class = screen_class("reliability"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Reliability and validity"),
          studio_next_primary("analysis", "Run the declared analyses")),
        uiOutput("reliability_gate"),
        studio_pending_output("reliability_output", "Working out reliability and validity. The first time can take a minute or two."),
        plotOutput("studio_reliability_chart", height = "300px")
      ),

      tags$div(id = "screen-analysis", class = screen_class("analysis"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Analyse"),
          studio_next_primary("export", "Interpret and report")),
        uiOutput("analysis_gate"),
        uiOutput("analysis_declared_plan"),
        uiOutput("analysis_results_row")
      ),

      tags$div(id = "screen-dashboard", class = screen_class("dashboard"),
        tags$div(class = "screen-head", tags$h2(class = "screen-title", "Explore")),
        uiOutput("dashboard_gate"),
        tags$div(class = "studio-tabs",
          radioButtons(
            "dashboard_view", NULL,
            choices = c("Overview", "Items", "Scales", "Data"),
            selected = "Overview",
            inline = TRUE
          )
        ),
        uiOutput("dash_filter_bar"),
        uiOutput("studio_dashboard_content")
      ),

      tags$div(id = "screen-export", class = screen_class("export"),
        # Report: 4 local tabs. Every pane stays in the page and is
        # only hidden, so a choice made in 1 survives a switch to another.
        # The .sframe download sits beside the title as "Download a copy".
        tags$div(class = "screen-head",
          tags$h2(class = "screen-title", "Report"),
          tags$span(class = "screen-head-actions", uiOutput("export_sframe_ui", inline = TRUE),
            uiOutput("export_report_ui", inline = TRUE))),
        uiOutput("export_gate"),
        tags$div(class = "report-tabs", role = "tablist", `aria-label` = "Report",
          studio_report_tab("interpret", "Interpret", TRUE),
          studio_report_tab("configure", "Configure"),
          studio_report_tab("preview", "Report preview"),
          studio_report_tab("export", "Export report"),
          studio_report_tab("reproduce", "Reproduce and register")),
        studio_report_pane("interpret", TRUE,
          tags$div(class = "card",
            tags$div(class = "card-title", "Interpretations"),
            # The help and the boxes show once responses are loaded, since
            # before then there is no result to interpret.
            studio_pending_output("export_interpretations_ui", "Working out the results. The first time can take a minute or two.")
          )),
        # The options render_report() takes from a host.
        studio_report_pane("configure", FALSE,
          tags$div(class = "card",
            tags$div(class = "card-title", "Report options"),
            tags$div(class = "opt-row",
              textInput("rpt_title", "Title", placeholder = "Set the title in Survey settings"),
              textInput("rpt_authors", "Authors",
                        placeholder = "Set the authors in Survey settings")
            ),
            tags$div(class = "opt-row",
              shiny::radioButtons(
                "rpt_palette", "Chart theme",
                choices = c(
                  "Colour (on-screen reading)" = "web",
                  "Black and white (print and journal submission)" = "print"
                ),
                selected = "web"
              ),
              tags$div(tags$label(class = "control-label", "Code"),
                checkboxInput("rpt_show_code", "Show the R code for each result", value = TRUE))
            ),
            tags$p(class = "hint", id = "rpt_refs_note",
              "The report cites only the references the questionnaire records. Type @ in an interpretation to cite one. ",
              tags$a(href = "#", `data-tab` = "references", id = "rpt_manage_refs", "Manage references")),
            tags$div(class = "ref-style",
              selectInput("rpt_style", "Reference style",
                choices = sframe_studio_style_choices(sframe_studio_quarto_note()$ok), selected = "apa"),
              if (!sframe_studio_quarto_note()$ok)
                tags$p(class = "hint", id = "rpt_style_note", "Other reference styles need Quarto."),
              shiny::conditionalPanel("input.rpt_style == 'other'",
                fileInput("rpt_csl", "Style file (.csl)", accept = ".csl"),
                tags$a(href = "https://www.zotero.org/styles", target = "_blank",
                       rel = "noopener noreferrer", id = "rpt_style_find",
                       "Find a style at zotero.org/styles"))),
            # Standard is the report a student writes, Full every section, and
            # Custom any other mix; ticking a box moves the choice to Custom.
            radioButtons("rpt_preset", "Sections", inline = TRUE,
              choices = c("Standard" = "standard", "Full" = "full", "Custom" = "custom"),
              selected = "standard"),
            tags$p(class = "hint", id = "rpt_preset_hint",
              "Standard: the study and sample, descriptives, reliability, the results and the references. ",
              "Full adds the data checks, the codebook, the saved models and the appendices."),
            # In the report's order: the study, the data checks, the results
            # and References, then the appendices.
            tags$div(class = "opt-grid",
              checkboxInput("rpt_study", "Study: problem, sample, objectives and research questions", value = TRUE),
              checkboxInput("rpt_quality", "Quality report", value = FALSE),
              checkboxInput("rpt_missing", "Missing data", value = FALSE),
              checkboxInput("rpt_descriptives", "Descriptives", value = TRUE),
              checkboxInput("rpt_distributions", "Response distributions", value = FALSE),
              checkboxInput("rpt_reliability", "Reliability and validity", value = TRUE),
              checkboxInput("rpt_analysis", "Results of the declared analyses", value = TRUE),
              checkboxInput("rpt_references", "References", value = TRUE),
              checkboxInput("rpt_codebook", "Codebook", value = FALSE),
              checkboxInput("rpt_models", "Saved models and the R code that fits them", value = FALSE),
              checkboxInput("rpt_provenance", "Provenance: the hashes the report was built from", value = FALSE),
              checkboxInput("rpt_reproducibility", "Reproducibility: version, seed and amendments", value = FALSE)
            ),
            tags$details(class = "opt-more",
              tags$summary("More options: figures"),
              tags$div(class = "opt-row",
                numericInput("rpt_fig_width", "Figure width (inches)", value = NULL, min = 1, step = 0.5),
                numericInput("rpt_fig_height", "Figure height (inches)", value = NULL, min = 1, step = 0.5),
                numericInput("rpt_fig_dpi", "Resolution (dpi)", value = NULL, min = 72, step = 50),
                selectInput("rpt_fig_format", "Figure format",
                  choices = c("Each engine's own" = "default", "PNG" = "png", "SVG" = "svg"))
              ),
              tags$p(class = "hint", "Empty fields keep each engine's own figure size and resolution.")
            )
          )),
        # The report as Configure sets it, built on request, since a render
        # takes up to a minute.
        studio_report_pane("preview", FALSE,
          tags$div(class = "card",
            tags$div(class = "card-title", "Report preview"),
            tags$p(class = "hint",
              "The report as HTML, with the options on Configure. Build it again after changing one."),
            tags$div(class = "preview-actions",
              actionButton("rpt_preview_btn", "Build preview", class = "btn-primary sf-primary"),
              uiOutput("rpt_preview_status", inline = TRUE)),
            uiOutput("rpt_preview_frame")
          )),
        studio_report_pane("export", FALSE,
          tags$div(class = "card",
            tags$div(class = "card-title", "Finished report"),
            uiOutput("export_engine_note"),
            shiny::radioButtons("rpt_format", "Format",
              choices = sframe_studio_report_formats(sframe_studio_quarto_note()$ok),
              # Word where Quarto can write it, since most readers edit it.
              selected = if (sframe_studio_quarto_note()$ok) "docx" else "html"),
            # In the browser a PDF choice says how the browser saves it.
            uiOutput("rpt_pdf_note"),
            tags$p(class = "hint",
              "The Google Sheets collector is on the Host stage and the survey file on the Collect screen.")
          )),
        studio_report_pane("reproduce", FALSE,
          tags$div(class = "card",
            tags$div(class = "card-title", "Reproducible source"),
            tags$p(class = "hint",
              "A folder holding report.qmd, the .sframe file, the responses, the references and their style, the results record and a manifest, which lists every file with its checksum. Open report.qmd in RStudio or Positron and render it: it recomputes every number from the folder's files and checks them. Writing the folder needs no Quarto, and it uses the options on Configure."),
            uiOutput("export_source_ui")
          ),
          tags$div(class = "card",
            tags$div(class = "card-title", "Before you register"),
            uiOutput("plan_todo_ui")
          ),
          tags$div(class = "card",
            tags$div(class = "card-title", "Registration answers"),
            tags$p(class = "hint",
              "The study, the plan and the preregistration fields written as answers to a registry's questions, in its order, to paste into its form. Where the form offers options, choose the one that fits the answer, and write any answer that reads Not specified. The .sframe file is the same whichever registry you choose. Attach it and the pre-analysis plan when you register, so a reader can check the hash."),
            shiny::selectInput("reg_registry", "Registry",
              choices = c("OSF Preregistration" = "osf", "AsPredicted" = "aspredicted",
                          "Any other registry or an ethics application" = "generic"),
              selected = "osf"),
            uiOutput("export_registration_ui")
          ))
      )
    )
  )
)

# What a screen with nothing to show yet says, with a link to each next
# stage, so the researcher is never left on an empty screen.
studio_stage_labels <- c(design = "Design", open = "Open Questionnaire",
                         collect = "Collect", responses = "Responses")
# `primary` names the 1 recommended next step, filled, and the others stay
# secondary.
studio_next_stage <- function(message, tabs, primary = NULL) {
  tags$div(class = "card next-stage",
    tags$p(message),
    tags$p(class = "next-stage-links", tags$span(class = "hint", "Next:"),
      lapply(tabs, function(tab) {
        tags$a(href = "#", `data-tab` = tab,
               class = if (identical(tab, primary)) "btn btn-primary sf-primary"
                       else "btn btn-outline sf-secondary",
               studio_stage_labels[[tab]])
      })))
}
# Open Questionnaire first and filled, since a demo or a saved file is the
# quickest route, with Design beside it.
no_instrument_next <- function(what) {
  studio_next_stage(paste("No questionnaire is open. Open a file, or design",
                          "one, to", paste0(what, ".")), c("open", "design"),
                    primary = "open")
}
# Collect first and filled, since it is the next stage in order, with
# Responses beside it for a file collected elsewhere.
no_responses_next <- function(what) {
  studio_next_stage(paste("No responses are loaded. Collect them, or upload",
                          "a file of responses, to", paste0(what, ".")),
                    c("collect", "responses"), primary = "collect")
}

# The sessions SurveyStudio is serving. When the last one closes, the app
# stops after a grace period, so a reload reconnects first. Option
# surveyframe.studio_grace sets the period in seconds.
STUDIO_SESSIONS <- new.env()
STUDIO_SESSIONS$n <- 0L
studio_session_closed <- function() {
  STUDIO_SESSIONS$n <- max(0L, STUDIO_SESSIONS$n - 1L)
  if (STUDIO_SESSIONS$n > 0L || sframe_in_webr() || !shiny::isRunning()) return(invisible())
  if (!requireNamespace("later", quietly = TRUE)) return(invisible())
  grace <- getOption("surveyframe.studio_grace", 5)
  later::later(function() {
    if (STUDIO_SESSIONS$n == 0L && shiny::isRunning()) shiny::stopApp(invisible(NULL))
  }, delay = grace)
  invisible()
}

server <- function(input, output, session) {
  STUDIO_SESSIONS$n <- STUDIO_SESSIONS$n + 1L
  session$onSessionEnded(studio_session_closed)

  # The browser build lacks some packages a method needs, and the builder
  # says so beside those methods.
  if (sframe_in_webr()) {
    # Report and Plan need commonmark, whose library the browser could not
    # load once the text analysis packages were loaded, so it loads first.
    try(loadNamespace("commonmark"), silent = TRUE)
    optional <- c("tidytext", "topicmodels", "stm", "quanteda", "igraph", "logistf")
    # Looked up without loading them, so a session loads a package only when
    # a method needs it. With all 6 loaded at the start of every session,
    # the report and plan downloads failed in the 0.4.4 preview because
    # commonmark's library would not load.
    missing <- optional[!nzchar(vapply(optional, function(p) system.file(package = p), ""))]
    session$sendCustomMessage("surveyframe-browser-missing", list(pkgs = I(missing)))
  }

  # Quit SurveyStudio stops R serving the app. With changes in no written
  # file it asks first.
  studio_quit <- function() {
    session$sendCustomMessage("surveyframe-stopped", list())
    session$onFlushed(function() {
      if (shiny::isRunning()) shiny::stopApp(invisible(NULL))
    }, once = TRUE)
  }
  observeEvent(input$studio_quit, {
    if (isTRUE(input$studio_quit$unwritten)) {
      showModal(modalDialog(
        title = "Quit SurveyStudio?",
        tags$p("Some changes are not saved to a file yet. Save to Studio or download the .sframe first to keep them."),
        footer = tagList(
          modalButton("Keep working"),
          actionButton("studio_quit_confirm", "Quit and lose the changes", class = "btn-danger"))))
    } else {
      studio_quit()
    }
  })
  observeEvent(input$studio_quit_confirm, {
    removeModal()
    studio_quit()
  })
  rv <- reactiveValues(
    builder = initial_builder,
    instrument = INITIAL_INSTRUMENT,
    responses = INITIAL_RESPONSES,
    active_screen = initial_tab,
    # Where the open instrument came from: "r", "restored", "file", "design", or the
    # message of a failed check.
    open_verification = if (is.null(INITIAL_INSTRUMENT)) NULL else "r",
    # The instruments from before and after each Drop from scale recorded
    # in this session, keyed by the amendment's new hash, for Put back.
    drops = list(),
    # A questionnaire is fixed by Seal survey or by a responses load, and a
    # change to a fixed one is saved as an amendment. A draft saves freely,
    # and its plan can be exported as often as needed. A file opened with a
    # seal or an amendment log is fixed from the start.
    locked = length(INITIAL_INSTRUMENT$amendments %||% list()) > 0 ||
      !is.null(INITIAL_RESPONSES),
    # The file Save to Studio last wrote for the open questionnaire, the
    # content hashes that count as written, and whether the last save
    # stayed in the session.
    saved_path = NULL,
    written = sframe_studio_written_hashes(INITIAL_INSTRUMENT),
    session_only = FALSE,
    # What Host and Collect remember, by study: see R/collection.R.
    collect = list(),
    # TRUE while the browser version reads its saved work back.
    store_pending = FALSE,
    # When the open study last changed and when a copy was downloaded.
    work = list(),
    # The demo that is open, by name. A demo's saves stay in the session.
    demo = INITIAL_DEMO,
    # The plan's dated receipt, the bytes of a .tsr file, from Date the plan
    # or Add a receipt on Host.
    plan_receipt = NULL
  )

  studio_locked <- reactive({
    isTRUE(rv$locked) || !is.null(rv$responses) ||
      length(rv$instrument$seal %||% list()) > 0 ||
      length(rv$instrument$amendments %||% list()) > 0
  })
  observe({
    if (!is.null(rv$responses)) rv$locked <- TRUE
  })
  # Whether every change to the open questionnaire is in a written file.
  studio_written <- reactive({
    ins <- rv$instrument
    if (is.null(ins)) return(TRUE)
    if (isTRUE(rv$session_only)) return(FALSE)
    h <- tryCatch(sframe_content_hash(ins), error = function(e) "")
    h %in% rv$written && sframe_studio_rest_hash(ins) %in% rv$written
  })
  # Times for people to read, in the browser's own time zone.
  studio_now <- function() format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  studio_when <- function(at) sframe_studio_when(at, input$sf_tz_offset)
  # The time of the last change, for the save state and the message on return.
  # A study opened again brings its own record, whose mark still fits.
  observe({
    ins <- rv$instrument
    if (is.null(ins) || !is.null(rv$demo)) {
      if (length(isolate(rv$work))) rv$work <- list()
      return()
    }
    mark <- paste(tryCatch(sframe_content_hash(ins), error = function(e) ""), sframe_studio_rest_hash(ins))
    work <- isolate(rv$work)
    if (identical(work$mark, mark)) return()
    key <- sframe_collect_key(ins)
    if (!identical(work$key, key)) work <- list(key = key)
    work$mark <- mark
    if (!isTRUE(isolate(studio_written()))) work$changed_at <- studio_now()
    rv$work <- work
  })
  studio_plan_state <- reactive(sframe_studio_plan_state(
    studio_locked(), !is.null(rv$responses), length(rv$instrument$amendments %||% list()) > 0,
    if (!is.null(rv$instrument)) sframe_seal_state(rv$instrument)))
  observe({
    session$sendCustomMessage("surveyframe-written",
      list(written = isTRUE(studio_written())))
  })

  # Writes the open questionnaire to the launch folder and makes the file
  # as read back the open questionnaire. Returns the message for the
  # builder and the label for the Design head.
  studio_write_open <- function(instrument) {
    if (!is.null(isolate(rv$demo))) {
      rv$session_only <- TRUE
      return(list(instrument = instrument, ok = TRUE, label = "Demo, not saved",
                  message = "This is a demo, so the save stays in this session. Download the .sframe to keep it."))
    }
    out <- sframe_studio_write(instrument, STUDIO_PATH, rv$saved_path,
                               locked = isolate(studio_locked()))
    if (!is.null(out$path)) {
      rv$saved_path <- out$path
      rv$written <- sframe_studio_written_hashes(out$instrument)
      rv$session_only <- FALSE
      list(instrument = out$instrument, ok = TRUE, label = "Saved",
           message = paste0("Saved to ", out$path, "."))
    } else {
      rv$session_only <- TRUE
      if (identical(out$reason, "webr")) {
        return(list(instrument = out$instrument, ok = TRUE, label = "Saved",
                    message = "Saved in this browser, on this computer. Press Download a copy to keep it as a file."))
      }
      why <- if (identical(out$reason, "folder")) {
        paste0("Studio cannot write to the folder ", STUDIO_PATH, ".")
      } else {
        paste0("The file could not be written: ", out$reason)
      }
      # Design's own state reads Saved, and the head row says where.
      list(instrument = out$instrument, ok = TRUE, label = "Saved",
           message = paste(why, "Saved in this session. Download the .sframe to keep it."))
    }
  }

  set_builder_state <- function(state) {
    rv$builder <- state
    invisible(state)
  }

  if (!is.null(INITIAL_RESPONSES) && !is.data.frame(INITIAL_RESPONSES) &&
      !is.null(rv$instrument)) {
    tryCatch({
      rv$responses <- read_responses(INITIAL_RESPONSES, rv$instrument)
    }, error = function(e) NULL)
  }

  switch_tab <- function(tab) {
    session$sendCustomMessage("surveyframe-switch-tab", tab)
  }

  observeEvent(input$current_tab, {
    rv$active_screen <- input$current_tab
  }, ignoreInit = TRUE)

  sync_builder_inputs <- function(state) {
    updateTextInput(session, "draft_title", value = state$meta$title %||% "Untitled survey")
    updateTextInput(session, "draft_version", value = state$meta$version %||% "0.1.0")
    updateTextAreaInput(session, "draft_description", value = state$meta$description %||% "")
    updateTextInput(session, "draft_authors", value = format_value(state$meta$authors))
    updateTextInput(session, "draft_languages", value = format_value(state$meta$languages))
  }

  builder_meta <- reactive({
    # Design now happens in the SurveyBuilder; the studio Build screen was
    # removed. Meta comes from the loaded instrument (rv$builder$meta); the
    # draft_* inputs no longer exist, so each field falls back to it.
    m <- rv$builder$meta %||% list()
    languages <- parse_csv(input$draft_languages %||% "")
    list(
      title = trimws(input$draft_title %||% m$title %||% "Untitled survey"),
      version = trimws(input$draft_version %||% m$version %||% "0.1.0"),
      description = trim_or_null(input$draft_description) %||% (m$description %||% NULL),
      authors = {
        values <- parse_csv(input$draft_authors %||% "")
        if (length(values) == 0) (m$authors %||% NULL) else values
      },
      languages = if (length(languages) == 0) (m$languages %||% "en") else languages,
      # Carried from the loaded file. Without it the draft is stamped with the
      # time of the edit and an untouched file no longer matches its hash.
      created_at = m$created_at
    )
  })

  draft_core <- reactive({
    builder_validate_draft(
      meta = builder_meta(),
      choices = rv$builder$choices,
      items = rv$builder$items,
      scales = rv$builder$scales,
      branching = rv$builder$branching,
      checks = rv$builder$checks,
      analysis_plan = rv$builder$analysis_plan %||% list(),
      models = rv$builder$models %||% list(),
      render = rv$builder$render %||% list(),
      amendments = rv$builder$amendments %||% list(),
      designs = rv$builder$designs %||% list(),
      references = rv$builder$references %||% list(),
      study = rv$builder$study,
      collection = rv$builder$collection,
      seal = rv$builder$seal,
      origin = rv$builder$origin
    )
  })
  draft_result <- reactive({
    out <- draft_core()
    # A draft saves freely until it locks, so its changes need no amendment.
    if (!isTRUE(studio_locked())) out$revision_problem <- NULL
    out
  })

  observe({
    if (draft_result()$valid) {
      rv$instrument <- draft_result()$instrument
    }
  })

  observe({
    choice_ids <- vapply(rv$builder$choices, function(choice) choice$id, character(1))
    updateSelectInput(
      session,
      "item_choice_set",
      choices = optional_choices(choice_ids),
      selected = if ((input$item_choice_set %||% "") %in% c("", choice_ids)) input$item_choice_set else ""
    )
    updateSelectInput(session, "remove_choice_id", choices = optional_choices(choice_ids, "(Select one)"))
  })

  observe({
    item_ids <- vapply(rv$builder$items, function(item) item$id, character(1))
    updateSelectInput(session, "remove_item_id", choices = optional_choices(item_ids, "(Select one)"))
    # A scale scores items answered with 1 number, and a matrix through its
    # rows, so a matrix is offered as the columns of its rows.
    scale_ids <- sframe_scale_entry_ids(rv$builder$items)
    updateCheckboxGroupInput(
      session,
      "scale_items",
      choices = stats::setNames(scale_ids, scale_ids),
      selected = intersect(input$scale_items %||% character(0), scale_ids)
    )
    current_scale_items <- intersect(input$scale_items %||% character(0), scale_ids)
    updateCheckboxGroupInput(
      session,
      "scale_reverse_items",
      choices = stats::setNames(current_scale_items, current_scale_items),
      selected = intersect(input$scale_reverse_items %||% character(0), current_scale_items)
    )
    updateSelectInput(session, "branch_item_id", choices = optional_choices(item_ids, "(Select one)"))
    updateSelectInput(session, "branch_depends_on", choices = optional_choices(item_ids, "(Select one)"))
    branch_labels <- if (length(rv$builder$branching) == 0) {
      character(0)
    } else {
      vapply(
        rv$builder$branching,
        function(rule) paste(rule$item_id, rule$action, "when", rule$depends_on, rule$operator, format_value(rule$value)),
        character(1)
      )
    }
    branch_keys <- if (length(rv$builder$branching) == 0) character(0) else seq_along(rv$builder$branching)
    updateSelectInput(session, "remove_branch_key",
                      choices = c(stats::setNames("", "(Select one)"), stats::setNames(as.character(branch_keys), branch_labels)))
    updateSelectInput(session, "check_item_id", choices = optional_choices(item_ids, "(Select one)"))
  })

  observe({
    scale_ids <- vapply(rv$builder$scales, function(scale) scale$id, character(1))
    updateSelectInput(session, "remove_scale_id", choices = optional_choices(scale_ids, "(Select one)"))
  })

  observe({
    check_ids <- vapply(rv$builder$checks, function(check) check$id, character(1))
    updateSelectInput(session, "remove_check_id", choices = optional_choices(check_ids, "(Select one)"))
  })

  session$onFlushed(function() {
    session$sendCustomMessage("surveyframe-launch-tab",
                              shiny::isolate(rv$active_screen %||% initial_tab))
  }, once = TRUE)

  # Clears the open questionnaire and its responses, as a blank start.
  studio_clear_open <- function() {
    rv$builder <- builder_empty_state()
    rv$instrument <- NULL
    rv$responses <- NULL
    rv$locked <- FALSE
    rv$saved_path <- NULL
    rv$written <- character(0)
    rv$session_only <- FALSE
    rv$demo <- NULL
    rv$open_verification <- NULL
    sync_builder_inputs(rv$builder)
    # The builder keeps its own copy and its autosave, so it is told to
    # start blank. Design then shows no questions from the dropped one.
    session$sendCustomMessage("surveyframe-design-blank", list())
  }
  observeEvent(input$new_survey_btn, {
    studio_ask_before_new(function() {
      studio_clear_open()
      showNotification("Cleared the loaded questionnaire.", type = "message")
      switch_tab("open")
    })
  })
  # The first screen's 3 choices, and More actions' New questionnaire.
  observeEvent(input$start_new_btn, {
    studio_ask_before_new(function() {
      studio_clear_open()
      switch_tab("design")
    })
  })
  observeEvent(input$leave_demo_menu, {
    studio_clear_open()
    switch_tab("open")
  })
  observeEvent(input$leave_demo, {
    studio_clear_open()
    switch_tab("open")
  })
  # Opening a demo replaces the open questionnaire. With unsaved edits, or
  # a saved study open, Studio asks first. A blank start, or a demo with no
  # edits, gives way to the demo straight away.
  studio_demo_has_edits <- function() {
    isTRUE(input$design_dirty) || !isTRUE(studio_written()) ||
      (is.null(rv$instrument) && isTRUE(input$design_has_draft))
  }
  studio_pending_demo <- reactiveVal(NULL)
  studio_ask_before_demo <- function(open) {
    edits <- studio_demo_has_edits()
    if (!edits && (is.null(rv$instrument) || !is.null(rv$demo))) {
      open()
      return(invisible())
    }
    studio_pending_demo(open)
    showModal(modalDialog(
      title = "Open the demo?",
      tags$p(if (edits) {
        paste("The demo takes the place of the open questionnaire, and some",
              "changes are not saved to a file yet. Save to Studio or download the",
              ".sframe first to keep them.")
      } else {
        paste("The demo takes the place of the open questionnaire. Its saved",
              "copy stays as it is, and Open Questionnaire opens it again.")
      }),
      footer = tagList(
        modalButton("Keep working"),
        actionButton("open_demo_confirm",
                     if (edits) "Open the demo and lose the changes" else "Open the demo",
                     class = if (edits) "btn-danger" else "btn-primary sf-primary"))))
    session$sendCustomMessage("studio-loaded", list())
    invisible()
  }
  # A new questionnaire drops the open one, so Studio asks first on the
  # same terms as Open the demo (finding 79).
  studio_pending_new <- reactiveVal(NULL)
  studio_ask_before_new <- function(start) {
    edits <- studio_demo_has_edits()
    if (!edits && (is.null(rv$instrument) || !is.null(rv$demo))) {
      start()
      return(invisible())
    }
    studio_pending_new(start)
    showModal(modalDialog(
      title = "Start a new questionnaire?",
      tags$p(if (edits) {
        paste("A new questionnaire takes the place of the open one, and some",
              "changes are not saved to a file yet. Save to Studio or download the",
              ".sframe first to keep them.")
      } else {
        paste("A new questionnaire takes the place of the open one. Its saved",
              "copy stays as it is, and Open Questionnaire opens it again.")
      }),
      footer = tagList(
        modalButton("Keep working"),
        actionButton("new_questionnaire_confirm",
                     if (edits) "Start new and lose the changes" else "Start new",
                     class = if (edits) "btn-danger" else "btn-primary sf-primary"))))
    invisible()
  }
  observeEvent(input$new_questionnaire_confirm, {
    removeModal()
    start <- studio_pending_new()
    studio_pending_new(NULL)
    if (is.function(start)) start()
  })
  observeEvent(input$open_demo_confirm, {
    removeModal()
    open <- studio_pending_demo()
    studio_pending_demo(NULL)
    if (is.function(open)) open()
  })
  studio_open_start_demo <- function(name) {
    tryCatch({
      if (!name %in% STUDIO_DEMO_CHOICES) stop("There is no demo called ", name, ".")
      demo <- sframe_demo(name, preview = FALSE)
      rv$builder <- builder_state_from_instrument(demo$instrument)
      rv$instrument <- demo$instrument
      rv$responses <- demo$responses
      rv$locked <- TRUE
      rv$saved_path <- NULL
      rv$written <- sframe_studio_written_hashes(demo$instrument)
      rv$session_only <- FALSE
      rv$open_verification <- "r"
      rv$demo <- name
      sync_builder_inputs(rv$builder)
      switch_tab(if (is.null(demo$responses)) "design" else "dashboard")
    }, error = function(e) {
      showNotification(paste("Could not open the demo:", conditionMessage(e)), type = "error")
    })
    session$sendCustomMessage("studio-loaded", list())
  }
  observeEvent(input$start_demo_btn, {
    name <- input$start_demo_pick %||% "two_group"
    studio_ask_before_demo(function() studio_open_start_demo(name))
  })

  output$demo_banner <- renderUI({
    req(rv$demo)
    tags$div(class = "sf-demo-banner", id = "studio_demo_banner", role = "status",
      tags$span("You are in a demo.", tags$span(class = "sf-demo-more", "Changes are not saved.")),
      actionLink("leave_demo", "Leave demo"))
  })

  # The save state in words, for the head row. The sidebar and Design do
  # not repeat it. A demo says what its banner says: nothing is saved.
  # Where work that is in no file is kept, for the head row and Design.
  studio_kept_label <- function() if (sframe_in_webr()) "Saved in this browser" else "Saved in this session"
  studio_save_label <- reactive({
    if (is.null(rv$instrument)) {
      if (isTRUE(input$design_has_draft)) "Not yet saved to Studio" else "No questionnaire open"
    } else if (!is.null(rv$demo)) {
      "Demo, not saved"
    } else if (sframe_in_webr()) {
      at <- studio_when(rv$work$changed_at)
      if (nzchar(at)) paste(studio_kept_label(), at) else studio_kept_label()
    } else if (isTRUE(rv$session_only)) {
      studio_kept_label()
    } else if (!is.null(rv$saved_path) && !isTRUE(studio_written())) {
      "Changes not in the file"
    } else if (!is.null(rv$saved_path) ||
               (identical(rv$open_verification, "file") && isTRUE(studio_written()))) {
      "Saved to file"
    } else {
      studio_kept_label()
    }
  })
  output$studio_save_state <- renderText(studio_save_label())
  output$studio_head_title <- renderText(rv$instrument$meta$title %||% "")
  # Draft or Plan fixed, beside the title on every screen.
  output$studio_plan_badge <- renderUI({
    if (is.null(rv$instrument) || !is.null(rv$demo)) return(NULL)
    s <- studio_plan_state()
    tags$span(class = paste0("studio-plan-badge is-", s$id), id = "studio_plan_state",
              title = s$text, `aria-label` = s$text, s$label)
  })
  # In the browser version: a change that no downloaded copy holds, with the
  # download beside it.
  output$studio_copy_state <- renderUI({
    if (!sframe_in_webr() || is.null(rv$instrument) || !is.null(rv$demo) || isTRUE(studio_written())) return(NULL)
    tagList(tags$span(class = "studio-copy-note", id = "studio_copy_note",
                      if (is.null(rv$work$file_at)) "Not downloaded yet" else "Changed since your last download"),
            if (!is.null(sframe_download()$text)) downloadLink("head_sframe_dl", "Download a copy"))
  })
  outputOptions(output, "studio_save_state", suspendWhenHidden = FALSE)
  outputOptions(output, "studio_head_title", suspendWhenHidden = FALSE)
  # The browser tab reads SurveyStudio and the open questionnaire's title.
  observe({
    session$sendCustomMessage("studio-title", list(title = rv$instrument$meta$title %||% ""))
  })

  observeEvent(input$go_preview_btn, {
    switch_tab("preview")
  })

  observeEvent(input$add_choice_btn, {
    choice_id <- trim_or_null(input$choice_id)
    values <- parse_choice_values(input$choice_values)
    labels <- parse_lines(input$choice_labels)

    if (is.null(choice_id)) {
      showNotification("Answer option set ID is required.", type = "error")
      return()
    }
    if (length(values) == 0 || length(labels) == 0) {
      showNotification("Enter at least one value and label.", type = "error")
      return()
    }
    if (length(values) != length(labels)) {
      showNotification("Answer option values and labels must have the same length.", type = "error")
      return()
    }

    choice <- sframe_choice_set(
      id = choice_id,
      values = values,
      labels = labels,
      allow_other = isTRUE(input$choice_allow_other),
      randomise = isTRUE(input$choice_randomise)
    )
    existing <- choice_id %in% vapply(rv$builder$choices, function(x) x$id, character(1))
    state <- rv$builder
    state$choices <- upsert_component(state$choices, choice)
    set_builder_state(state)
    showNotification(
      if (existing) "Answer option set updated." else "Answer option set added.",
      type = "message"
    )
  })

  observeEvent(input$remove_choice_btn, {
    choice_id <- trim_or_null(input$remove_choice_id)
    if (is.null(choice_id)) {
      return()
    }
    in_use <- vapply(rv$builder$items, function(item) identical(item$choice_set, choice_id), logical(1))
    if (any(in_use)) {
      showNotification("That answer option set is still used by one or more questions.", type = "error")
      return()
    }
    state <- rv$builder
    state$choices <- remove_component(state$choices, choice_id)
    set_builder_state(state)
    showNotification("Answer option set deleted.", type = "message")
  })

  observeEvent(input$add_item_btn, {
    item_id <- trim_or_null(input$item_id)
    item_label <- trim_or_null(input$item_label)
    item_type <- input$item_type %||% "text"
    choice_set <- trim_or_null(input$item_choice_set)

    if (is.null(item_id) || is.null(item_label)) {
      showNotification("Question ID and question text are required.", type = "error")
      return()
    }
    if (item_type %in% c("single_choice", "multiple_choice", "likert") && is.null(choice_set)) {
      showNotification("Closed questions need an answer option set.", type = "error")
      return()
    }

    edits <- list(
      id = item_id,
      label = item_label,
      type = item_type,
      required = isTRUE(input$item_required),
      choice_set = if (item_type %in% c("single_choice", "multiple_choice", "likert")) choice_set else NULL,
      help = trim_or_null(input$item_help),
      placeholder = if (item_type %in% c("text", "textarea")) trim_or_null(input$item_placeholder) else NULL
    )

    ids <- vapply(rv$builder$items, function(x) x$id, character(1))
    existing <- item_id %in% ids
    # An edit applies the form's fields to the item already there, so reverse
    # coding, scale membership, the page and type settings survive it.
    item <- if (existing) {
      sframe_builder_update_item(rv$builder$items[[match(item_id, ids)]], edits)
    } else {
      sframe_builder_as_item(edits)
    }
    state <- rv$builder
    state$items <- upsert_component(state$items, item)
    set_builder_state(state)
    showNotification(if (existing) "Item updated." else "Item added.", type = "message")
  })

  observeEvent(input$remove_item_btn, {
    item_id <- trim_or_null(input$remove_item_id)
    if (is.null(item_id)) {
      return()
    }
    rv$builder <- drop_item_from_builder(rv$builder, item_id)
    showNotification("Item deleted. Related scale membership, branching, and checks were updated.", type = "message")
  })

  observeEvent(input$add_scale_btn, {
    scale_id <- trim_or_null(input$scale_id)
    scale_label <- trim_or_null(input$scale_label)
    scale_items <- input$scale_items %||% character(0)
    min_valid <- suppressWarnings(as.integer(input$scale_min_valid))

    if (is.null(scale_id) || is.null(scale_label)) {
      showNotification("Scale ID and label are required.", type = "error")
      return()
    }
    if (length(scale_items) == 0) {
      showNotification("Select at least one item for the scale.", type = "error")
      return()
    }
    if (is.na(min_valid) || min_valid < 1) {
      min_valid <- NULL
    }
    if (!is.null(min_valid) && min_valid > length(scale_items)) {
      showNotification("Minimum valid items must be less than or equal to the number of scale items.", type = "error")
      return()
    }

    scale <- sframe_scale(
      id = scale_id,
      label = scale_label,
      items = scale_items,
      method = input$scale_method %||% "mean",
      min_valid = min_valid,
      reverse_items = input$scale_reverse_items %||% NULL
    )
    existing <- scale_id %in% vapply(rv$builder$scales, function(x) x$id, character(1))
    state <- rv$builder
    state$scales <- upsert_component(state$scales, scale)
    set_builder_state(state)
    showNotification(if (existing) "Scale updated." else "Scale added.", type = "message")
  })

  observeEvent(input$remove_scale_btn, {
    scale_id <- trim_or_null(input$remove_scale_id)
    if (is.null(scale_id)) {
      return()
    }
    state <- rv$builder
    state$scales <- remove_component(state$scales, scale_id)
    set_builder_state(state)
    showNotification("Scale deleted.", type = "message")
  })

  observeEvent(input$add_branch_btn, {
    target <- trim_or_null(input$branch_item_id)
    depends_on <- trim_or_null(input$branch_depends_on)
    operator <- input$branch_operator %||% "=="
    value <- parse_branch_value(input$branch_value, operator)

    if (is.null(target) || is.null(depends_on)) {
      showNotification("Select both a target item and a controlling item.", type = "error")
      return()
    }
    if (identical(target, depends_on)) {
      showNotification("Choose a different controlling item for this branching rule.", type = "error")
      return()
    }
    if (is.null(value)) {
      showNotification("Enter a match value for the branching rule.", type = "error")
      return()
    }

    rule <- sframe_branch(
      item_id = target,
      depends_on = depends_on,
      operator = operator,
      value = value,
      action = input$branch_action %||% "show"
    )

    branch_key <- paste(target, depends_on, operator, input$branch_action %||% "show", sep = "|")
    existing_keys <- if (length(rv$builder$branching) == 0) {
      character(0)
    } else {
      vapply(rv$builder$branching, function(x) {
        paste(x$item_id, x$depends_on, x$operator, x$action, sep = "|")
      }, character(1))
    }

    if (branch_key %in% existing_keys) {
      idx <- match(branch_key, existing_keys)
      state <- rv$builder
      state$branching[[idx]] <- rule
      set_builder_state(state)
      showNotification("Branching rule updated.", type = "message")
    } else {
      state <- rv$builder
      state$branching <- c(state$branching, list(rule))
      set_builder_state(state)
      showNotification("Branching rule added.", type = "message")
    }
  })

  observeEvent(input$remove_branch_btn, {
    branch_key <- suppressWarnings(as.integer(input$remove_branch_key %||% NA))
    if (is.na(branch_key) || branch_key < 1 || branch_key > length(rv$builder$branching)) {
      return()
    }
    state <- rv$builder
    state$branching <- state$branching[-branch_key]
    set_builder_state(state)
    showNotification("Branching rule deleted.", type = "message")
  })

  observeEvent(input$add_check_btn, {
    check_id <- trim_or_null(input$check_id)
    item_id <- trim_or_null(input$check_item_id)
    check_type <- input$check_type %||% "attention"
    pass_values <- parse_check_values(input$check_pass_values)

    if (is.null(check_id) || is.null(item_id)) {
      showNotification("Check ID and the question it checks are required.", type = "error")
      return()
    }
    if (check_type %in% c("attention", "instructional") && is.null(pass_values)) {
      showNotification("Enter at least one pass value for this check.", type = "error")
      return()
    }

    check <- sframe_attention_check(
      id = check_id,
      item_id = item_id,
      type = check_type,
      pass_values = pass_values,
      fail_action = input$check_fail_action %||% "flag",
      label = trim_or_null(input$check_label),
      notes = trim_or_null(input$check_notes)
    )

    existing <- check_id %in% vapply(rv$builder$checks, function(x) x$id, character(1))
    state <- rv$builder
    state$checks <- upsert_component(state$checks, check)
    set_builder_state(state)
    showNotification(if (existing) "Check updated." else "Check added.", type = "message")
  })

  observeEvent(input$remove_check_btn, {
    check_id <- trim_or_null(input$remove_check_id)
    if (is.null(check_id)) {
      return()
    }
    state <- rv$builder
    state$checks <- remove_component(state$checks, check_id)
    set_builder_state(state)
    showNotification("Check deleted.", type = "message")
  })

  # A file that would replace a study already open is held here while Studio
  # asks, with what differs listed.
  studio_pending_open <- reactiveVal(NULL)
  studio_same_study <- function(a, b) {
    same <- function(x, y) length(x) == 1 && length(y) == 1 && nzchar(x) && identical(as.character(x), as.character(y))
    same(a$meta$created_at, b$meta$created_at) || same(a$meta$title, b$meta$title)
  }
  # TRUE when the file opens straight away.
  studio_ask_before_open <- function(loaded) {
    now <- rv$instrument
    if (is.null(now) || !is.null(rv$demo)) return(TRUE)
    same <- studio_same_study(now, loaded)
    changes <- if (same) sframe_studio_changes(now, loaded) else character(0)
    lost <- isTRUE(input$design_dirty) || !isTRUE(studio_written())
    if (!length(changes) && !(lost && !same)) return(TRUE)
    studio_pending_open(loaded)
    title <- now$meta$title %||% "The open questionnaire"
    showModal(modalDialog(
      title = if (same) "Open this version?" else "Open the other questionnaire?",
      tags$p(if (same) paste0("This file is another version of ", title, ", which is open. It differs like this:")
             else paste0("The file takes the place of ", title, ", which is open.")),
      if (length(changes)) tags$ul(id = "open_changes", lapply(utils::head(changes, 15), tags$li)),
      if (length(changes) > 15) tags$p(sprintf("%d more differences are not listed.", length(changes) - 15)),
      if (lost) tags$p(id = "open_lost", class = "plan-msg",
        "The open one has changes that are in no file yet. Choose Keep the open one, then press Download a copy to keep them."),
      if (!is.null(rv$responses)) tags$p("The responses loaded now are cleared."),
      footer = tagList(modalButton("Keep the open one"),
        actionButton("open_file_confirm", "Open the file", class = if (lost) "btn-danger" else "btn-primary sf-primary"))))
    FALSE
  }
  observeEvent(input$open_file_confirm, {
    removeModal()
    loaded <- studio_pending_open()
    studio_pending_open(NULL)
    if (!is.null(loaded)) studio_open_loaded(loaded)
  })
  observeEvent(input$instr_file, {
    req(input$instr_file)
    tryCatch({
      path <- sframe_validate_upload(input$instr_file, "sframe")
      loaded <- read_sframe(path)
      if (studio_ask_before_open(loaded)) studio_open_loaded(loaded)
    }, error = function(e) {
      msg <- studio_open_error_message(e, input$instr_file)
      # The questionnaire already open stays open, and keeps its own badge.
      if (is.null(rv$instrument)) rv$open_verification <- msg
      else rv$open_refused <- msg
      showNotification(msg, type = "error")
    })
    session$sendCustomMessage("studio-loaded", list())
  })
  studio_open_loaded <- function(loaded) {
      rv$open_refused <- NULL
      rv$builder <- builder_state_from_instrument(loaded)
      rv$instrument <- loaded
      rv$responses <- NULL
      rv$locked <- length(loaded$amendments %||% list()) > 0
      rv$saved_path <- NULL
      rv$written <- sframe_studio_written_hashes(loaded)
      rv$session_only <- FALSE
      rv$open_verification <- "file"
      rv$demo <- NULL
      sync_builder_inputs(rv$builder)
      showNotification("Questionnaire loaded. Showing the survey in Design, to try as respondents will.", type = "message")
      switch_tab("preview")
  }

  # -- Design -----------------------------------------------------------------
  # The builder on the Design screen is sent the open instrument whenever it
  # changes. A change that is the builder's own save is not sent back.
  # An instrument Studio cannot write as it is is not sent, and the reason
  # shows above the builder.
  # The builder is known by the content it last sent, so the same content
  # composed again by Studio is not sent back over a question being typed,
  # and a reference added on References goes to it as references alone.
  design_builder_has <- NULL
  design_content <- function(ins) tryCatch(sframe_content_hash(ins), error = function(e) NULL)
  design_out <- reactive(sframe_studio_sframe_text(rv$instrument))
  observe({
    out <- design_out()
    has <- isolate(design_content(rv$instrument))
    from_builder <- !is.null(has) && identical(has, design_builder_has)
    if (!from_builder) design_builder_has <<- has
    session$sendCustomMessage("surveyframe-design-sframe",
      list(text = out$text, problem = out$problem, from_builder = from_builder))
  })

  # A save in the builder is read and checked as a file would be, and
  # becomes the open instrument, as an opened file does. Loaded responses
  # stay while their item ids and choice codes still fit, and are cleared
  # with a message naming what changed when they do not.
  # The Plan dialog's How many respondents?, answered in R.
  observeEvent(input$builder_sample_size, {
    q <- input$builder_sample_size
    num <- function(x, d) { x <- suppressWarnings(as.numeric(x)); if (length(x) == 1 && is.finite(x)) x else d }
    res <- tryCatch(sframe_sample_size_for_method(
      as.character(q$method %||% ""), effect = num(q$effect, NULL), power = num(q$power, 0.8),
      alpha = num(q$alpha, 0.05), groups = as.integer(num(q$groups, 2)), predictors = as.integer(num(q$predictors, 1)),
      alternative = as.character(q$alternative %||% "two.sided")[1]),
      error = function(e) list(supported = FALSE, message = conditionMessage(e)))
    session$sendCustomMessage("surveyframe-sample-size", res)
  })

  # Whether the plan is fixed, for the builder. `settled` is FALSE while the
  # browser version is still reading its saved work back.
  observe({
    session$sendCustomMessage("surveyframe-plan-state",
      list(fixed = isTRUE(studio_locked()), settled = !isTRUE(rv$store_pending)))
  })

  # Host sets the web app address, and the builder never shows it, so a save
  # from the builder keeps the address Studio holds for the same study. The
  # seal is Studio's too.
  studio_keep_collection <- function(loaded) {
    before <- rv$instrument
    if (is.null(before)) return(loaded)
    was <- before$meta$created_at
    is <- loaded$meta$created_at
    if (is.null(is) || is.null(was) || identical(was, is)) {
      loaded$collection <- before$collection
      loaded$seal <- before$seal
    }
    loaded
  }

  # Why Studio could not take the draft the builder holds, or NULL.
  design_draft_problem <- reactiveVal(NULL)
  # A draft's edits, sent a moment after they are made. The questionnaire
  # Studio has open follows them. No file is written and nothing is said:
  # Save to Studio writes the file. A fixed plan takes no draft.
  observeEvent(input$builder_draft, {
    answer <- function(ok, message = "", instrument = NULL) {
      session$sendCustomMessage("surveyframe-design-saved",
        list(ok = ok, auto = TRUE, message = message, label = if (ok) studio_kept_label() else "",
             created_at = instrument$meta$created_at))
    }
    if (isTRUE(studio_locked()) || !is.null(design_out()$problem)) return(answer(FALSE))
    tryCatch({
      loaded <- suppressWarnings(read_sframe(text = input$builder_draft),
                                 classes = "sframe_amendment_warning")
      attr(loaded, "sframe_origin") <- NULL
      if (is.null(loaded$meta$created_at)) {
        loaded$meta$created_at <- rv$instrument$meta$created_at %||%
          format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
      }
      loaded <- studio_keep_collection(loaded)
      design_builder_has <<- design_content(loaded)
      if (is.null(rv$saved_path)) rv$session_only <- TRUE
      rv$builder <- builder_state_from_instrument(loaded)
      rv$instrument <- loaded
      rv$open_verification <- "design"
      sync_builder_inputs(rv$builder)
      design_draft_problem(NULL)
      answer(TRUE, instrument = loaded)
    }, error = function(e) {
      design_draft_problem(conditionMessage(e))
      answer(FALSE, conditionMessage(e))
    })
  })

  observeEvent(input$builder_sframe, {
    design_draft_problem(NULL)
    if (!is.null(design_out()$problem)) {
      session$sendCustomMessage("surveyframe-design-saved",
        list(ok = FALSE, message = design_out()$problem))
      return()
    }
    tryCatch({
      # The builder carries the log it was sent, so changed content reads
      # with a log that does not end at it, until the dialog records it.
      loaded <- suppressWarnings(read_sframe(text = input$builder_sframe),
                                 classes = "sframe_amendment_warning")
      loaded <- studio_keep_collection(loaded)
      before <- rv$instrument
      locked <- studio_locked()
      if (!locked) {
        # A draft saves freely: the builder's text is no file, so it
        # carries no load record. The builder writes no created_at, so the
        # first save stamps it and later saves keep it.
        attr(loaded, "sframe_origin") <- NULL
        if (is.null(loaded$meta$created_at)) {
          loaded$meta$created_at <- before$meta$created_at %||%
            format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
        }
      }
      # A locked questionnaire that changed goes through the amendment
      # dialog. Studio keeps the open instrument as the earlier version.
      tracked <- locked && !is.null(before)
      # A plan change once responses are loaded is a design amendment,
      # with the blocks it changed in the deviation report.
      plan_report <- if (!is.null(before) && !is.null(rv$responses))
        sframe_studio_plan_change_report(before, loaded)
      if (tracked && !identical(sframe_content_hash(loaded), sframe_content_hash(before))) {
        amend_dlg$open(before, loaded,
          start_label = if (is.null(plan_report)) "Saved from Design. The questionnaire open before this save is kept as the earlier version."
            else "The plan changed after the responses were loaded, so this is a design amendment.",
          defaults = if (is.null(plan_report)) list() else
            list(reason_code = "model_respecification", deviation_report = plan_report),
          allow_new = TRUE,
          # Save to Studio was pressed in the builder's own tab when that
          # tab is open, so the same question shows there too.
          ask_tab = TRUE,
          on_apply = function(new, how) {
            # Sent back to the builder, so it holds the log and version.
            design_builder_has <<- NULL
            msg <- studio_apply_amended(new, how)
            saved <- studio_write_open(rv$instrument)
            rv$instrument <- saved$instrument
            rv$builder <- builder_state_from_instrument(saved$instrument)
            rv$open_verification <- "design"
            session$sendCustomMessage("surveyframe-design-saved",
              list(ok = TRUE, message = paste(msg, saved$message), label = saved$label,
                   created_at = saved$instrument$meta$created_at))
          },
          on_cancel = function() {
            session$sendCustomMessage("surveyframe-design-saved",
              list(ok = FALSE, message = "Nothing was saved. The changes are still in Design."))
          })
        return(invisible(NULL))
      }
      # The questionnaire is written to the launch folder and read back,
      # and the file as read is the open questionnaire.
      saved <- studio_write_open(loaded)
      loaded <- saved$instrument
      design_builder_has <<- design_content(loaded)
      rv$builder <- builder_state_from_instrument(loaded)
      cleared <- if (!is.null(rv$responses) && !is.null(rv$instrument))
        sframe_studio_response_change(rv$instrument, loaded)
      rv$instrument <- loaded
      if (!is.null(cleared)) {
        rv$responses <- NULL
        showNotification(cleared, type = "warning", duration = 12)
      }
      rv$open_verification <- "design"
      sync_builder_inputs(rv$builder)
      session$sendCustomMessage("surveyframe-design-saved",
        list(ok = TRUE, message = saved$message, label = saved$label,
             created_at = loaded$meta$created_at))
    }, error = function(e) {
      session$sendCustomMessage("surveyframe-design-saved",
        list(ok = FALSE, message = paste("Studio could not open it:", conditionMessage(e))))
    })
  })

  # The answer to the amendment question from the builder in its own tab.
  observeEvent(input$builder_amend_answer, {
    amend_dlg$answer(input$builder_amend_answer$answer)
  })

  output$design_status <- renderUI({
    ins <- rv$instrument
    problem <- design_out()$problem
    waits <- design_draft_problem()
    if (!is.null(problem)) {
      tags$div(class = "plan-msg", problem)
    } else if (!is.null(waits)) {
      tags$div(class = "plan-msg", id = "design_draft_waits",
               paste("Your last edit is kept here and not yet in Studio:", waits))
    } else if (is.null(ins)) {
      # Short, so the head stays 1 row with Save to Studio at 1280 px.
      # A draft with content in the builder is not yet saved, which is
      # different from no questionnaire.
      if (isTRUE(input$design_has_draft)) {
        tags$p(class = "hint", "Not yet saved to Studio.")
      } else {
        tags$p(class = "hint", "Build a questionnaire here or open a file.")
      }
    } else {
      warn <- tryCatch(sframe_ahp_limit_notes(ins), error = function(e) character(0))
      where <- if (isTRUE(rv$session_only)) {
        "Download the .sframe to keep it."
      } else if (!is.null(rv$saved_path)) {
        paste0("Saved to ", rv$saved_path, ".")
      }
      tagList(
        tags$p(class = "hint", paste0(
          "Editing: ", ins$meta$title %||% "Untitled", " (",
          ins$meta$version %||% "", ")")),
        if (!is.null(where)) tags$p(class = "hint design-saved-path", id = "design_saved_path", where),
        if (length(warn)) tags$div(class = "plan-msg", id = "design_ahp_warning", warn[1]))
    }
  })

  # The notes validate_sframe() gives on what a respondent may skip, said
  # on Design once the questionnaire is saved to Studio.
  output$design_warnings <- renderUI({
    ins <- rv$instrument
    if (is.null(ins)) return(NULL)
    notes <- tryCatch(sframe_required_notes(ins), error = function(e) character(0))
    if (!length(notes)) return(NULL)
    tags$div(class = "design-warnings", id = "design_required_warning",
      lapply(notes, function(n) tags$p(class = "plan-msg", n)))
  })

  # -- Collect ----------------------------------------------------------------
  output$host_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("set up the Google Sheet for it")
    }
  })
  output$collect_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("collect responses for it")
    }
  })

  # What Host and Collect remember about the open study. A demo remembers
  # nothing: its changes are not kept.
  collect_key <- reactive(if (is.null(rv$demo)) sframe_collect_key(rv$instrument) else "")
  collect_now <- reactive({
    key <- collect_key()
    if (!nzchar(key)) return(list())
    rv$collect[[key]] %||% list()
  })
  collect_remember <- function(...) {
    key <- isolate(collect_key())
    if (!nzchar(key)) return(invisible())
    new <- list(...)
    all <- isolate(rv$collect)
    now <- all[[key]] %||% list()
    for (n in names(new)) now[[n]] <- new[[n]]
    if (identical(now, all[[key]] %||% list())) return(invisible())
    all[[key]] <- now
    # The browser holds the 20 studies worked on last.
    all <- c(all[setdiff(names(all), key)], all[key])
    rv$collect <- utils::tail(all, 20)
    sframe_collect_store_write(key, now)
    invisible()
  }

  # The places the link is shared, each with its name, its marker and about
  # how many people get the link. Kept with the study's Host and Collect
  # memory. A demo's list lasts for the session.
  places_session <- reactiveVal(list())
  collect_places <- reactive(if (nzchar(collect_key())) collect_now()$places %||% list() else places_session())
  places_field <- function(places, field) vapply(places, function(p) as.character(p[[field]] %||% "")[1], character(1))
  place_markers <- reactive(places_field(collect_places(), "marker"))
  place_names <- reactive(stats::setNames(places_field(collect_places(), "name"), place_markers()))
  collect_set_places <- function(places) {
    places_session(places)
    collect_remember(places = if (length(places)) places)
  }
  place_problem <- reactiveVal(NULL)
  observeEvent(input$place_add, {
    name <- trimws(input$place_name %||% "")
    marker <- tolower(trimws(input$place_marker %||% ""))
    people <- suppressWarnings(as.numeric(input$place_people %||% NA))[1]
    why <- if (!nzchar(name)) "Name the place."
      else sframe_place_marker_problem(marker, place_markers())
    if (is.null(why) && (is.na(people) || people < 1))
      why <- "Say about how many people will get this link, so a group too small for a marker can be caught."
    place_problem(why)
    if (!is.null(why)) return()
    collect_set_places(c(collect_places(), list(list(name = name, marker = marker, people = round(people)))))
    updateTextInput(session, "place_name", value = "")
    updateTextInput(session, "place_marker", value = "")
    updateNumericInput(session, "place_people", value = NA)
  })
  observeEvent(input$place_remove, {
    collect_set_places(Filter(function(p) !identical(p$marker, input$place_remove), collect_places()))
  })
  output$place_problem <- renderUI({
    if (is.null(place_problem())) return(NULL)
    tags$p(class = "plan-msg", id = "place_problem_text", role = "alert", place_problem())
  })
  output$collect_places_list <- renderUI({
    places <- collect_places()
    if (!length(places)) return(NULL)
    url <- trimws(input$collect_survey_link %||% "")
    rows <- lapply(places, function(p) {
      few <- as.numeric(p$people %||% NA) < sframe_place_small
      field <- paste0("place_link_", gsub("-", "_", p$marker, fixed = TRUE))
      tags$li(class = "sf-place", `data-marker` = p$marker,
        tags$p(tags$strong(p$name), sprintf(" (%s), about %s", p$marker, sframe_count_noun(p$people, "person", "people"))),
        if (isTRUE(few)) tags$p(class = "plan-msg",
          sprintf("Fewer than %d people may get this link, so its marker can identify them. Join this place with another, or share the link without a marker.", sframe_place_small)),
        if (nzchar(url)) tags$div(class = "sf-copy-row",
          tags$div(class = "form-group",
            tags$label(`for` = field, paste("Link for", p$name)),
            tags$input(id = field, type = "text", class = "form-control", readonly = NA,
                       value = sframe_place_link(url, p$marker))),
          studio_copy_button(paste("Copy the link for", p$name), input = field))
        else tags$p(class = "hint", sprintf("Its link ends in ?place=%s. It shows here once the survey link to share is in.", p$marker)),
        tags$button(type = "button", class = "btn sf-tertiary", `aria-label` = paste("Remove", p$name),
          onclick = sprintf("Shiny.setInputValue('place_remove', '%s', {priority: 'event'})", p$marker), "Remove"))
    })
    # The file holds the list it was made with, so a change to the list needs
    # the file again. Until then a new marker is stored as unknown.
    made <- as.character(unlist(collect_now()$places_file))
    stale <- !is.null(collect_now()$survey_file_at) && !setequal(made, place_markers())
    tagList(
      tags$ul(class = "sf-places", id = "collect_places_rows", rows),
      if (stale) tags$p(class = "plan-msg", id = "places_file_stale", role = "status",
        "The list changed after you last downloaded the survey file. Download it again and replace the page on your host. Until then, a marker the page does not know is stored as unknown."))
  })
  # Whether the survey asks for an access code, and the days that was
  # switched on or off or the code changed. Kept beside the collection
  # address on this computer, and outside the .sframe file, whose format has
  # no field for it. The code itself is never here.
  access_session <- reactiveVal(NULL)
  access_state <- reactive((if (nzchar(collect_key())) collect_now()$access else access_session()) %||% list(on = FALSE))
  access_on <- reactive(isTRUE(access_state()$on))
  access_record <- function(what) {
    now <- isolate(access_state())
    now$on <- !identical(what, "off")
    now$changes <- c(now$changes %||% list(), list(list(at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), what = what)))
    access_session(now)
    collect_remember(access = now)
  }
  observeEvent(input$access_on, {
    if (!identical(isTRUE(input$access_on), access_on())) access_record(if (isTRUE(input$access_on)) "on" else "off")
  }, ignoreInit = TRUE)
  observeEvent(input$access_changed, access_record("changed"))
  output$access_log <- renderUI({
    log <- access_state()$changes
    if (!length(log)) return(NULL)
    words <- c(on = "Switched on", off = "Switched off", changed = "Code changed")
    day <- function(at) sframe_plan_date_when(as.POSIXct(at, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), time = FALSE)
    tagList(
      if (!access_on()) tags$p(class = "plan-msg", id = "access_off_note", role = "status",
        "Delete the script property ACCESS_CODE before you share a survey file that does not ask for a code. While it is there, the collector refuses answers that come without one. Then send the test again."),
      tags$ul(class = "hint", id = "access_log_rows",
        lapply(log, function(e) tags$li(sprintf("%s: %s.", words[[e$what]], day(e$at))))))
  })
  # The last file downloaded may not match the switch.
  output$collect_file_access <- renderUI({
    now <- collect_now()
    test <- host_test_kept()
    tagList(
      if (!is.null(now$survey_file_at) && !identical(isTRUE(now$survey_file_access), access_on()))
        tags$p(class = "plan-msg", id = "access_file_stale", role = "status",
          if (access_on()) "The survey file you downloaded last does not ask for the access code. Download it again and replace the page on your host before you add the code to the script."
          else "The survey file you downloaded last still asks for an access code. Download it again and replace the page on your host."),
      if (access_on() && !is.null(test) && identical(test$access_state, "off"))
        tags$p(class = "plan-msg", id = "access_not_set", role = "status",
          "The script had no access code at the last test, so anyone with the link can answer. Add ACCESS_CODE as on Host, then send the test again."))
  })
  # The columns the survey sends, the place among them when a list is kept.
  host_columns <- reactive(c(as.character(sframe_response_template_columns(rv$instrument)),
                             if (length(collect_places())) sframe_place_column))

  # The Host test. The page posts 1 test answer to the web app and hands
  # the reply back. A pass counts for the address it was sent to and the
  # columns it sent, so a new address, or a new question, needs a new test.
  # It is remembered on this computer, never in the .sframe file.
  host_endpoint <- reactive(trimws(input$collect_endpoint %||% ""))
  host_last <- reactiveVal(NULL)
  host_session_pass <- reactiveVal(NULL)
  observeEvent(input$host_test_btn, {
    req(rv$instrument)
    url <- host_endpoint()
    req(nzchar(url))
    cols <- host_columns()
    host_last(list(url = url, pass = FALSE, text = "Sending the test answer.", columns = as.character(cols)))
    session$sendCustomMessage("sf_host_test", list(url = url, columns = as.list(cols),
      body = list(`__surveyframe_action` = "test", columns = as.list(cols),
                  answer = list(source = "SurveyStudio test",
                                sent_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")))))
  })
  observeEvent(input$host_test_result, {
    res <- input$host_test_result
    url <- as.character(res$url %||% "")[1]
    asks <- access_on()
    verdict <- studio_host_verdict(res, asks)
    code_state <- as.character(res$reply$access %||% "")[1]
    sent <- host_last()$columns %||% host_columns()
    host_last(c(verdict, list(url = url)))
    if (identical(url, host_endpoint())) {
      host_session_pass(if (isTRUE(verdict$pass)) list(url = url, columns = sent, access = asks, access_state = code_state))
      collect_remember(test = if (isTRUE(verdict$pass))
        c(list(url = url, at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), columns = sent),
          if (asks) list(access = TRUE, access_state = code_state)))
    }
  })
  # A demo's pass counts for this session.
  host_test_kept <- reactive({
    test <- collect_now()$test %||% (if (!is.null(rv$demo)) host_session_pass())
    if (is.null(test) || !identical(test$url, host_endpoint())) return(NULL)
    test
  })
  # Questions added since the test, whose columns the Sheet may lack.
  host_new_columns <- reactive({
    test <- host_test_kept()
    if (is.null(test) || is.null(rv$instrument)) return(character(0))
    setdiff(host_columns(), as.character(unlist(test$columns)))
  })
  host_passed_state <- reactive({
    nzchar(host_endpoint()) && !is.null(host_test_kept()) && !length(host_new_columns()) &&
      identical(isTRUE(host_test_kept()$access), access_on()) &&
      !isTRUE(host_storage_differs())
  })
  # A sealed plan names where its answers go. A web app address means a
  # Google Sheet, so with another place sealed the change is an amendment.
  host_storage_differs <- reactive({
    ins <- rv$instrument
    place <- ins$study$storage$place
    nzchar(host_endpoint()) && length(ins$seal %||% list()) > 0 &&
      !is.null(place) && !identical(place, "google_sheet")
  })
  output$host_storage_note <- renderUI({
    if (!isTRUE(host_storage_differs())) return(NULL)
    tags$div(class = "plan-msg", id = "host_storage_differs", role = "status",
      tags$p(sprintf("The sealed plan stores the answers in another place: %s. This address sends them to a Google Sheet, so the change is recorded as an amendment first.",
                     sframe_storage_label(rv$instrument$study$storage$place))),
      actionButton("host_storage_amend", "Record the change", class = "btn-outline sf-secondary"))
  })
  observeEvent(input$host_storage_amend, {
    before <- rv$instrument
    req(before)
    after <- before
    after$study$storage$place <- "google_sheet"
    amend_dlg$open(before, after,
      start_label = "The answers are now stored in a Google Sheet.",
      on_apply = function(applied, how) {
        studio_apply_amended(applied, how)
        collect_take_endpoint(input$collect_endpoint)
      })
  })
  output$collect_test_why <- renderUI({
    new <- host_new_columns()
    tags$p(class = "hint", id = "collect_test_why_text",
      if (length(new)) {
        paste0("The questionnaire has changed since the last test. The Sheet has not been checked for ",
               if (length(new) == 1) "this new column: " else "these new columns: ",
               paste(utils::head(new, 8), collapse = ", "),
               if (length(new) > 8) sprintf(" and %d more", length(new) - 8), ". Send 1 more test answer.")
      } else if (!is.null(host_test_kept()) && !identical(isTRUE(host_test_kept()$access), access_on())) {
        if (access_on()) "The access code was switched on after the last test. Send 1 more test answer, so Studio can see that the script knows how to check a code."
        else "The access code was switched off after the last test. Send 1 more test answer, so Studio can see that the script no longer asks for it."
      } else if (!is.null(rv$instrument$collection$endpoint)) {
        "The web app address was found with this questionnaire. Send 1 test answer from this computer to unlock the survey file."
      } else {
        "The link to share and the survey file show here once a test answer reaches the Sheet through this web app URL."
      })
  })
  output$collect_connected <- renderUI({
    test <- host_test_kept()
    req(test)
    day <- suppressWarnings(as.POSIXct(test$at %||% "", format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
    sheet <- sframe_sheet_link(input$collect_sheet_url)
    tags$p(class = "sf-test-pass", id = "collect_connected_text", role = "status",
      if (is.na(day)) "Connected." else sprintf("Connected. Tested on %s %s.", as.integer(format(day, "%d")), format(day, "%B %Y")),
      if (!is.null(sheet)) tagList(" ", tags$a(href = sheet, target = "_blank", rel = "noopener", "Open my Google Sheet")))
  })
  # The study's Sheet, one press away when its answers are wanted.
  output$responses_sheet_link <- renderUI({
    sheet <- sframe_sheet_link(input$collect_sheet_url)
    if (is.null(sheet)) return(NULL)
    tags$p(tags$a(id = "open_my_sheet", href = sheet, target = "_blank", rel = "noopener",
                  class = "btn btn-outline sf-secondary", "Open my Google Sheet"))
  })
  output$host_passed <- host_passed_state
  outputOptions(output, "host_passed", suspendWhenHidden = FALSE)
  output$host_test_status <- renderUI({
    last <- host_last()
    if (is.null(last) || !identical(last$url, host_endpoint())) return(NULL)
    tags$p(class = if (isTRUE(last$pass)) "sf-test-pass" else "plan-msg",
           role = "status", last$text)
  })

  # Host and Collect are filled when a study opens: the address it carries,
  # and what this computer remembers of it. A later edit of the same study
  # leaves the boxes alone.
  collect_filled <- NULL
  observeEvent(list(collect_key(), rv$store_pending), {
    key <- collect_key()
    # A demo's name, so what is typed in a demo stays in it.
    now_open <- if (is.null(rv$demo)) key else paste("demo", rv$demo)
    if (identical(now_open, collect_filled)) return()
    first <- is.null(collect_filled)
    # A study's first save gives it its key. What was typed before then stays.
    typed <- identical(collect_filled, "") && is.null(rv$demo) &&
      any(nzchar(c(input$collect_endpoint %||% "", input$collect_sheet_url %||% "")))
    unsaved <- identical(collect_filled, "")
    collect_filled <<- now_open
    if (nzchar(key) && is.null(rv$collect[[key]])) {
      kept <- sframe_collect_store_read(key)
      if (length(kept)) rv$collect[[key]] <- kept
    }
    now <- collect_now()
    fill <- function(id, value) {
      value <- as.character(value %||% "")[1]
      if (!nzchar(value) && (typed || (first && !nzchar(input[[id]] %||% "")))) return()
      updateTextInput(session, id, value = value)
    }
    fill("collect_endpoint", if (is.null(rv$instrument)) "" else sframe_collection_endpoint(rv$instrument))
    fill("collect_sheet_url", now$sheet_url)
    # The Responses box follows, so another study's Sheet never stays in it.
    if (nzchar(now$sheet_url %||% "") || !unsaved) fill("sheet_url", now$sheet_url)
    fill("collect_survey_link", now$survey_link)
    # What was set in a study with no key yet goes with its first save.
    if (unsaved && nzchar(key)) {
      if (is.null(now$access) && !is.null(access_session())) collect_remember(access = access_session())
      if (is.null(now$places) && length(places_session())) collect_remember(places = places_session())
      now <- collect_now()
    }
    access_session(NULL)
    places_session(list())
    updateCheckboxInput(session, "access_on", value = isTRUE(now$access$on))
    if (typed) {
      if (!nzchar(sframe_collection_endpoint(rv$instrument))) collect_take_endpoint(input$collect_endpoint)
      if (is.null(now$sheet_url)) collect_remember(sheet_url = trimws(input$collect_sheet_url %||% ""))
    }
  }, ignoreNULL = FALSE)

  # The address goes into the questionnaire with its date. It is no change
  # of content, so a fixed plan takes it with no amendment.
  collect_take_endpoint <- function(url) {
    url <- trimws(url %||% "")
    ins <- isolate(rv$instrument)
    if (is.null(ins) || !is.null(isolate(rv$demo))) return(invisible())
    if (nzchar(url) && isTRUE(isolate(host_storage_differs()))) return(invisible())
    if (nzchar(url) && !grepl("^https?://\\S+$", url)) return(invisible())
    if (identical(url, sframe_collection_endpoint(ins))) return(invisible())
    ins <- sframe_set_collection_endpoint(ins, url)
    state <- isolate(rv$builder)
    state$collection <- ins$collection
    rv$builder <- state
    rv$instrument <- ins
    invisible()
  }
  collect_endpoint_typed <- shiny::debounce(reactive(input$collect_endpoint), 700)
  observeEvent(collect_endpoint_typed(), collect_take_endpoint(collect_endpoint_typed()), ignoreInit = TRUE)
  observeEvent(input$collect_survey_link, {
    collect_remember(survey_link = trimws(input$collect_survey_link))
  }, ignoreInit = TRUE)

  # The sheet given in step 1 is the one the Responses screen reads.
  observeEvent(input$collect_sheet_url, {
    collect_remember(sheet_url = trimws(input$collect_sheet_url))
    updateTextInput(session, "sheet_url", value = trimws(input$collect_sheet_url))
  }, ignoreInit = TRUE)

  # -- Sealing the survey -------------------------------------------------------
  output$seal_body <- renderUI({
    ins <- rv$instrument
    req(ins)
    s <- sframe_seal_state(ins)
    has_responses <- !is.null(rv$responses)
    amended <- length(ins$amendments %||% list()) > 0
    if (identical(s$state, "draft") && has_responses) return(tags$p(class = "hint",
      "Responses are loaded, so the plan is fixed already and each change is recorded. A seal from today cannot show that the plan came first."))
    btn <- function(label, primary) actionButton("seal_btn", label, icon = shiny::icon("lock"),
      class = if (primary) "btn-primary sf-primary" else "sf-secondary")
    place <- sframe_storage_label(ins$study$storage$place)
    if (identical(s$state, "draft")) return(tagList(
      tags$p(class = "hint",
        "Sealing fixes this version of the questions, scales and analysis plan. Until then you can edit, save, export and share the draft freely. After it, each change is recorded as an amendment."),
      btn(if (amended) "Seal this version" else "Seal survey", isTRUE(host_passed_state()))))
    tagList(
      tags$p(class = "sf-test-pass", id = "seal_line", role = "status", sframe_seal_sentence(ins)),
      if (nzchar(place)) tags$p(class = "hint", id = "seal_storage", paste0("Answers are stored in: ", place, ".")),
      tags$p(class = "hint",
        "The seal is in the .sframe file. Download a copy, and send 1 to your supervisor if you have one: a person who holds the sealed copy can compare it with the final study."),
      tags$div(class = "sf-plan-date-row",
        if (!is.null(sframe_download()$text)) downloadButton("seal_sframe_dl",
          if (identical(s$state, "sealed")) "Download the sealed copy" else "Download the amended copy", class = "sf-secondary"),
        if (identical(s$state, "amended")) btn("Seal this version", FALSE)))
  })
  seal_note <- reactiveVal(NULL)
  output$seal_note <- renderUI({
    if (is.null(seal_note())) return(NULL)
    tags$p(class = "plan-msg", id = "seal_problem", role = "alert", seal_note())
  })
  # Asked from Host and from More actions.
  observeEvent(input$seal_btn, studio_ask_seal())
  observeEvent(input$seal_menu, studio_ask_seal())
  studio_ask_seal <- function() {
    ins <- rv$instrument
    if (is.null(ins)) {
      showNotification("Open or build a questionnaire first.", type = "warning")
      return()
    }
    s <- sframe_seal_state(ins)
    if (identical(s$state, "sealed") || (identical(s$state, "draft") && !is.null(rv$responses))) {
      switch_tab("host")
      return()
    }
    seal_note(NULL)
    first <- identical(s$state, "draft") && !length(ins$amendments %||% list())
    kept <- ins$study$storage %||% list()
    place <- kept$place %||% (if (nzchar(host_endpoint())) "google_sheet" else character(0))
    showModal(modalDialog(
      title = if (first) "Seal this survey?" else "Seal this version?",
      tags$p(sprintf("This fixes version %s of the questions, scales and analysis plan. From then on, each change is recorded as an amendment, with what changed and why.",
                     ins$meta$version %||% "")),
      if (first) tagList(
        radioButtons("seal_storage", "Where will the answers be stored?", selected = place,
                     choices = stats::setNames(names(sframe_storage_places), unname(sframe_storage_places))),
        textInput("seal_access", "Who can see the answers? (optional)", value = kept$access %||% "", width = "100%",
                  placeholder = "The researcher and 1 supervisor."),
        textInput("seal_retention", "How long will they be kept? (optional)", value = kept$retention %||% "", width = "100%",
                  placeholder = "Deleted 1 year after the report."),
        tags$p(class = "hint", "The link to your Google Sheet is never put in the file.")),
      tags$p(class = "hint",
        "The seal holds the version, today's date from this computer and a fingerprint of the content. It shows whether this version changed since. It cannot show that no other copy was sealed: a copy sent to your supervisor, or a dated receipt, shows that."),
      uiOutput("seal_note"),
      footer = tagList(modalButton("Not yet"),
                       actionButton("seal_confirm", if (first) "Seal survey" else "Seal this version", class = "btn-primary sf-primary"))))
  }
  observeEvent(input$seal_confirm, {
    ins <- rv$instrument
    req(ins)
    first <- !length(ins$seal %||% list()) && !length(ins$amendments %||% list())
    if (isTRUE(input$design_dirty)) {
      seal_note("Design has changes that are not in Studio yet. Choose Not yet, save them there, then seal.")
      return()
    }
    if (first && !isTRUE(input$seal_storage %in% names(sframe_storage_places))) {
      seal_note("Choose where the answers will be stored.")
      return()
    }
    sealed <- tryCatch({
      # A draft carries no load record, as when it is saved.
      if (!isTRUE(studio_locked())) attr(ins, "sframe_origin") <- NULL
      if (first) {
        # What the dialog shows is what is sealed, a cleared box included.
        for (k in c("access", "retention")) if (!is.null(ins$study$storage)) ins$study$storage[[k]] <- NULL
        seal_sframe(ins, storage = input$seal_storage, access = input$seal_access, retention = input$seal_retention)
      } else seal_sframe(ins)
    }, error = function(e) e)
    if (inherits(sealed, "error")) {
      seal_note(paste("Not sealed:", conditionMessage(sealed)))
      return()
    }
    removeModal()
    rv$builder <- builder_state_from_instrument(sealed)
    rv$instrument <- sealed
    sync_builder_inputs(rv$builder)
    saved <- studio_write_open(sealed)
    if (!is.null(rv$saved_path) && !isTRUE(rv$session_only)) rv$instrument <- saved$instrument
    switch_tab("host")
    showNotification(sprintf("Sealed as version %s. Download the sealed copy and keep it.", sealed$meta$version %||% ""),
                     type = "message", duration = 10)
  })

  # -- Dating the plan ----------------------------------------------------------
  # The questionnaire is dated as Studio holds it and saves it, so the
  # receipt matches the .sframe file Studio writes and the report checks.
  plan_date_now <- reactive({
    req(rv$instrument)
    if (is.null(rv$plan_receipt)) return(NULL)
    tryCatch(sframe_check_plan_date(rv$instrument, rv$plan_receipt, rv$responses),
             error = function(e) NULL)
  })
  plan_date_status <- reactiveVal(NULL)
  output$plan_date_open <- reactive(!is.null(rv$instrument))
  outputOptions(output, "plan_date_open", suspendWhenHidden = FALSE)
  output$plan_date_body <- renderUI({
    req(rv$instrument)
    pd <- plan_date_now()
    has_responses <- is.data.frame(rv$responses) && nrow(rv$responses) > 0
    status <- plan_date_status()
    dated <- !is.null(pd) && identical(pd$status, "dated")
    # Only a sealed version is worth dating: a draft still changes.
    if (is.null(pd) && !has_responses && !identical(sframe_seal_state(rv$instrument)$state, "sealed")) {
      return(tags$p(class = "hint", id = "plan_date_seal_first",
        if (length(rv$instrument$seal %||% list())) "The survey changed after it was sealed. Seal this version above first. Then you can date it."
        else "Seal the survey above first. Then you can date the sealed plan with an outside time stamp service."))
    }
    keep <- if (!is.null(rv$plan_receipt)) tags$div(class = "sf-plan-date-row",
      downloadButton("plan_receipt_dl", "Download the receipt", class = "sf-secondary"),
      downloadButton("plan_dated_sframe_dl", "Download the dated questionnaire", class = "sf-secondary"))
    tagList(
      if (is.null(pd)) tagList(
        tags$p(class = "hint",
          if (has_responses)
            "Responses are loaded already, so a receipt from today cannot show that the plan came first. It shows that this questionnaire and plan existed by today."
          else "Get a dated receipt showing that this questionnaire and plan existed before your first response.",
          if (!sframe_in_webr()) " Only a 64-character fingerprint is sent. Your questions, plan and name stay on this computer."),
        if (!has_responses) tags$p(class = "hint",
          "Do this last, just before you collect. The web app address is not part of what is dated, so you can add or change it later.")),
      if (!is.null(pd) && identical(pd$status, "other_plan") && !has_responses)
        tags$p(class = "plan-msg", role = "status",
               "The questionnaire has changed since it was dated. Date it again before you collect."),
      if (!is.null(pd) && !identical(pd$status, "other_plan"))
        tags$div(class = if (dated) "sf-test-pass" else "plan-msg",
          tags$p(role = "status",
                 if (dated)
                   paste0("Dated ", sframe_plan_date_when(pd$dated_at),
                          if (!is.na(pd$service)) paste0(", by ", pd$service), ". ",
                          "Download the receipt and the dated questionnaire, and keep both.")
                 else pd$sentence),
          keep),
      if (!is.null(pd) && identical(pd$status, "other_plan")) keep,
      if (!is.null(status)) tags$p(class = "plan-msg", role = "alert", status),
      if (sframe_in_webr()) tagList(
        tags$p(class = "hint", "Here in the browser, date the plan in 1 of 3 ways:"),
        tags$ol(
          tags$li("Register the plan on OSF, which is free, works on a phone and dates it in public. Attach the .sframe file and the plan note."),
          tags$li("Send the plan note to your supervisor by e-mail. A person is then the witness. The report does not count it as a receipt."),
          tags$li("Date the plan note on a time stamp website, then add the .tsr file it returns here."))
      ),
      # Host has 1 primary button at a time, so this one is primary only once
      # the Google Sheet steps are done, and never after the plan is dated.
      tags$div(class = "sf-plan-date-row",
        if (!sframe_in_webr()) actionButton("plan_date_btn", if (is.null(pd)) "Date the plan" else "Date it again",
          class = if (!dated && isTRUE(host_passed_state())) "btn-primary sf-primary" else "sf-secondary"),
        downloadButton("plan_note_dl", "Save the plan note", class = "sf-secondary")),
      fileInput("plan_receipt_in", "Add a receipt (.tsr)", accept = c(".tsr", ".tst", "application/timestamp-reply"))
    )
  })
  observeEvent(input$plan_date_btn, {
    req(rv$instrument)
    plan_date_status(NULL)
    tmp <- tempfile(fileext = ".tsr")
    on.exit(unlink(tmp), add = TRUE)
    res <- tryCatch(sframe_date_plan(rv$instrument, tmp), error = function(e) e)
    if (inherits(res, "error")) {
      plan_date_status(conditionMessage(res))
      return()
    }
    rv$plan_receipt <- readBin(tmp, "raw", file.size(tmp))
  })
  observeEvent(input$plan_receipt_in, {
    f <- input$plan_receipt_in
    req(f$datapath)
    plan_date_status(NULL)
    bytes <- readBin(f$datapath, "raw", file.size(f$datapath))
    pd <- tryCatch(sframe_check_plan_date(rv$instrument, bytes, rv$responses), error = function(e) NULL)
    if (is.null(pd) || identical(pd$status, "invalid")) {
      plan_date_status(paste0("That file is not a receipt this questionnaire can use",
                              if (!is.null(pd)) paste0(": ", pd$sentence) else "."))
      return()
    }
    rv$plan_receipt <- bytes
  })
  output$plan_note_dl <- downloadHandler(
    filename = function() paste0(collect_file_stem(), "_plan_note.txt"),
    content = function(file) sframe_plan_note(rv$instrument, file))
  output$plan_receipt_dl <- downloadHandler(
    filename = function() paste0(collect_file_stem(), ".tsr"),
    content = function(file) writeBin(rv$plan_receipt, file))
  output$plan_dated_sframe_dl <- downloadHandler(
    filename = function() paste0(collect_file_stem(), ".sframe"),
    content = function(file) write_sframe(rv$instrument, file, overwrite = TRUE))
  output$collect_plan_date_note <- renderUI({
    req(rv$instrument, isTRUE(host_passed_state()))
    has_responses <- is.data.frame(rv$responses) && nrow(rv$responses) > 0
    if (!is.null(rv$plan_receipt) || has_responses) return(NULL)
    tags$p(class = "hint", id = "collect-plan-date",
           if (length(rv$instrument$seal %||% list()))
             "This plan has no date. You can date it on Host until the first response arrives."
           else "This survey is not sealed. Seal it on Host before the first answer arrives.")
  })

  collect_file_stem <- function() {
    gsub("[^a-zA-Z0-9]", "_", rv$instrument$meta$title %||% "survey")
  }

  output$collect_survey_dl <- downloadHandler(
    filename = function() paste0(collect_file_stem(), ".html"),
    content = function(file) {
      req(rv$instrument)
      # Locked until the Host test passes for this address, as on the page.
      req(isTRUE(host_passed_state()))
      endpoint <- trimws(input$collect_endpoint %||% "")
      tmp <- tempfile(fileext = ".html")
      export_survey(rv$instrument, output_path = tmp, open = FALSE,
                    endpoint_url = if (nzchar(endpoint)) endpoint else NULL,
                    overwrite = TRUE, places = place_markers(),
                    ask_access_code = access_on() && nzchar(endpoint))
      file.copy(tmp, file, overwrite = TRUE)
      collect_remember(places_file = as.list(place_markers()), survey_file_access = access_on(),
                       survey_file_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
    }
  )

  output$collect_gs_dl <- downloadHandler(
    filename = function() paste0(collect_file_stem(), "_collector.gs"),
    content = function(file) {
      req(rv$instrument)
      dir <- tempfile("collector")
      dir.create(dir)
      path <- export_google_sheet(rv$instrument, trimws(input$collect_sheet_url %||% ""),
                                  output_dir = dir)
      file.copy(path, file, overwrite = TRUE)
    }
  )
  # Bound when the session starts, so the link is ready as soon as Host
  # opens, with no wait for the first change on the screen (finding 95).
  outputOptions(output, "collect_gs_dl", suspendWhenHidden = FALSE)


  # -- References -------------------------------------------------------------
  # Edits rv$builder$references, which the draft sync composes into the open
  # instrument, so a reference added here is in everything exported.
  # The open instrument's references, for the citation picker in the page.
  observe({
    ins <- rv$instrument
    refs <- if (is.null(ins)) list() else unname(ins$references %||% list())
    known <- unname(vapply(.sframe_citations, function(c) c$key, character(1)))
    own <- vapply(refs, function(r) as.character(r$id %||% "")[1], character(1))
    # The works the report cites by itself, so the Interpret tab's reading
    # shows [@r_core] as the report does; the picker still lists only the
    # questionnaire's own.
    builtin <- Filter(Negate(is.null), lapply(setdiff(known, own), sframe_builtin_reference))
    session$sendCustomMessage("studio-refs", list(
      refs = lapply(refs, unclass),
      known = known,
      builtin = lapply(builtin, unclass)))
  })

  refs_targets <- reactive({
    ins <- rv$instrument
    if (is.null(ins)) return(character(0))
    ids <- function(x) vapply(x %||% list(), function(c) as.character(c$id)[1], character(1))
    items <- Filter(function(i) !(i$type %in% c("section_break", "text_block")), ins$items %||% list())
    # A block's hypotheses and the study are targets only once they are
    # written, as validate_sframe() requires.
    hyp <- ids(Filter(function(b) any(c("Null hypothesis (H0)", "Alternative hypothesis (H1)") %in%
      names(sframe_plan_declaration(b))), ins$analysis_plan %||% list()))
    c("The questionnaire as a whole" = "instrument",
      stats::setNames(paste0("item:", ids(items)), paste("Item:", ids(items))),
      stats::setNames(paste0("scale:", ids(ins$scales)), paste("Scale:", ids(ins$scales))),
      stats::setNames(paste0("plan:", ids(ins$analysis_plan)), paste("Plan:", ids(ins$analysis_plan))),
      stats::setNames(paste0("model:", ids(ins$models)), paste("Model:", ids(ins$models))),
      stats::setNames(paste0("hypothesis:", hyp), paste("Hypotheses:", hyp)),
      if (!is.null(ins$study)) c("The study (problem, objectives, sampling)" = "study"))
  })

  observe({
    updateSelectizeInput(session, "refs_cited_by", choices = refs_targets(), server = FALSE)
    refs <- rv$builder$references %||% list()
    keys <- vapply(refs, function(r) r$id, character(1))
    shown <- vapply(refs, function(r) paste0(r$id, ": ", studio_ref_short(r)), character(1))
    updateSelectizeInput(session, "refs_remove_id", choices = stats::setNames(keys, shown),
                         selected = character(0), server = FALSE)
  })

  output$refs_any <- reactive(length(rv$builder$references %||% list()) > 0)
  outputOptions(output, "refs_any", suspendWhenHidden = FALSE)
  refs_edit_now <- reactiveVal("")
  observe({
    refs <- rv$builder$references %||% list()
    keys <- vapply(refs, function(r) r$id, character(1))
    shown <- vapply(refs, function(r) paste0(r$id, ": ", studio_ref_short(r)), character(1))
    now <- isolate(refs_edit_now())
    updateSelectizeInput(session, "refs_edit_id", choices = c(stats::setNames("", ""), stats::setNames(keys, shown)),
                         selected = if (now %in% keys) now else "", server = FALSE)
  })
  observeEvent(list(input$refs_edit_id, rv$builder$references), {
    key <- input$refs_edit_id %||% ""
    refs_edit_now(key)
    ref <- Find(function(r) identical(r$id, key), rv$builder$references %||% list())
    if (is.null(ref)) return()
    updateTextInput(session, "refs_edit_key", value = key)
    targets <- refs_targets()
    cited <- as.character(unlist(ref$cited_by %||% "instrument"))
    updateSelectizeInput(session, "refs_edit_cited_by",
                         choices = c(targets, setdiff(cited, targets)), selected = cited, server = FALSE)
  })
  # The interpretations are kept beside the questionnaire, so a new key goes
  # into them too, in the boxes on screen and in the store.
  studio_rename_interpretations <- function(old, new) {
    saved <- sframe_interp_store_read(rv$instrument)
    plan <- rv$instrument$analysis_plan %||% list()
    key <- interp_key_r()
    for (i in seq_along(plan)) {
      id <- studio_interp_input_id(i, plan[[i]]$id %||% "", key)
      typed <- input[[id]]
      if (!is.null(typed) && !identical(sframe_rename_citations(typed, old, new), typed)) {
        updateTextAreaInput(session, id, value = sframe_rename_citations(typed, old, new))
        saved[[plan[[i]]$id %||% ""]] <- typed
      }
    }
    if (length(saved)) sframe_interp_store_write(rv$instrument, lapply(saved, sframe_rename_citations, old, new))
  }
  # The last key change, for its Undo.
  refs_edit_last <- reactiveVal(NULL)
  output$refs_edit_undo_ui <- renderUI({
    last <- refs_edit_last()
    if (is.null(last)) return(NULL)
    tags$p(class = "hint", id = "refs_edit_done", role = "status",
      sprintf("The key %s is now %s, and every citation of it with it. ", last$old, last$new),
      actionLink("refs_edit_undo", "Undo"))
  })
  # Saves an edited reference. The places it is used change nothing else. A
  # new key also changes the texts that cite it, which a fixed plan records
  # as an amendment.
  studio_edit_reference <- function(old, new, cited) {
    before <- rv$instrument
    after <- before
    after$references <- lapply(rv$builder$references %||% list(), function(r) {
      if (identical(r$id, old)) r$cited_by <- cited
      r
    })
    after <- sframe_rename_reference(after, old, new)
    renamed <- !identical(old, new)
    done <- function() {
      refs_edit_now(new)
      if (renamed) studio_rename_interpretations(old, new)
      refs_edit_last(if (renamed) list(old = old, new = new))
    }
    if (identical(design_content(before), design_content(after))) {
      studio_set_references(after$references)
      done()
      return(TRUE)
    }
    # The texts change, so Design has to hold what Studio changes.
    if (isTRUE(input$design_dirty)) {
      stop("Design has changes that are not in Studio yet. Save to Studio there first, then change the key.")
    }
    if (isTRUE(studio_locked())) {
      amend_dlg$open(before, after,
        start_label = sprintf("The reference key %s changed to %s.", old, new),
        on_apply = function(applied, how) { studio_apply_amended(applied, how); done() })
      return(FALSE)
    }
    attr(after, "sframe_origin") <- NULL
    rv$builder <- builder_state_from_instrument(after)
    rv$instrument <- after
    done()
    TRUE
  }
  observeEvent(input$refs_edit_btn, {
    req(rv$instrument)
    old <- input$refs_edit_id %||% ""
    req(nzchar(old))
    cited <- input$refs_edit_cited_by
    if (!length(cited)) cited <- "instrument"
    tryCatch({
      if (studio_edit_reference(old, trimws(input$refs_edit_key %||% ""), cited)) {
        showNotification("Reference saved.", type = "message")
      }
    }, error = function(e) showNotification(conditionMessage(e), type = "error"))
  })
  observeEvent(input$refs_edit_undo, {
    last <- refs_edit_last()
    req(last)
    ref <- Find(function(r) identical(r$id, last$new), rv$builder$references %||% list())
    req(ref)
    tryCatch({
      if (studio_edit_reference(last$new, last$old, as.character(unlist(ref$cited_by %||% "instrument")))) refs_edit_last(NULL)
    }, error = function(e) showNotification(conditionMessage(e), type = "error"))
  })

  output$refs_remove_note <- renderUI({
    if (length(rv$builder$references %||% list())) return(NULL)
    tags$p(class = "hint", paste(
      "Nothing to remove: no reference has been added to this questionnaire.",
      "The works cited automatically follow from the software and the planned",
      "methods, so they stay."))
  })

  # The Add button names where the reference goes, from "Where is this
  # source used?": "Add to the
  # questionnaire", "Add to Hypotheses: RQ3" or "Add to 3 places".
  observe({
    picked <- input$refs_cited_by %||% character(0)
    targets <- refs_targets()
    label <- if (!length(picked)) "Add to the questionnaire" else if (length(picked) == 1) {
      shown <- names(targets)[match(picked, targets)]
      if (is.na(shown) || identical(picked, "instrument")) "Add to the questionnaire" else paste("Add to", shown)
    } else paste("Add to", length(picked), "places")
    updateActionButton(session, "refs_add_btn", label = label)
  })

  output$refs_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("manage its references")
    }
  })

  output$refs_table <- renderUI({
    refs <- rv$builder$references %||% list()
    rows <- lapply(refs, function(r) {
      tags$tr(
        tags$td(tags$code(paste0("[@", r$id, "]"))),
        tags$td(paste0(studio_ref_short(r), ". ", r$title %||% "")),
        tags$td(paste(r$cited_by %||% "instrument", collapse = ", "))
      )
    })
    tagList(
      table_card("References in this questionnaire", c("Cite as", "Reference", "Cited by"), rows,
                 "None added yet. Add one below to cite it in an interpretation, the study or a research question.",
                 wide = TRUE),
      tags$p(class = "hint", paste(
        "To cite a work in an interpretation, the study or a research question,",
        "write its key in square brackets, as in the Cite as column, such as",
        "[@field_2018]. The report turns it into (Field, 2018) and lists the work.")))
  })

  output$refs_auto <- renderUI({
    # The works the report cites without being added: surveyframe, R and
    # each planned method's reference, so this screen shows every work the
    # report will list.
    auto <- tryCatch(sframe_auto_references(rv$instrument), error = function(e) NULL)
    auto_rows <- if (is.data.frame(auto)) lapply(seq_len(nrow(auto)), function(i) {
      tags$tr(
        tags$td(tags$code(paste0("[@", auto$key[i], "]"))),
        tags$td(HTML(gsub("\\*([^*]+)\\*", "<em>\\1</em>", htmltools::htmlEscape(auto$apa[i])))),
        tags$td(auto$cited_for[i]))
    }) else list()
    table_card("Cited automatically", c("Cite as", "Reference", "Cited for"), auto_rows,
               "Open a questionnaire to see the works its report cites.", wide = TRUE)
  })

  # A change of references, taken into the open questionnaire at once. The
  # draft sync composes the whole questionnaire, which it can do only once
  # there is a question, so without this a source added before the first
  # question stayed on this screen and the next save from Design dropped it.
  studio_set_references <- function(refs) {
    state <- rv$builder
    state$references <- refs
    set_builder_state(state)
    ins <- rv$instrument
    if (!is.null(ins) && !isTRUE(draft_result()$valid)) {
      ins$references <- unname(refs)
      rv$instrument <- ins
    }
  }

  observeEvent(input$refs_add_btn, {
    req(rv$instrument)
    text <- input$refs_bibtex %||% ""
    if (!nzchar(trimws(text))) {
      showNotification("Paste a BibTeX entry first.", type = "error")
      return()
    }
    cited <- input$refs_cited_by
    if (!length(cited)) cited <- "instrument"
    tryCatch({
      found <- read_bibtex(text = text, cited_by = cited)
      if (!length(found)) stop("No BibTeX entry was found in that text.")
      current <- rv$builder$references %||% list()
      clash <- intersect(names(found), vapply(current, function(r) r$id, character(1)))
      if (length(clash)) stop("A reference with key ", paste(clash, collapse = ", "), " is already here.")
      studio_set_references(c(current, unname(found)))
      updateTextAreaInput(session, "refs_bibtex", value = "")
      showNotification(sprintf("%d reference%s added.", length(found),
                               if (length(found) == 1) "" else "s"), type = "message")
    }, error = function(e) showNotification(conditionMessage(e), type = "error"))
  })

  observeEvent(input$refs_remove_btn, {
    key <- input$refs_remove_id %||% ""
    if (!nzchar(key)) {
      showNotification(if (length(rv$builder$references %||% list()))
        "Choose the reference to remove first." else
        "No reference has been added, so there is nothing to remove.", type = "warning")
      return()
    }
    studio_set_references(Filter(function(r) !identical(r$id, key), rv$builder$references %||% list()))
    showNotification(paste("Removed", key), type = "message")
  })

  output$amend_gate <- renderUI({
    if (is.null(rv$instrument)) {
      studio_next_stage(paste(
        "Open the questionnaire to amend first. It is kept as the earlier",
        "version that the amendment starts from."), c("open", "design"), primary = "open")
    }
  })

  # The 1 amendment dialog. Every start opens it, and it
  # hands back the instrument to make the open one.
  amend_dlg <- sframe_studio_amend_server("amend_dlg")

  # The amended or new instrument becomes the open one, as a save does.
  # Responses stay while their columns still fit.
  studio_apply_amended <- function(new, how, notify_builder = TRUE) {
    cleared <- if (!is.null(rv$responses) && !is.null(rv$instrument))
      sframe_studio_response_change(rv$instrument, new)
    rv$builder <- builder_state_from_instrument(new)
    rv$instrument <- new
    if (!is.null(cleared)) {
      rv$responses <- NULL
      showNotification(cleared, type = "warning", duration = 12)
    }
    sync_builder_inputs(rv$builder)
    msg <- if (identical(how, "amendment")) {
      n <- length(new$amendments)
      sprintf("Amendment %d recorded. Version %s. Download the .sframe to keep it on disk.",
              n, new$meta$version %||% "")
    } else {
      sprintf("Saved as a new questionnaire, version %s, with no amendment log.",
              new$meta$version %||% "")
    }
    showNotification(msg, type = "message", duration = 8)
    msg
  }

  # Quality and Responses: a bot removal or a data correction changes the
  # responses, not the instrument, and is recorded as a pipeline amendment
  # through the same dialog, so the log says what was done to the data.
  studio_data_amend_card <- function(button, lead) {
    if (is.null(rv$instrument) || is.null(rv$responses)) return(NULL)
    tags$div(class = "card",
      tags$div(class = "card-title", "Record a change to the data"),
      tags$p(class = "hint", lead),
      actionButton(button, "Record as amendment", class = "btn-outline sf-secondary"))
  }
  output$quality_amend_card <- renderUI(studio_data_amend_card("quality_amend_btn",
    "Removed bot or fraudulent responses from the response file outside Studio? Record what was removed and why, so the report discloses it. To leave a response out of the analysis here, use Remove a response."))
  output$responses_amend_card <- renderUI(studio_data_amend_card("responses_amend_btn",
    "Corrected or removed responses before loading them? Record what changed and why, so the report discloses it."))
  studio_open_data_amend <- function(code, label) {
    req(rv$instrument)
    amend_dlg$open(rv$instrument, rv$instrument, start_label = label,
      defaults = list(reason_code = code),
      on_apply = function(new, how) studio_apply_amended(new, how))
  }
  # Remove a response: the respondent is left out of every analysis through
  # the plan's data quality question, recorded as a correction that names
  # the respondent, and Put back undoes it the same way. The responses
  # themselves, and the file they came from, are never changed.
  output$remove_response_card <- renderUI({
    if (is.null(rv$instrument) || is.null(rv$responses)) return(NULL)
    col <- sframe_plan_respondent_column(rv$responses, rv$instrument)
    removed <- sframe_removed_respondents(rv$instrument)
    ids <- if (!is.null(col)) unique(as.character(rv$responses[[col]])) else character(0)
    ids <- setdiff(ids[!is.na(ids) & nzchar(ids)], removed)
    tags$div(class = "card", id = "remove-response-card",
      tags$div(class = "card-title", "Remove a response"),
      tags$p(class = "hint",
        "Leaves 1 response out of every analysis: Quality, Reliability and validity, Analyse and Report. The response file is not changed. The removal is recorded as an amendment that names the respondent and the reason, and Put back undoes it the same way."),
      if (is.null(col)) {
        tags$p(class = "hint",
          "These responses have no respondent ID column that the plan reads, so a single response cannot be named. Load responses with a respondent_id column.")
      } else tagList(
        selectInput("remove_response_id", "Response to remove", choices = ids),
        actionButton("remove_response_btn", "Remove from analysis", class = "btn-outline sf-secondary")),
      if (length(removed)) tagList(
        selectInput("restore_response_id", "Removed responses", choices = removed),
        actionButton("restore_response_btn", "Put back", class = "btn-outline sf-secondary")))
  })
  studio_open_removal <- function(id, restore) {
    removed <- sframe_removed_respondents(rv$instrument)
    after <- sframe_set_removed_respondents(rv$instrument,
      if (restore) setdiff(removed, id) else c(removed, id))
    prefill <- if (restore) paste0("Respondent ", id, " put back into every analysis because ")
               else paste0("Respondent ", id, " removed from every analysis because ")
    amend_dlg$open(rv$instrument, after,
      start_label = if (restore) paste0("Put the response of respondent ", id, " back into the analysis.")
                    else paste0("Remove the response of respondent ", id, " from the analysis."),
      defaults = list(reason_code = if (restore) "data_correction" else "bot_removal",
                      reason_text = prefill, must_name = id,
                      summary = sframe_studio_removal_summary(id, restore = restore)),
      on_apply = function(new, how) studio_apply_amended(new, how))
  }
  observeEvent(input$remove_response_btn, {
    req(rv$instrument, rv$responses)
    id <- input$remove_response_id %||% ""
    if (!nzchar(id)) {
      showNotification("Choose the response to remove first.", type = "warning")
      return()
    }
    # An ID on 2 rows names no single response.
    col <- sframe_plan_respondent_column(rv$responses, rv$instrument)
    rows <- if (!is.null(col)) which(as.character(rv$responses[[col]]) %in% id)
    if (length(rows) > 1) {
      showNotification(sprintf(
        "Respondent ID %s is on rows %s, so removing it would leave out %d responses. Nothing was removed. Give each response its own ID in the file, or let the plan's data quality question leave out duplicates.",
        id, sframe_and_list(as.character(rows)), length(rows)), type = "error", duration = 15)
      return()
    }
    studio_open_removal(id, restore = FALSE)
  })
  observeEvent(input$restore_response_btn, {
    req(rv$instrument)
    id <- input$restore_response_id %||% ""
    if (!nzchar(id) || !id %in% sframe_removed_respondents(rv$instrument)) {
      showNotification("Choose the removed response to put back first.", type = "warning")
      return()
    }
    studio_open_removal(id, restore = TRUE)
  })
  observeEvent(input$quality_amend_btn, studio_open_data_amend("bot_removal",
    "The responses change and the questionnaire does not. Say which responses were removed and why."))
  observeEvent(input$responses_amend_btn, studio_open_data_amend("data_correction",
    "The responses change and the questionnaire does not. Say which responses were corrected or removed and why."))

  observeEvent(input$amend_edit_design, {
    session$sendCustomMessage("surveyframe-switch-tab", "design")
  })

  observeEvent(input$amend_revised_file, {
    req(input$amend_revised_file, rv$instrument)
    tryCatch({
      path <- sframe_validate_upload(input$amend_revised_file, "sframe")
      rev <- suppressWarnings(read_sframe(path), classes = "sframe_amendment_warning")
      amend_dlg$open(rv$instrument, rev,
        start_label = paste0("Imported from ", input$amend_revised_file$name,
                             ". Studio keeps the open questionnaire as the earlier version."),
        on_apply = function(new, how) studio_apply_amended(new, how))
    }, error = function(e) {
      showNotification(paste("Error:", conditionMessage(e)), type = "error")
    })
  })

  output$amendment_version_line <- renderUI({
    req(rv$instrument)
    tags$p(class = "amend-version", id = "amend_version_line",
           paste0("Version ", sframe_studio_version_label(rv$instrument), "."))
  })

  output$amendment_log_table <- shiny::renderTable({
    req(rv$instrument)
    sframe_studio_amendment_history(rv$instrument) %||%
      data.frame(Status = "No amendments recorded yet.")
  })

  # The columns the collector writes are named from the file chosen, so the
  # boxes are filled for it. A name typed that the file holds is kept.
  observeEvent(input$resp_file, {
    cols <- tryCatch({
      path <- sframe_validate_upload(input$resp_file, "csv")
      names(utils::read.csv(path, nrows = 1, check.names = FALSE, colClasses = "character", fileEncoding = "UTF-8-BOM"))
    }, error = function(e) character(0), warning = function(w) character(0))
    fill <- function(id, usual) {
      typed <- trimws(input[[id]] %||% "")
      if (typed %in% cols) return()
      updateTextInput(session, id, value = if (usual %in% cols) usual else "")
    }
    if (length(cols)) { fill("resp_id_col", "respondent_id"); fill("resp_time_col", "submitted_at") }
  })

  observeEvent(input$load_responses_btn, {
    req(input$resp_file, rv$instrument)
    id_col <- trim_or_null(input$resp_id_col)
    time_col <- trim_or_null(input$resp_time_col)
    tryCatch({
      path <- sframe_validate_upload(input$resp_file, "csv")
      got <- studio_read_responses(function() read_responses(
        x = path,
        instrument = rv$instrument,
        respondent_id = id_col,
        submitted_at = time_col,
        strict = isTRUE(input$resp_strict)
      ), refuse = isTRUE(input$resp_strict))
      rv$responses <- got$data
      rv$responses_absent <- got
      rv$responses_error <- NULL
      showNotification(paste(nrow(rv$responses), "responses loaded."), type = "message")
      switch_tab("quality")
    }, error = function(e) {
      # The reason stays on the panel until the next load: a notification
      # alone was gone in seconds, before a long column list could be read.
      rv$responses_error <- studio_import_message(conditionMessage(e))
      showNotification(paste("Error:", rv$responses_error), type = "error")
    })
  })

  observeEvent(input$load_sheet_btn, {
    req(rv$instrument)
    sheet <- trim_or_null(input$sheet_url)
    if (is.null(sheet)) {
      showNotification("Enter the Google Sheet ID or URL first.", type = "warning")
      return(invisible(NULL))
    }
    if (!requireNamespace("googlesheets4", quietly = TRUE)) {
      showNotification(
        "Reading from Google Sheets needs the googlesheets4 package. Install it, then try again.",
        type = "error", duration = NULL)
      return(invisible(NULL))
    }
    tryCatch({
      got <- studio_read_responses(function() read_sheet_responses(
        sheet_id      = sheet,
        instrument    = rv$instrument,
        sheet_name    = trim_or_null(input$sheet_tab) %||% "Responses",
        respondent_id = trim_or_null(input$sheet_id_col),
        submitted_at  = trim_or_null(input$sheet_time_col)
      ))
      rv$responses <- got$data
      rv$responses_absent <- got
      rv$responses_error <- NULL
      showNotification(paste(nrow(rv$responses), "responses read from the Google Sheet."),
                       type = "message")
      switch_tab("quality")
    }, error = function(e) {
      rv$responses_error <- paste("Google Sheet error:", conditionMessage(e))
      showNotification(paste("Google Sheet error:", conditionMessage(e)), type = "error")
    })
  })

  studio_open_sample_demo <- function() {
    tryCatch({
      demo <- sframe_demo("input_types", preview = FALSE)
      rv$builder <- builder_state_from_instrument(demo$instrument)
      rv$instrument <- demo$instrument
      rv$responses <- demo$responses
      rv$locked <- TRUE
      rv$saved_path <- NULL
      rv$written <- sframe_studio_written_hashes(demo$instrument)
      rv$session_only <- FALSE
      rv$demo <- "input_types"
      sync_builder_inputs(rv$builder)
      showNotification(
        paste0("Demo loaded: ", nrow(demo$responses),
               " responses. Open Quality, Explore, Reliability and validity, and Analyse."),
        type = "message"
      )
      switch_tab("dashboard")
    }, error = function(e) {
      showNotification(paste("Could not open the demo:", conditionMessage(e)), type = "error")
    })
  }
  observeEvent(input$load_sample_btn, {
    studio_ask_before_demo(studio_open_sample_demo)
  })

  # The blank response file for the open instrument: its header row holds
  # the columns read_responses() expects, from the same column contract the
  # Google Sheets collector writes. With no instrument open, the
  # bundled input_types demo's instrument stands in.
  sample_csv_instrument <- function() {
    rv$instrument %||% sframe_demo("input_types", preview = FALSE)$instrument
  }
  output$download_sample_csv <- downloadHandler(
    filename = function() {
      inst <- sample_csv_instrument()
      stem <- tolower(gsub("[^A-Za-z0-9]+", "_", inst$meta$title %||% "survey"))
      stem <- gsub("^_+|_+$", "", stem)
      paste0(if (nzchar(stem)) stem else "survey", "_responses_template.csv")
    },
    content = function(file) {
      sframe_write_response_template(sample_csv_instrument(), file)
    }
  )

  output$sidebar_status <- renderUI({
    draft <- draft_result()
    # Nothing open and nothing written in Design: no instrument, not a draft
    # needing fixes.
    empty <- is.null(rv$instrument) && length(draft$instrument$items) == 0
    tagList(
      # An open instrument that passes validation is "Valid"; "Draft"
      # is for what is being written in Design and not yet opened.
      if (!empty) tags$div(id = "status_validity",
        if (draft$valid) (if (!is.null(rv$instrument)) "Valid" else "Draft valid")
        else if (!is.null(rv$instrument)) "Needs fixes" else "Draft needs fixes"),
      # With nothing open the head row says No questionnaire open, and it
      # always shows the save state, so the sidebar repeats neither.
      if (!empty) tags$div(id = "status_instrument", if (!is.null(rv$instrument))
        paste0("Questionnaire ", sframe_studio_version_label(rv$instrument))
        else "No valid questionnaire"),
      tags$div(if (!is.null(rv$responses)) "Responses loaded" else "No responses")
    )
  })
  # Design and the window sizes from 900 to 1279 px fold the side menu to
  # icons and hide this status. It keeps up while hidden, so it is right
  # the moment the menu opens again.
  outputOptions(output, "sidebar_status", suspendWhenHidden = FALSE)

  # Research questions and checks are counted apart, as the plan labels
  # them, so 2 research questions and 3 reliability checks never read as 5.
  studio_plan_count_boxes <- function(plan) {
    n <- sframe_plan_counts(plan)
    tagList(
      tags$div(class = "stat-box",
        tags$div(class = "stat-val", n[["research_questions"]]),
        tags$div(class = "stat-lbl", "Research questions")),
      if (n[["checks"]] > 0) tags$div(class = "stat-box",
        tags$div(class = "stat-val", n[["checks"]]),
        tags$div(class = "stat-lbl", "Checks")))
  }

  output$builder_summary_card <- renderUI({
    draft <- draft_result()
    tags$div(class = "card",
      tags$div(class = "card-title", draft$instrument$meta$title %||% "Survey draft"),
      tags$div(class = "stat-row",
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", length(rv$builder$choices)),
          tags$div(class = "stat-lbl", "Answer option sets")),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", length(rv$builder$items)),
          tags$div(class = "stat-lbl", "Items")),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", length(rv$builder$scales)),
          tags$div(class = "stat-lbl", "Scales")),
        studio_plan_count_boxes(rv$builder$analysis_plan),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", length(rv$builder$models %||% list())),
          tags$div(class = "stat-lbl", "Models")),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", if (draft$valid) "Ready" else "Fix"),
          tags$div(class = "stat-lbl", "Status"))
      )
    )
  })

  output$builder_validation_card <- renderUI({
    draft <- draft_result()
    tags$div(class = "card",
      tags$div(class = "card-title", "Draft validation"),
      if (draft$valid) {
        tagList(
          tags$p(status_badge(TRUE, "Validated", "Needs fixes")),
          tags$p(class = "hint",
            "This draft can be previewed, saved as a .sframe, and used for downstream analysis.")
        )
      } else {
        tagList(
          tags$p(status_badge(FALSE, "Validated", "Needs fixes")),
          tags$ul(class = "problem-list",
            do.call(tagList, lapply(draft$problems, tags$li))
          )
        )
      }
    )
  })

  output$choices_table <- renderUI({
    rows <- lapply(rv$builder$choices, function(choice) {
      tags$tr(
        tags$td(choice$id),
        tags$td(length(choice$values)),
        tags$td(format_value(choice$labels)),
        tags$td(if (isTRUE(choice$allow_other)) "Yes" else "No"),
        tags$td(if (isTRUE(choice$randomise)) "Yes" else "No")
      )
    })
    table_card("Current answer option sets",
      headers = c("ID", "Options", "Labels", "Other", "Randomise"),
      rows = rows,
      empty_label = "No answer option sets yet.")
  })

  output$items_table <- renderUI({
    rows <- lapply(rv$builder$items, function(item) {
      tags$tr(
        tags$td(item$id),
        tags$td(item$type),
        tags$td(item$choice_set %||% ""),
        tags$td(if (isTRUE(item$required)) "Yes" else "No"),
        tags$td(item$label)
      )
    })
    table_card("Current items",
      headers = c("ID", "Type", "Answer options", "Required", "Label"),
      rows = rows,
      empty_label = "No items yet.")
  })

  output$scales_table <- renderUI({
    rows <- lapply(rv$builder$scales, function(scale) {
      tags$tr(
        tags$td(scale$id),
        tags$td(scale$label),
        tags$td(format_value(scale$items)),
        tags$td(scale$method),
        tags$td(scale$min_valid %||% ""),
        tags$td(format_value(scale$reverse_items))
      )
    })
    table_card("Current scales",
      headers = c("ID", "Label", "Items", "Method", "Min valid", "Reverse"),
      rows = rows,
      empty_label = "No scales yet.")
  })

  output$branching_table <- renderUI({
    rows <- lapply(rv$builder$branching, function(rule) {
      tags$tr(
        tags$td(rule$item_id),
        tags$td(rule$depends_on),
        tags$td(rule$operator),
        tags$td(format_value(rule$value)),
        tags$td(rule$action)
      )
    })
    table_card("Current branching rules",
      headers = c("Target", "Depends on", "Operator", "Value", "Action"),
      rows = rows,
      empty_label = "No branching rules yet.")
  })

  output$checks_table <- renderUI({
    rows <- lapply(rv$builder$checks, function(check) {
      tags$tr(
        tags$td(check$id),
        tags$td(check$item_id),
        tags$td(sframe_check_type_label(check$type)),
        tags$td(format_value(check$pass_values)),
        tags$td(check$fail_action)
      )
    })
    table_card("Current checks",
      headers = c("ID", "Item", "Type", "Pass values", "Fail action"),
      rows = rows,
      empty_label = "No checks yet.")
  })

  observeEvent(rv$instrument, rv$open_refused <- NULL, ignoreNULL = FALSE)
  output$open_refused <- renderUI({
    req(rv$open_refused, rv$instrument)
    tags$div(class = "card sf-error-card", id = "open_refused_card", role = "alert",
      tags$div(class = "card-title", "The file was not opened"),
      tags$p(rv$open_refused),
      tags$p(class = "hint", paste0("\"", rv$instrument$meta$title %||% "Untitled", "\" is still open.")))
  })

  # Which work the browser holds, and that a copy moves it.
  output$open_keeps <- renderUI({
    if (is.null(rv$instrument) || !is.null(rv$demo)) return(NULL)
    changed <- studio_when(rv$work$changed_at)
    copied <- studio_when(rv$work$file_at)
    tagList(
      tags$p(class = "hint", id = "open_plan_state", studio_plan_state()$text),
      if (nzchar(changed) || nzchar(copied)) tags$p(class = "hint", id = "open_work_times",
        paste(c(if (nzchar(changed)) paste0("Last changed ", changed, "."),
                if (nzchar(copied)) paste0("Last copy downloaded ", copied, ".")), collapse = " ")))
  })
  output$open_status <- renderUI({
    tagList(studio_open_badge(),
      if (!is.null(rv$instrument)) tags$a(class = "open-version", href = "#", `data-tab` = "amendments",
        id = "open_status_version", sframe_studio_version_label(rv$instrument)))
  })

  # The integrity badge, with the version and count beside it.
  studio_open_badge <- function() {
    message <- rv$open_verification
    # A Design save is read and its hash checked as an opened file is.
    label <- sframe_studio_open_label(message, rv$demo)
    if (is.null(message)) {
      status_badge(FALSE, "Integrity verified", "No file checked")
    } else if (!is.null(label)) {
      tags$span(class = paste0("badge badge-", label$state), id = "open_badge", label$text)
    } else {
      tags$div(
        tags$span(class = "badge badge-warn", "Not verified"),
        tags$p(class = "hint", message),
        tags$p(class = "hint", id = "open_verify_remedy",
               "Record the change on Amendments, or open the file again.")
      )
    }
  }

  output$instrument_summary_card <- renderUI({
    req(rv$instrument)
    instr <- rv$instrument
    status <- studio_schema_status(instr)
    tags$div(class = "card",
      tags$div(class = "card-title", instr$meta$title),
      tags$div(class = "stat-row",
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", length(instr$items)),
          tags$div(class = "stat-lbl", "Items")),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", length(instr$scales)),
          tags$div(class = "stat-lbl", "Scales")),
        studio_plan_count_boxes(instr$analysis_plan),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", length(instr$models %||% list())),
          tags$div(class = "stat-lbl", "Models")),
        tags$div(class = "stat-box",
          tags$div(class = studio_stat_class(sframe_studio_version_label(instr)), id = "open_version", sframe_studio_version_label(instr)),
          tags$div(class = "stat-lbl", "Version")),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val stat-val-long", id = "open_schema_status", status$label),
          if (status$valid) tags$div(class = "stat-lbl", "Status")
          else tags$a(class = "stat-lbl", href = "#", `data-tab` = "design", id = "open_status_link", "Open Design"))
      ),
      if (!status$valid) tags$p(class = "hint", id = "open_status_problem", status$detail),
      if (length(status$warnings)) tags$p(class = "plan-msg", id = "open_status_warning", status$warnings[1])
    )
  })

  # Reading a sheet needs googlesheets4, so without it the card says so.
  output$sheet_pkg_note <- renderUI({
    if (requireNamespace("googlesheets4", quietly = TRUE)) return(NULL)
    tags$p(class = "plan-msg", id = "sheet_pkg_missing",
      "The googlesheets4 package is not installed, so Studio cannot read a sheet yet. Install it with install.packages(\"googlesheets4\"), or download the sheet as a CSV file and load it below.")
  })

  output$responses_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("upload responses for it")
    }
  })

  output$responses_error <- renderUI({
    msg <- rv$responses_error
    if (is.null(msg)) return(NULL)
    tags$div(class = "card sf-error-card", id = "responses_error_card", role = "alert",
      tags$div(class = "card-title", "The responses were not loaded"),
      lapply(strsplit(msg, "\n", fixed = TRUE)[[1]], function(line) tags$p(line)))
  })

  # A file loaded without some of its question columns says so on Quality,
  # where a load leads, for as long as those responses are the ones loaded.
  output$responses_absent <- renderUI({
    got <- rv$responses_absent
    req(rv$responses, length(got$absent) > 0, identical(rv$responses, got$data))
    tags$div(class = "card sf-error-card", id = "responses_absent_card", role = "status",
      tags$div(class = "card-title", "Some questions have no column in this file"),
      lapply(got$absent, function(line) tags$p(line)),
      tags$p(class = "hint", "Their answers are missing from every result."))
  })

  output$responses_summary_card <- renderUI({
    req(rv$responses)
    tags$div(class = "card",
      tags$div(class = "card-title", "Loaded response data"),
      tags$div(class = "stat-row",
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", nrow(rv$responses)),
          tags$div(class = "stat-lbl", "Respondents")),
        tags$div(class = "stat-box",
          tags$div(class = "stat-val", ncol(rv$responses)),
          tags$div(class = "stat-lbl", "Columns"))
      )
    )
  })

  output$quality_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("run quality checks")
    } else if (is.null(rv$responses)) {
      no_responses_next("run quality checks")
    }
  })

  quality_result <- reactive({
    req(rv$instrument, rv$responses)
    id_col <- trim_or_null(input$resp_id_col)
    # The collectors write respondent_id, so use it when no column was named.
    # Without an id the duplicate check cannot run.
    if (is.null(id_col) && "respondent_id" %in% names(rv$responses)) {
      id_col <- "respondent_id"
    }
    # The plan's data quality question sets the cut-offs and the exclusions,
    # so this screen, Analyse and Report agree. The standard collected
    # timestamp columns are found without naming them.
    sframe_plan_quality(rv$responses, rv$instrument, respondent_id = id_col)
  })

  # Whether Analyse and Report leave out the respondents the plan excludes.
  # On unless switched off here, for this session only.
  studio_excl <- function(code) {
    sframe_with_exclusions(!isFALSE(input$apply_exclusions), code)
  }

  output$quality_output <- renderUI({
    req(rv$instrument, rv$responses)
    qr <- quality_result()
    # A share as "12.5%", or "not computed" where it is missing, which printed
    # as "NA%".
    pct <- function(x) {
      x <- suppressWarnings(as.numeric(x %||% NA_real_))[1]
      if (length(x) == 0 || is.na(x)) "not computed" else sprintf("%.1f%%", x * 100)
    }
    n <- qr$summary$n_respondents
    n_flag <- qr$summary$n_flagged %||% 0L
    stat_box <- function(v, l) tags$div(class = "stat-box",
      tags$div(class = studio_stat_class(v), v), tags$div(class = "stat-lbl", l))

    tagList(
      # 0 flagged reads as a clean file unless the unapplied rules are named.
      if (sframe_exclusions_unapplied(rv$instrument)) {
        tags$p(class = "plan-msg", id = "exclusions_unapplied_quality", role = "status",
               sframe_exclusions_unapplied_note)
      },
      tags$div(class = "card",
        tags$div(class = "card-title", "Summary"),
        tags$div(class = "stat-row",
          stat_box(n, "Respondents"),
          # Each matrix row is an answer of its own, so this counts more than
          # the Items on Explore and Open Questionnaire (finding 93).
          stat_box(qr$summary$n_items, "Answer columns"),
          stat_box(n - n_flag, "Clean"),
          stat_box(sprintf("%d (%s)", n_flag, pct(qr$summary$flag_rate)), "Flagged")
        ),
        tags$p(class = "hint",
          "A respondent is flagged if caught by any check below: a failed attention check, straight-lining a scale, completing too fast, missing more than the threshold, or a duplicate submission."),
        # sframe_quality_results() alone ignores the plan, so an R user who
        # called it got other numbers from this screen.
        tags$p(class = "hint", id = "quality-r-function",
          "In R, sframe_plan_quality() gives the numbers on this screen. It applies the cut-offs and exclusions your plan declares. sframe_quality_results() on its own uses its defaults, which flag no one as too fast and exclude no one.")
      ),

      studio_exclusion_card(qr, rv$instrument, input$apply_exclusions),

      if (length(qr$attention) > 0) {
        rows <- lapply(qr$attention, function(chk) {
          tags$tr(
            tags$td(chk$label %||% chk$check_id),
            tags$td(sframe_check_type_label(chk$type)),
            tags$td(chk$n_pass %||% NA),
            tags$td(chk$n_fail),
            tags$td(chk$n_not_shown %||% 0L),
            tags$td(pct(chk$pass_rate))
          )
        })
        table_card("Attention checks",
          headers = c("Check", "Type", "n pass", "n fail", "n not shown", "Pass rate"),
          rows = rows,
          empty_label = "No checks.")
      },

      if (length(qr$straightline %||% list()) > 0) {
        scale_labels <- sframe_label_lookup(rv$instrument)
        rows <- lapply(qr$straightline, function(s) {
          # A scale shorter than straightline_min_items is not checked, and
          # says so as the report does, where it read 0 flagged at 0.0%.
          unchecked <- isFALSE(s$checked)
          tags$tr(
            tags$td(if (!is.na(scale_labels[s$scale_id])) unname(scale_labels[s$scale_id]) else s$scale_id),
            tags$td(s$n_items),
            if (unchecked) {
              tags$td(colspan = 2, sprintf("Not checked: %d items, %d needed",
                                           as.integer(s$n_items), as.integer(s$min_items %||% 4L)))
            } else tagList(
              tags$td(length(s$flagged_rows %||% integer(0))),
              # A scale's rate over the respondents who answered it, or over
              # every respondent when the report gives none.
              tags$td(pct(if (is.null(s$flag_rate) || is.na(s$flag_rate[1])) {
                if (isTRUE(n > 0)) length(s$flagged_rows %||% integer(0)) / n else NA
              } else s$flag_rate)))
          )
        })
        table_card("Straight-lining by scale",
          headers = c("Scale", "Items", "Flagged", "Rate"),
          rows = rows,
          empty_label = "No multi-item scales.")
      },

      tags$div(class = "card",
        tags$div(class = "card-title", "Completion time"),
        if (isTRUE(qr$timing$available) && !isTRUE(is.finite(qr$timing$median_sec))) {
          tags$p("The median completion time is not available, because no start and submit times could be read.")
        } else if (isTRUE(qr$timing$available) && is.null(qr$timing$threshold_seconds)) {
          tags$p(sprintf(
            "Median completion %.0f seconds. No cut-off is set, so no one is flagged as too fast. Set one on the plan's data quality question.",
            qr$timing$median_sec %||% NA_real_))
        } else if (isTRUE(qr$timing$available)) {
          tags$p(sprintf(
            "Median completion %.0f seconds. %s (%s) flagged as faster than %.0f seconds.",
            qr$timing$median_sec %||% NA_real_,
            sframe_count_noun(qr$timing$n_flagged %||% 0L, "respondent"),
            pct(qr$timing$flag_rate %||% 0),
            qr$timing$threshold_seconds))
        } else {
          tags$p(class = "hint",
            qr$timing$reason %||% "Timing analysis needs started_at and submitted_at columns.")
        }
      ),

      # The count for each place the link was shared, with the researcher's
      # own name for it where this computer holds the list.
      {
        pl <- sframe_place_lines(qr$places, place_names())
        if (length(pl)) tags$div(class = "card", id = "quality-places",
          tags$div(class = "card-title", "Responses by place"),
          tags$p(pl[1]),
          tags$ul(lapply(pl[1 + seq_len(nrow(qr$places))], tags$li)),
          lapply(pl[-seq_len(1 + nrow(qr$places))], function(s) tags$p(class = "hint", s)))
      },

      # Many answers in a few minutes, by the time each reached the
      # collector. Shown, never flagged or excluded.
      {
        bl <- sframe_burst_lines(qr$bursts, place_names())
        if (length(bl)) tags$div(class = "card", id = "quality-bursts",
          tags$div(class = "card-title", "Bursts of answers"),
          tags$p(bl[1]),
          if (length(bl) > 1) tags$ul(lapply(bl[-1], tags$li)))
      },

      tags$div(class = "card",
        tags$div(class = "card-title", "Duplicates and missingness"),
        if (isTRUE(qr$duplicates$checked)) {
          n_dup <- qr$duplicates$n_duplicates %||% 0L
          # Repeated IDs, so this line and the repeated answers below it
          # each say what they compared.
          tags$p(if (isTRUE(n_dup == 0)) "No respondent ID appears on more than one row."
                 else sprintf("%s the respondent ID of an earlier row.",
                              if (n_dup == 1) "1 row repeats" else paste(n_dup, "rows repeat")),
                 if (length(qr$duplicates$blank_rows))
                   paste0(" ", sframe_blank_id_sentence(qr$duplicates$blank_rows)))
        } else {
          tags$p(class = "hint",
            "Repeated respondent IDs were not checked. Name the respondent ID column to check them.")
        },
        if (isTRUE(qr$duplicates$answers_checked)) {
          n_ans <- length(qr$duplicates$answer_rows %||% integer(0))
          tags$p(if (n_ans == 0) "No submission repeats an earlier one's answers."
                 else sprintf("%s the answers of an earlier one, started within %s minutes of it.",
                              if (n_ans == 1) "1 submission repeats" else paste(n_ans, "submissions repeat"),
                              format(qr$duplicates$window_minutes)))
        },
        if (isTRUE(qr$range$checked)) {
          n_out <- nrow(qr$range$values)
          tags$p(if (n_out == 0) sprintf("Every answer to the %s with accepted limits lies within them.",
                                         sframe_count_noun(length(qr$range$items), "question"))
                 else sprintf("%s outside the accepted range of %s. Each is listed under Who was flagged, and why.",
                              if (n_out == 1) "1 answer lies" else paste(n_out, "answers lie"),
                              sframe_count_noun(length(unique(qr$range$values$item)), "question")))
        },
        tags$p(sprintf(
          "%s of respondents exceed the %.0f%% missing threshold%s.%s",
          pct(length(qr$missing$flagged_rows) / max(length(qr$missing$respondent_miss), 1)),
          qr$missing$flagged_threshold * 100,
          if (isTRUE(qr$missing$counts_required_only)) " on required questions" else "",
          if (isTRUE(qr$missing$counts_required_only))
            sprintf(" Optional questions left blank are not counted: %d answers.",
                    as.integer(sum(qr$missing$optional_skipped %||% 0))) else ""
        ))
      ),

      # Every value the codebook does not accept, as read_responses() found
      # it (sframe_response_problems()). Each is missing in every analysis.
      tags$div(class = "card", id = "check-problems",
        tags$div(class = "card-title", "Values the instrument does not accept"),
        {
          pr <- qr$problems
          if (!is.data.frame(pr) || nrow(pr) == 0) {
            tags$p("Every coded answer is one the instrument declares.")
          } else {
            tagList(
              tags$p(paste(
                "Spaces around a code were trimmed when the responses were read.",
                "Every other value below is treated as missing in every analysis.")),
              studio_scroll(tags$table(class = "table table-sm",
                tags$thead(tags$tr(tags$th("Column"), tags$th("Value"), tags$th("Problem"),
                                   tags$th("n"), tags$th("Rows"))),
                tags$tbody(lapply(seq_len(min(nrow(pr), 50)), function(k) tags$tr(
                  tags$td(pr$column[k]), tags$td(pr$value[k]), tags$td(pr$description[k]),
                  tags$td(pr$count[k]), tags$td(pr$rows[k]))))),
                "Values the instrument does not accept"),
              if (nrow(pr) > 50) tags$p(class = "hint", sprintf("And %d more.", nrow(pr) - 50))
            )
          }
        },
        # A scale whose choices include "Don't know" or the like (score_scales()
        # help lists the labels): scored as a value when its code lies in the
        # run of scores.
        {
          ns <- sframe_nonsubstantive_sentences(qr$nonsubstantive)
          if (length(ns)) tags$div(id = "check-nonsubstantive",
            lapply(ns, function(s) tags$p(class = "hint", s)))
        },
        # Each AHP block's number of criteria and the limit of 10, with the
        # reason, so it is known before the data are read as well as after.
        {
          # A block past 10 by its own options is warned about first.
          ahp <- c(tryCatch(sframe_ahp_limit_notes(rv$instrument), error = function(e) character(0)),
                   sframe_ahp_check_sentences(rv$instrument))
          if (length(ahp)) tags$div(id = "check-ahp-limit",
            lapply(ahp, function(s) tags$p(class = "hint", s)))
        }
      )
    )
  })

  output$reliability_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("compute reliability")
    } else if (is.null(rv$responses)) {
      no_responses_next("compute reliability")
    }
  })

  # The responses Analyse and Report use: the plan's exclusions applied
  # while the Quality switch is on. Reliability and validity read these too,
  # so alpha and omega match the Analyse screen.
  screened_responses <- reactive({
    req(rv$instrument, rv$responses)
    input$apply_exclusions
    studio_excl(tryCatch(sframe_screen_data(rv$responses, rv$instrument),
                         error = function(e) rv$responses))
  })

  # Missing data: the report's Missing Data section, on the respondents
  # Analyse and Report use.
  output$missing_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("see the missing data")
    } else if (is.null(rv$responses)) {
      no_responses_next("see the missing data")
    }
  })

  output$missing_output <- renderUI({
    req(rv$instrument, rv$responses)
    data <- screened_responses()
    mr <- tryCatch(sframe_missing_data_results(data, rv$instrument), error = function(e) e)
    if (inherits(mr, "error")) {
      return(tags$div(class = "card", tags$div(class = "card-title", "Missing data"),
        tags$p(paste("Missing-data diagnostics could not be computed:", conditionMessage(mr)))))
    }
    rs <- sframe_respondent_missing_summary(mr)
    patterns <- mr$patterns[, intersect(c("description", "n", "percent"), names(mr$patterns)),
                            drop = FALSE]
    n_all <- nrow(rv$responses)
    n_used <- nrow(data)
    rules <- mr$scale_missing_rules
    tagList(
      tags$div(class = "card",
        tags$div(class = "card-title", "Missing data"),
        if (n_used < n_all) tags$p(class = "hint", sprintf(
          "Uses the %s the plan keeps, as Analyse and Report do. The plan excludes %s.",
          sframe_count_noun(n_used, "respondent"), sframe_count_noun(n_all - n_used, "respondent"))),
        tags$p(rs$sentence),
        tags$p(id = "missing-mcar", HTML(sframe_apa_html(studio_mcar_sentence(mr$mcar)))),
        tags$p(class = "hint",
          "In R, sframe_missing_data_results() gives the numbers on this screen.")),
      tags$div(class = "card",
        tags$div(class = "card-title", "Item-wise missingness"),
        studio_result_table_tag(sframe_report_labels(mr$item_missing, rv$instrument),
                                "Item-wise missingness")),
      tags$div(class = "card",
        tags$div(class = "card-title", "Respondents by the number of items they left unanswered"),
        studio_result_table_tag(rs$table,
                                "Respondents by the number of items they left unanswered")),
      tags$div(class = "card",
        tags$div(class = "card-title", "Missing-data patterns"),
        studio_result_table_tag(patterns, "Missing-data patterns")),
      if (is.data.frame(rules) && nrow(rules) > 0) tags$div(class = "card",
        tags$div(class = "card-title", "Scale missing rules"),
        studio_result_table_tag(sframe_report_labels(rules, rv$instrument), "Scale missing rules"))
    )
  })

  # Codebook: the tables the report's Codebook section prints. It needs the
  # questionnaire alone.
  output$codebook_gate <- renderUI({
    if (is.null(rv$instrument)) no_instrument_next("see its codebook")
  })

  output$codebook_output <- renderUI({
    req(rv$instrument)
    cb <- tryCatch(sframe_codebook(rv$instrument), error = function(e) e)
    if (inherits(cb, "error")) {
      return(tags$div(class = "card", tags$div(class = "card-title", "Codebook"),
        tags$p(paste("The codebook could not be built:", conditionMessage(cb)))))
    }
    plan <- sframe_codebook_plan_display(rv$instrument)
    models <- cb$models_table
    tagList(
      tags$div(class = "card",
        tags$div(class = "card-title", "Survey items"),
        studio_plain_table(sframe_codebook_items_display(cb),
          c("ID", "Label", "Type", "Response options", "Scale", "Reverse", "Required", "Help text"),
          "Survey items"),
        tags$p(class = "hint", "In R, sframe_codebook() gives the tables on this screen.")),
      if (nrow(cb$scales_table) > 0) tags$div(class = "card",
        tags$div(class = "card-title", "Scale definitions"),
        studio_plain_table(cb$scales_table, c("ID", "Label", "Method", "Items (n)", "Item IDs"),
                           "Scale definitions")),
      if (is.data.frame(plan) && nrow(plan) > 0) tags$div(class = "card",
        tags$div(class = "card-title", "Pre-declared analysis plan"),
        studio_plain_table(plan, c("ID", "Research question", "Method", "Variables", "Decision rule"),
                           "Pre-declared analysis plan")),
      if (is.data.frame(models) && nrow(models) > 0) tags$div(class = "card",
        tags$div(class = "card-title", "Measurement and structural models"),
        studio_plain_table(models, c("ID", "Label", "Type", "Engine", "Constructs", "Paths"),
                           "Measurement and structural models"))
    )
  })

  reliability_result <- reactive({
    req(rv$instrument, rv$responses)
    tryCatch(
      sframe_reliability_results(screened_responses(), rv$instrument),
      error = function(e) NULL
    )
  })

  # plot() dispatches to plot.sframe_quality_report()/plot.sframe_reliability_report()
  # (ggplot2, guarded); returns NULL and draws nothing when ggplot2 is absent
  # or the report has no plottable rows, so these panels degrade quietly
  # rather than erroring.
  # The 2 Quality charts, or NULL where there is nothing to draw (no scale
  # long enough to check for straight-lining). A chart with nothing to draw
  # is 1 pixel high, where it left an empty 260 pixels above the tables.
  quality_plot <- reactive({
    req(rv$instrument, rv$responses)
    tryCatch(graphics::plot(quality_result()), error = function(e) NULL)
  })
  missing_plot <- reactive({
    req(rv$instrument, rv$responses)
    mr <- tryCatch(
      sframe_missing_data_results(rv$responses, rv$instrument),
      error = function(e) NULL
    )
    if (is.null(mr)) return(NULL)
    tryCatch(graphics::plot(mr), error = function(e) NULL)
  })
  # A chart with nothing to draw is left out. A 1 pixel chart rounded to 0
  # pixels at a browser zoom under 100%, and the device then stopped with
  # "invalid 'height' argument".
  output$studio_quality_chart_box <- renderUI({
    if (!is.null(quality_plot())) plotOutput("studio_quality_chart", height = "260px")
  })
  output$studio_missing_chart_box <- renderUI({
    if (!is.null(missing_plot())) plotOutput("studio_missing_chart", height = "260px")
  })
  output$studio_quality_chart <- shiny::renderPlot({
    gg <- quality_plot()
    req(gg)
    print(gg)
  }, bg = dash_surface)

  output$studio_missing_chart <- shiny::renderPlot({
    gg <- missing_plot()
    req(gg)
    print(gg)
  }, bg = dash_surface)

  # Scale-score correlation heatmap for the Dashboard tab's Scales view.
  # Scores are local row means per scale, on the filtered rows.
  output$studio_scale_cor_chart <- shiny::renderPlot({
    req(rv$instrument, rv$responses)
    resp <- dash_filtered_responses()
    if (!nrow(resp)) { plot.new(); text(.5, .5, "No responses match the filters.", col = dash_muted); return() }
    scs <- Filter(function(s) length(intersect(s$items, names(resp))) > 0,
                  rv$instrument$scales %||% list())
    if (length(scs) < 2) {
      plot.new(); text(.5, .5, "Define at least two scales to see correlations.", col = dash_muted)
      return()
    }
    scored <- as.data.frame(lapply(scs, function(sc) {
      nums <- lapply(resp[intersect(sc$items, names(resp))],
                     function(x) suppressWarnings(as.numeric(x)))
      rowMeans(do.call(cbind, nums), na.rm = TRUE)
    }))
    names(scored) <- vapply(scs, `[[`, character(1), "id")
    gg <- tryCatch(
      sframe_plot_correlation_matrix(scored, names(scored)),
      error = function(e) NULL
    )
    if (!is.null(gg)) { print(gg); return() }
    plot.new(); text(.5, .5, "Install ggplot2 to see the correlation heatmap.", col = dash_muted)
  }, bg = dash_surface)

  output$studio_reliability_chart <- shiny::renderPlot({
    req(rv$instrument, rv$responses)
    rr <- reliability_result()
    if (is.null(rr) || length(rr) == 0) return()
    gg <- tryCatch(graphics::plot(rr), error = function(e) NULL)
    if (!is.null(gg)) print(gg)
  }, bg = dash_surface)

  output$reliability_output <- renderUI({
    req(rv$instrument, rv$responses)
    rr <- reliability_result()
    if (is.null(rr) || length(rr) == 0) {
      return(tags$div(class = "card",
        "No scales with two or more items found in response data."))
    }

    # 1 table, a row per scale, as the report prints it, in place of a card
    # of 4 rows per scale.
    apa2 <- function(x) if (is.null(x) || !is.finite(x)) "\u2014" else sub("^(-?)0\\.", "\\1.", sprintf("%.2f", x))
    rel_tbl <- data.frame(
      Scale = vapply(rr, function(sc) as.character(sc$label %||% sc$scale_id), character(1)),
      Items = vapply(rr, function(sc) as.integer(sc$n_items %||% NA), integer(1)),
      N = vapply(rr, function(sc) as.integer(sc$n %||% NA), integer(1)),
      `Cronbach's alpha` = vapply(rr, function(sc) apa2(sc$alpha), character(1)),
      `McDonald's omega` = vapply(rr, function(sc) apa2(sc$omega_t), character(1)),
      check.names = FALSE, stringsAsFactors = FALSE)
    n_all <- nrow(rv$responses)
    n_used <- nrow(screened_responses())
    cards <- list(tags$div(class = "card",
      tags$div(class = "card-title", "Reliability"),
      if (n_used < n_all) tags$p(class = "hint", sprintf(
        "Uses the %s the plan keeps, as Analyse and Report do. The plan excludes %s.",
        sframe_count_noun(n_used, "respondent"), sframe_count_noun(n_all - n_used, "respondent"))),
      studio_result_table_tag(rel_tbl, "Reliability of each scale")))

    # CR, AVE and HTMT beside alpha and omega, as the report prints them.
    v <- tryCatch(sframe_scale_validity(screened_responses(), rv$instrument), error = function(e) NULL)
    if (!is.null(v)) {
      # The note's citations resolve to text that is already escaped, so it
      # goes in as HTML; escaping it again printed "Fornell &amp; Larcker".
      note <- sframe_resolve_citations(v$note, sframe_reference_index(rv$instrument))
      cards <- c(cards, list(tags$div(class = "card", id = "validity_card",
        tags$div(class = "card-title", "Validity"),
        if (is.data.frame(v$table)) studio_result_table_tag(v$table,
          "Composite reliability and average variance extracted"),
        if (is.data.frame(v$htmt)) studio_result_table_tag(v$htmt, "HTMT between scales"),
        tags$p(class = "hint", HTML(note)),
        if (length(v$flags)) tags$div(class = "flag-list",
          tags$p(tags$strong("To check:")),
          tags$ul(lapply(v$flags, tags$li)))
        else tags$p(class = "hint", "No loading, AVE or HTMT crosses its cut-off.")
      )))
    }
    do.call(tagList, cards)
  })

  output$analysis_gate <- renderUI({
    if (is.null(rv$instrument)) {
      return(no_instrument_next("plan analyses"))
    }
    NULL
  })

  # Analyse shows the declared plan read-only and runs it. The
  # builder's Plan is the only plan editor, and "Change plan" opens it.
  output$analysis_declared_plan <- renderUI({
    req(rv$instrument)
    labels <- vapply(analysis_registry, function(r) as.character(r$label %||% "")[1], character(1))
    tbl <- sframe_studio_declared_plan(rv$instrument, labels)
    tags$div(class = "card", id = "declared_plan_card",
      tags$div(class = "card-title", "Declared plan"),
      tags$p(class = "hint", if (is.null(rv$responses))
        "The analyses declared in Plan. Load responses and Analyse runs them as declared."
        else "The analyses declared in Plan, run as declared against the loaded responses. A change to the plan now is recorded as a design amendment."),
      if (is.null(tbl)) tags$p(class = "hint", "No analyses are declared yet.")
      else studio_scroll(shiny::HTML(shiny::renderTable(tbl, rownames = FALSE)()),
                         "Declared plan"),
      tags$a(href = "#", id = "analysis_change_plan", `data-nav` = "plan", class = "btn btn-outline sf-secondary", "Change plan"))
  })

  # One shared run of the analysis plan (with charts when ggplot2 is
  # installed), reused by the Run result cards and the Report screen's
  # Interpretations card, so the plan does not run once per consumer. It
  # runs 1 research question at a time and lets the page update between
  # them, so each result card fills in as its research question finishes.
  # A new questionnaire, new responses, the Chart theme or the exclusions
  # switch starts the run again.
  plan_run <- reactiveValues(gen = 0L, done = 0L, total = 0L,
                             final = NULL, error = NULL)
  # 1 value per research question, named by its place in the plan, so each
  # result card depends on its own research question only.
  plan_slots <- reactiveValues()
  plan_state <- NULL
  plan_seed <- formals(run_analysis_plan)$seed
  # The plan runs once a screen that shows its results has opened: Analyse
  # or Report. Until then a slow block, such as a bootstrapped model fit,
  # cannot hold the other screens.
  plan_wanted <- reactiveVal(FALSE)
  observe({
    if (!isTRUE(plan_wanted()) && isTRUE(rv$active_screen %in% c("analysis", "export"))) plan_wanted(TRUE)
  })
  observe({
    inst <- rv$instrument
    resp <- rv$responses
    pal <- input$rpt_palette %||% "web"
    input$apply_exclusions
    wanted <- plan_wanted()
    isolate({
      plan_run$gen <- plan_run$gen + 1L
      for (k in names(shiny::reactiveValuesToList(plan_slots))) plan_slots[[k]] <- NULL
      plan_run$final <- NULL
      plan_run$error <- NULL
      plan_run$done <- 0L
      plan_run$total <- 0L
      plan_state <<- NULL
      if (!isTRUE(wanted) || is.null(inst) || is.null(resp) || !length(inst$analysis_plan %||% list())) return()
      st <- tryCatch(studio_excl(sframe_plan_seeded(plan_seed, sframe_plan_start(
        resp, inst, plots = requireNamespace("ggplot2", quietly = TRUE),
        plot_palette = pal))), error = function(e) e)
      if (inherits(st, "error")) {
        plan_run$error <- st
        return()
      }
      plan_state <<- st
      plan_run$total <- st$total
    })
  })
  observe({
    plan_run$gen
    st <- plan_state
    if (is.null(st)) return()
    more <- isolate({
      if (st$done >= st$total) return(FALSE)
      gen <- plan_run$gen
      ok <- tryCatch({
        studio_excl(sframe_plan_seeded(plan_seed, sframe_plan_step(st)))
        TRUE
      }, error = function(e) {
        plan_run$error <- e
        FALSE
      })
      if (!isTRUE(ok) || !identical(plan_state, st)) return(FALSE)
      k <- st$done
      plan_slots[[as.character(k)]] <- list(gen = gen,
        result = sframe_plan_stamp(st$results[[k]], st$data))
      plan_run$done <- k
      if (k >= st$total) {
        out <- sframe_plan_finish(st)
        attr(out, "seed") <- plan_seed
        plan_run$final <- out
      }
      k < st$total
    })
    # The next research question runs after the page has the results so
    # far, which also lets the browser build paint between them.
    if (isTRUE(more)) invalidateLater(0)
  })
  analysis_results_r <- reactive({
    if (!is.null(plan_run$error)) return(plan_run$error)
    plan_run$final
  })
  # A result card's own result, once its research question has finished.
  plan_slot_r <- function(k) {
    slot <- plan_slots[[as.character(k)]]
    if (is.null(slot) || !identical(slot$gen, plan_run$gen)) NULL else slot$result
  }
  # "Running research question 2 of 5" while the plan runs, above the
  # result cards on the Run and Report screens.
  studio_plan_progress <- function() {
    total <- plan_run$total
    done <- plan_run$done
    if (!is.null(plan_run$error) || total == 0 || done >= total) return(NULL)
    tags$p(class = "sf-plan-running", role = "status", `aria-live` = "polite",
           sprintf("Running research question %d of %d", done + 1L, total))
  }
  output$sf_plan_progress_run <- renderUI(studio_plan_progress())
  output$sf_plan_progress_report <- renderUI(studio_plan_progress())

  # The width of the main pane, sent by the page as it changes, in steps
  # of 80 px, and the charts' width from it in inches at 96 px each.
  studio_chart_width <- shiny::debounce(reactive({
    px <- suppressWarnings(as.numeric(input$sf_main_px))
    if (!length(px) || is.na(px)) return(7.2)
    # Narrower on a small screen, never wider than a page's 7.2 inches.
    min(7.2, max(4, (px - 80) / 96))
  }), 400)
  # Charts are drawn when their place on the page is opened or scrolled
  # into view, and kept once drawn. The page asks for a chart by its
  # research question's place in the plan and the run it belongs to.
  chart_cache <- new.env(parent = emptyenv())
  observeEvent(list(plan_run$gen, studio_chart_width()), {
    rm(list = ls(chart_cache), envir = chart_cache)
    session$sendCustomMessage("sf-chart-reset", list(gen = plan_run$gen))
  }, ignoreInit = TRUE)
  studio_chart_html <- function(k, result) {
    key <- as.character(k)
    if (is.null(chart_cache[[key]])) {
      plot_tags <- studio_result_plot_tags(result, width = shiny::isolate(studio_chart_width()))
      chart_cache[[key]] <- as.character(do.call(tagList, plot_tags))
    }
    chart_cache[[key]]
  }
  observeEvent(input$sf_chart_want, {
    want <- input$sf_chart_want
    k <- suppressWarnings(as.integer(want$k))
    req(length(k) == 1, !is.na(k), identical(as.integer(want$gen), plan_run$gen))
    result <- isolate(plan_slot_r(k))
    req(!is.null(result))
    session$sendCustomMessage("sf-chart", list(k = k, gen = plan_run$gen,
                                               html = studio_chart_html(k, result)))
  })
  # The place a result's chart goes, with a Show chart button until it is
  # drawn. A chart drawn already comes with the card.
  studio_chart_slot <- function(k, result) {
    has_plot <- !is.null(result$plot) ||
      (is.list(result$diagnostic_plots) && length(result$diagnostic_plots) > 0)
    if (!has_plot) {
      return(if (length(result$figure_note) && nzchar(result$figure_note))
        tags$p(class = "hint sf-figure-note", result$figure_note))
    }
    drawn <- chart_cache[[as.character(k)]]
    tags$div(class = "sf-chart-slot", `data-k` = k, `data-gen` = plan_run$gen,
             `data-drawn` = if (!is.null(drawn)) "true" else "false",
      if (!is.null(drawn)) HTML(drawn) else
        tags$button(type = "button", class = "btn sf-secondary sf-show-chart", "Show chart"))
  }
  # A result card's slot while its research question waits to run.
  studio_pending_result <- function() {
    tags$p(class = "hint sf-result-pending", `data-sf-pending` = "true",
           "Waiting for this result.")
  }

  output$analysis_results_row <- renderUI({
    fluidRow(column(12, studio_pending_output("analysis_results_output", "Working out the results. The first time can take a minute or two.")))
  })

  # Drop from scale and Put back under a result. Each button sends 1
  # event input, as the amendment dialog's buttons do.
  studio_event_button <- function(input_id, label, value, cls = "btn-default sf-secondary") {
    tags$button(type = "button", class = paste("btn", cls),
      onclick = sprintf("Shiny.setInputValue('%s', %s, {priority: 'event'})",
        input_id, jsonlite::toJSON(c(value, at = "now"), auto_unbox = TRUE)),
      label)
  }
  studio_flag_section <- function(result) {
    flags <- sframe_studio_result_flags(result)
    block <- as.character(result$block_id %||% "")[1]
    hashes <- vapply(rv$instrument$amendments %||% list(),
                     function(a) as.character(a$new_hash %||% "")[1], character(1))
    dropped <- Filter(function(d) identical(d$block, block) && d$hash %in% hashes, rv$drops)
    if (!nrow(flags) && !length(dropped)) return(NULL)
    tags$div(class = "flag-list", `data-block` = block,
      if (nrow(flags)) tagList(
        tags$div(class = "flag-head", "Items past the usual cut-offs"),
        tags$p(class = "hint", sframe_studio_drop_note),
        lapply(seq_len(nrow(flags)), function(k) tags$div(class = "flag-row",
          tags$span(sframe_studio_flag_reason(rv$instrument, flags[k, , drop = FALSE])),
          if (length(sframe_studio_drop_targets(rv$instrument, flags[k, ])))
            studio_event_button("flag_drop", "Drop from scale",
              list(block = block, item = flags$item[k]))))),
      lapply(dropped, function(d) tags$div(class = "flag-row",
        tags$span(sprintf("%s was dropped from %s in this session.",
                          sframe_studio_name(rv$instrument, d$item),
                          sframe_studio_names(rv$instrument, d$from))),
        studio_event_button("flag_put_back", "Put back", list(hash = d$hash)))))
  }

  observeEvent(input$flag_drop, {
    req(rv$instrument)
    results <- analysis_results_r()
    req(!is.null(results), !inherits(results, "error"))
    hit <- Filter(function(r) identical(as.character(r$block_id %||% "")[1],
                                        input$flag_drop$block), results)
    req(length(hit) > 0)
    flags <- sframe_studio_result_flags(hit[[1]])
    flag <- flags[flags$item == input$flag_drop$item, , drop = FALSE]
    req(nrow(flag) == 1)
    p <- tryCatch(sframe_studio_drop_proposal(rv$instrument, flag),
                  error = function(e) e)
    if (inherits(p, "error") || is.null(p)) {
      showNotification(if (inherits(p, "error")) conditionMessage(p) else
        paste(flag$item, "is in no scale or model, so there is nothing to drop."),
        type = "error", duration = 10)
      return()
    }
    before <- rv$instrument
    amend_dlg$open(before, p$after, start_label = p$start_label,
      defaults = p$defaults,
      on_apply = function(new, how) {
        h <- new$amendments[[length(new$amendments)]]$new_hash
        rv$drops[[h]] <- list(hash = h, item = p$item, from = p$from,
                              block = p$block, before = before, after = new)
        studio_apply_amended(new, how)
      })
  })

  observeEvent(input$flag_put_back, {
    req(rv$instrument)
    d <- rv$drops[[input$flag_put_back$hash]]
    req(!is.null(d))
    restored <- tryCatch(sframe_studio_put_back(rv$instrument, d),
                         error = function(e) e)
    if (inherits(restored, "error")) {
      showNotification(conditionMessage(restored), type = "error", duration = 10)
      return()
    }
    amend_dlg$open(rv$instrument, restored,
      start_label = sprintf("Put %s back in %s, as it was before the drop.",
                            sframe_studio_name(rv$instrument, d$item),
                            sframe_studio_names(rv$instrument, d$from)),
      defaults = list(reason_code = "model_respecification",
        reason_text = sprintf("Put %s back in %s.", sframe_studio_name(rv$instrument, d$item),
                              sframe_studio_names(rv$instrument, d$from)),
        deviation_report = sprintf("%s (%s) returned to %s, undoing the drop recorded earlier.",
                                   sframe_studio_name(rv$instrument, d$item), d$item,
                                   sframe_studio_names(rv$instrument, d$from))),
      on_apply = function(new, how) {
        rv$drops[[d$hash]] <- NULL
        studio_apply_amended(new, how)
      })
  })

  # The Run results: 1 card per research question, each filled in by its
  # own output as its research question finishes, so the cards already on
  # the page stay as they are while the rest run.
  output$analysis_results_output <- renderUI({
    req(rv$instrument)
    plan <- rv$instrument$analysis_plan %||% list()
    if (length(plan) == 0) {
      return(NULL)
    }
    if (is.null(rv$responses)) {
      return(tags$div(class = "card",
        tags$div(class = "card-title", "Run results"),
        tags$p(class = "hint", "Upload response data to run saved analysis plans.")))
    }
    if (inherits(plan_run$error, "error")) {
      return(tags$div(class = "card",
        tags$div(class = "card-title", "Run results"),
        tags$p(conditionMessage(plan_run$error))))
    }
    labels <- sframe_plan_labels(plan)
    tagList(
      uiOutput("sf_plan_progress_run"),
      # Written exclusion rules that the plan does not apply.
      if (sframe_exclusions_unapplied(rv$instrument)) {
        tags$p(class = "plan-msg", id = "exclusions_unapplied", role = "status",
               sframe_exclusions_unapplied_note)
      },
      lapply(seq_along(plan), function(i) {
        block <- plan[[i]]
        tags$div(class = "card", `data-rq` = block$id %||% "",
          tags$div(class = "card-title", studio_rq_heading(labels[[i]], block$id)),
          tags$p(block$research_question %||% ""),
          uiOutput(paste0("sf_run_result_", i)))
      }))
  })
  studio_run_result <- function(i, result) {
    tagList(
      studio_run_result_body(i, result),
      if (is.null(result$error)) studio_flag_section(result),
      # The chart sits inside its result card, under the result, matching
      # the report's table-plus-plot pairing. Regression adds its four
      # diagnostic panels beneath the main chart.
      studio_chart_slot(i, result)
    )
  }
  # 1 output per place in the plan, made once for each place the largest
  # plan so far has. Each reads its own research question's result.
  result_outputs_made <- 0L
  observe({
    n <- length(rv$instrument$analysis_plan %||% list())
    if (n <= result_outputs_made) return()
    for (i in seq.int(result_outputs_made + 1L, n)) local({
      k <- i
      output[[paste0("sf_run_result_", k)]] <- renderUI({
        result <- plan_slot_r(k)
        if (is.null(result)) return(studio_pending_result())
        # The place finds the chart. The label is what the reader sees.
        label <- sframe_plan_labels(rv$instrument$analysis_plan %||% list())[k]
        if (!is.na(label)) result$plan_label <- label
        studio_run_result(k, result)
      })
      output[[paste0("sf_interp_result_", k)]] <- renderUI({
        if (is.null(rv$responses)) {
          return(tags$p(class = "hint", "Upload response data to see the result while you write."))
        }
        result <- plan_slot_r(k)
        if (is.null(result)) return(studio_pending_result())
        if (!is.null(result$error)) return(tags$p(class = "hint", paste("Error:", result$error)))
        if (nzchar(result$apa %||% "")) {
          # The result, then what it means for the planned decision rule.
          tagList(
            tags$p(class = "sf-interp-result", tags$strong("Result: "), HTML(sframe_apa_html(result$apa))),
            HTML(sframe_decision_html(result)))
        }
      })
      output[[paste0("sf_interp_more_", k)]] <- renderUI({
        result <- plan_slot_r(k)
        if (is.null(result) || !is.null(result$error)) return(NULL)
        label <- sframe_plan_labels(rv$instrument$analysis_plan %||% list())[k]
        studio_interp_more(k, result, if (is.na(label)) sprintf("RQ %d", k) else label)
      })
    })
    result_outputs_made <<- n
  })

  output$dashboard_gate <- renderUI({
    if (is.null(rv$instrument)) {
      return(no_instrument_next("explore the responses"))
    }
    if (is.null(rv$responses)) {
      return(no_responses_next("explore the responses"))
    }
    NULL
  })

  # Inline response dashboard, ported from launch_dashboard() and wired to the
  # studio's reactive instrument and responses (base-R charts, no new imports).
  dash_q_items <- reactive({
    Filter(function(i) !(i$type %in% c("section_break", "text_block")),
           rv$instrument$items %||% list())
  })
  dash_find <- function(components, id) {
    for (cp in components %||% list()) if (identical(cp$id, id)) return(cp)
    NULL
  }

  # The filter bar names each filter by its question and offers the choice
  # labels. Filters apply to the 4 dashboard views and the CSV download. The
  # Quality screen stays on every response.
  dash_date_col <- reactive(dashboard_date_column(rv$responses))
  dash_filter_cols <- reactive(dashboard_categorical_columns(rv$responses, rv$instrument))

  output$dash_filter_bar <- renderUI({
    req(rv$instrument)
    responses <- rv$responses
    instr <- rv$instrument
    date_col <- dash_date_col()
    cat_cols <- dash_filter_cols()
    if (is.null(responses) || nrow(responses) == 0) return(NULL)
    # Explore's 1 primary action (item 12e), on all 4 views. The CSV holds
    # the responses the filters keep.
    csv_btn <- tags$div(class = "dash-actions",
      downloadButton("dash_dl_csv", "Download CSV", class = "btn-primary sf-primary"),
      tags$span(class = "hint", "The CSV holds the responses the filters keep."))
    if (!length(cat_cols) && is.null(date_col)) return(csv_btn)
    labels <- sframe_label_lookup(instr)
    cats <- lapply(cat_cols, function(nm) {
      vals <- sort(unique(as.character(responses[[nm]][!is.na(responses[[nm]])])))
      if (!length(vals)) return(NULL)
      value_labels <- sframe_item_value_labels(instr, nm)
      shown <- ifelse(vals %in% names(value_labels), unname(value_labels[vals]), vals)
      tags$div(
        selectInput(
          paste0("dash_filter_", nm),
          dashboard_filter_label(if (nm %in% names(labels)) unname(labels[[nm]]) else nm),
          choices = stats::setNames(vals, shown),
          selected = character(0),
          multiple = TRUE,
          width = "100%"
        )
      )
    })
    cats <- Filter(Negate(is.null), cats)

    date_ui <- NULL
    if (!is.null(date_col)) {
      d <- dashboard_parse_date(responses[[date_col]])
      d <- d[!is.na(d)]
      if (length(d)) {
        date_ui <- tags$div(
          tags$label(dashboard_date_label(date_col)),
          shiny::dateRangeInput("dash_filter_date_range", NULL, start = min(d),
                                end = max(d), min = min(d), max = max(d),
                                width = "100%")
        )
      }
    }

    tags$div(
      class = "filter-bar",
      tags$div(class = "filter-head", tags$div(class = "card-title", "Filters"), csv_btn),
      tags$div(class = "filter-grid", c(cats, list(date_ui))),
      tags$div(class = "filter-note", paste(
        "Every question with a few fixed answers is a filter, with the submission date.",
        "Leave a filter blank to include all responses."))
    )
  })

  # Drawn while Explore is hidden, so its 1 primary action is there the
  # moment the screen opens.
  shiny::outputOptions(output, "dash_filter_bar", suspendWhenHidden = FALSE)

  dash_filtered_responses <- reactive({
    out <- rv$responses
    if (is.null(out)) return(NULL)
    for (nm in dash_filter_cols()) {
      selected <- input[[paste0("dash_filter_", nm)]]
      if (length(selected)) {
        out <- out[as.character(out[[nm]]) %in% selected, , drop = FALSE]
      }
    }
    date_col <- dash_date_col()
    if (!is.null(date_col) && !is.null(input$dash_filter_date_range)) {
      d <- dashboard_parse_date(out[[date_col]])
      rng <- dashboard_parse_date(input$dash_filter_date_range)
      keep <- is.na(d) | (d >= rng[1] & d <= rng[2])
      out <- out[keep, , drop = FALSE]
    }
    out
  })

  output$studio_dashboard_content <- renderUI({
    req(rv$instrument)
    if (is.null(rv$responses)) return(NULL)
    view <- input$dashboard_view %||% "Overview"
    resp <- dash_filtered_responses()
    instr <- rv$instrument

    if (identical(view, "Overview")) {
      date_range <- "Not available"
      if ("submitted_at" %in% names(resp)) {
        dts <- suppressWarnings(as.Date(substr(as.character(resp$submitted_at), 1, 10)))
        dts <- dts[!is.na(dts)]
        if (length(dts) > 1) {
          date_range <- paste0(format(min(dts), "%d %b"), " to ",
                               format(max(dts), "%d %b %Y"))
        }
      }
      kpi <- function(v, l) tags$div(class = "stat-box",
        tags$div(class = studio_stat_class(v), v), tags$div(class = "stat-lbl", l))
      return(tagList(
        tags$div(class = "stat-row",
          kpi(nrow(rv$responses), "Responses"),
          tags$div(class = "stat-box", id = "dash_filtered_tile",
            tags$div(class = "stat-val", nrow(resp)),
            tags$div(class = "stat-lbl", "Filtered responses")),
          kpi(length(dash_q_items()), "Items"),
          kpi(length(instr$scales %||% list()), "Scales"),
          kpi(length(instr$checks %||% list()), "Checks"),
          kpi(date_range, "Date range")
        ),
        studio_stopping_card(nrow(rv$responses), instr),
        tags$div(class = "card",
          tags$div(class = "card-title", "Questionnaire summary"),
          # One fact to a line, so the summary needs no separators.
          tags$div(class = "hint", id = "dash_summary_facts",
            tags$div(paste0("Title: ", instr$meta$title %||% "Untitled")),
            tags$div(paste0("Version: ", instr$meta$version %||% "Not available")),
            tags$div(paste0("Layout: ", if (identical(instr$render$mode, "conversational"))
              "one question at a time" else "pages of questions")))
        )
      ))
    }

    if (identical(view, "Items")) {
      qi <- dash_q_items()
      if (!length(qi)) return(tags$div(class = "card", "No question items."))
      ch <- sframe_studio_item_choices(qi)
      return(tagList(
        selectInput("dash_item_sel", "Select item", choices = ch, width = "100%"),
        tags$div(class = "card",
          tags$div(class = "card-title", "Response distribution"),
          shiny::plotOutput("studio_item_chart", height = "300px")),
        uiOutput("studio_item_table")
      ))
    }

    if (identical(view, "Scales")) {
      scs <- instr$scales %||% list()
      if (!length(scs)) return(tags$div(class = "card", "No scales defined."))
      ch <- stats::setNames(
        vapply(scs, `[[`, character(1), "id"),
        vapply(scs, function(s) paste0(s$id, ": ", s$label), character(1)))
      def_rows <- lapply(scs, function(s) {
        tags$tr(
          tags$td(s$id),
          tags$td(s$label %||% ""),
          tags$td(s$method %||% s$scoring %||% "mean"),
          tags$td(paste(s$items, collapse = ", ")),
          tags$td(paste(s$reverse %||% character(0), collapse = ", "))
        )
      })
      return(tagList(
        selectInput("dash_scale_sel", "Select scale", choices = ch, width = "380px"),
        tags$div(class = "card",
          tags$div(class = "card-title", "Scale score distribution"),
          shiny::plotOutput("studio_scale_chart", height = "280px")),
        if (length(scs) >= 2) {
          tags$div(class = "card",
            tags$div(class = "card-title", "Scale score correlations"),
            shiny::plotOutput("studio_scale_cor_chart", height = "320px"))
        },
        table_card("Scale definitions",
          headers = c("ID", "Label", "Method", "Items", "Reverse items"),
          rows = def_rows, empty_label = "No scales defined.")
      ))
    }

    tags$div(class = "card",
      tags$div(class = "card-title", "Raw responses"),
      tags$p(class = "hint", paste0("Showing the first 200 of ", nrow(resp), " rows.")),
      studio_scroll(shiny::tableOutput("studio_raw_table"), "Raw responses")
    )
  })

  output$studio_item_chart <- shiny::renderPlot({
    req(rv$instrument, rv$responses, input$dash_item_sel)
    resp <- dash_filtered_responses()
    if (!nrow(resp)) { plot.new(); text(.5, .5, "No responses match the filters.", col = dash_muted); return() }
    item <- dash_find(rv$instrument$items, input$dash_item_sel)
    # A matrix question answers in 1 column per row, <id>__<row>, and has no
    # column of its own: every row is drawn in 1 chart.
    if (!is.null(item) && identical(item$type, "matrix")) {
      cs <- dash_find(rv$instrument$choices, item$choice_set %||% "")
      counts <- sframe_studio_matrix_counts(item, resp, cs)
      if (!nrow(counts) || sum(counts$count) == 0) {
        plot.new(); text(.5, .5, "No answers to this question yet.", col = dash_muted); return()
      }
      gg <- tryCatch(sframe_plot_likert_matrix(item, resp, cs), error = function(e) NULL)
      if (!is.null(gg)) { print(gg); return() }
      tab <- xtabs(count ~ value + row, data = transform(counts,
        value = factor(value, levels = unique(value)),
        row = factor(row_label, levels = unique(row_label))))
      # The legend sits in the top margin, in 1 row, so it never covers the
      # first bar.
      op <- par(mar = c(4, 9, 3, 1), bg = dash_surface); on.exit(par(op))
      fills <- grDevices::hcl.colors(nrow(tab), "Blues 3", rev = TRUE)
      barplot(tab, horiz = TRUE, las = 1, border = NA, xlab = "Count",
              col = fills, cex.names = .8, cex.axis = .8)
      usr <- par("usr")
      legend(x = mean(usr[1:2]), y = usr[4], xjust = .5, yjust = 0,
             legend = unique(counts$label), fill = fills, border = NA,
             horiz = TRUE, bty = "n", cex = .8, xpd = TRUE)
      return()
    }
    if (is.null(item) || !input$dash_item_sel %in% names(resp)) {
      plot.new(); text(.5, .5, "No data for this item.", col = dash_muted); return()
    }
    col_data <- resp[[input$dash_item_sel]]
    t <- item$type
    cs <- dash_find(rv$instrument$choices, item$choice_set %||% "")
    gg <- tryCatch(sframe_plot_item_chart(item, col_data, cs), error = function(e) NULL)
    if (!is.null(gg)) { print(gg); return() }
    op <- par(mar = c(4, 9, 2, 1), bg = dash_surface); on.exit(par(op))
    if (t %in% c("likert", "single_choice", "multiple_choice")) {
      if (!is.null(cs)) {
        freq <- table(factor(col_data, levels = as.character(cs$values)))
        names(freq) <- cs$labels
      } else {
        freq <- table(col_data)
      }
      barplot(freq, horiz = TRUE, las = 1, col = dash_theme, border = NA,
              xlab = "Frequency", cex.names = .8, cex.axis = .8)
    } else if (t %in% c("numeric", "slider", "rating")) {
      num <- suppressWarnings(as.numeric(col_data)); num <- num[!is.na(num)]
      if (!length(num)) { plot.new(); text(.5, .5, "No numeric data."); return() }
      hist(num, col = dash_theme, border = dash_surface, main = NULL,
           xlab = item$label, ylab = "Count", las = 1, cex.axis = .8)
    } else {
      plot.new()
      text(.5, .5, paste0("Chart unavailable for type '", t, "'."), col = dash_muted)
    }
  }, bg = dash_surface)
  shiny::outputOptions(output, "studio_item_chart", suspendWhenHidden = FALSE)

  output$studio_item_table <- renderUI({
    req(rv$instrument, rv$responses, input$dash_item_sel)
    resp <- dash_filtered_responses()
    if (!nrow(resp)) return(tags$p(class = "hint", "No responses match the filters."))
    item <- dash_find(rv$instrument$items, input$dash_item_sel)
    if (!is.null(item) && identical(item$type, "matrix")) {
      cs <- dash_find(rv$instrument$choices, item$choice_set %||% "")
      counts <- sframe_studio_matrix_counts(item, resp, cs)
      if (!nrow(counts)) return(NULL)
      rows <- lapply(seq_len(nrow(counts)), function(i) tags$tr(
        tags$td(counts$row_label[i]), tags$td(counts$value[i]), tags$td(counts$label[i]),
        tags$td(counts$count[i]), tags$td(sprintf("%.1f%%", counts$percent[i]))
      ))
      return(table_card("Frequency counts by row",
        headers = c("Row", "Value", "Label", "Count", "Percent"),
        rows = rows, empty_label = "No responses."))
    }
    if (is.null(item) || !input$dash_item_sel %in% names(resp)) return(NULL)
    col_data <- resp[[input$dash_item_sel]]
    if (item$type %in% c("likert", "single_choice", "multiple_choice")) {
      cs <- dash_find(rv$instrument$choices, item$choice_set %||% "")
      if (!is.null(cs)) {
        freq <- table(factor(col_data, levels = as.character(cs$values)))
        labs <- cs$labels
        vals <- as.character(cs$values)
      } else {
        freq <- table(col_data); labs <- names(freq); vals <- names(freq)
      }
      tot <- sum(freq)
      rows <- lapply(seq_along(freq), function(i) tags$tr(
        tags$td(vals[i]), tags$td(labs[i]), tags$td(as.integer(freq[i])),
        tags$td(if (tot > 0) sprintf("%.1f%%", 100 * freq[i] / tot) else "0%")
      ))
      table_card("Frequency counts",
        headers = c("Value", "Label", "Count", "Percent"),
        rows = rows, empty_label = "No responses.")
    } else if (item$type %in% c("numeric", "slider", "rating")) {
      num <- suppressWarnings(as.numeric(col_data)); num <- num[!is.na(num)]
      if (!length(num)) return(NULL)
      rows <- list(tags$tr(
        tags$td(length(num)), tags$td(round(mean(num), 2)), tags$td(round(stats::sd(num), 2)),
        tags$td(round(min(num), 2)), tags$td(round(stats::median(num), 2)), tags$td(round(max(num), 2))
      ))
      rng <- sframe_item_range_text(item)
      tagList(
        table_card("Summary statistics",
          headers = c("N", "Mean", "SD", "Min", "Median", "Max"),
          rows = rows, empty_label = "No numeric data."),
        if (nzchar(rng)) tags$p(class = "hint sf-accepted-range",
                                paste0("Accepted values ", rng, ".")))
    } else {
      NULL
    }
  })
  shiny::outputOptions(output, "studio_item_table", suspendWhenHidden = FALSE)

  output$studio_scale_chart <- shiny::renderPlot({
    req(rv$instrument, rv$responses, input$dash_scale_sel)
    resp <- dash_filtered_responses()
    if (!nrow(resp)) { plot.new(); text(.5, .5, "No responses match the filters.", col = dash_muted); return() }
    sc <- dash_find(rv$instrument$scales, input$dash_scale_sel)
    if (is.null(sc)) return()
    cols <- intersect(sc$items, names(resp))
    if (!length(cols)) {
      plot.new(); text(.5, .5, "Scale items not in responses.", col = dash_muted); return()
    }
    nums <- lapply(resp[cols], function(x) suppressWarnings(as.numeric(x)))
    scores <- rowMeans(do.call(cbind, nums), na.rm = TRUE); scores <- scores[!is.na(scores)]
    if (!length(scores)) {
      plot.new(); text(.5, .5, "No valid scale scores.", col = dash_muted); return()
    }
    gg <- tryCatch(sframe_plot_scale_chart(scores, sc$label), error = function(e) NULL)
    if (!is.null(gg)) { print(gg); return() }
    op <- par(mar = c(4, 4, 2, 1), bg = dash_surface); on.exit(par(op))
    hist(scores, col = dash_theme, border = dash_surface, main = NULL,
         xlab = paste0(sc$label, " score"), ylab = "Count", las = 1, cex.axis = .8)
    abline(v = mean(scores), col = dash_danger, lwd = 2, lty = 2)
  }, bg = dash_surface)
  shiny::outputOptions(output, "studio_scale_chart", suspendWhenHidden = FALSE)

  output$studio_raw_table <- shiny::renderTable({
    req(rv$responses)
    head(dash_filtered_responses(), 200)
  }, striped = TRUE, hover = TRUE, bordered = FALSE, width = "100%", na = "")

  output$dash_dl_csv <- downloadHandler(
    filename = function() {
      paste0(gsub("[^a-zA-Z0-9]", "_", rv$instrument$meta$title %||% "survey"),
             "_responses.csv")
    },
    content = function(file) {
      utils::write.csv(dash_filtered_responses(), file, row.names = FALSE, na = "")
    }
  )

  output$export_gate <- renderUI({
    if (is.null(rv$instrument)) {
      no_instrument_next("export files")
    }
  })
  # Report opens on the tab that fits the data: Reproduce and register
  # before any responses, Interpret once they load. It moves only when that
  # changes, so new responses over old ones leave the tab the user is on.
  report_had_data <- NA
  observe({
    has <- !is.null(rv$responses)
    if (identical(has, report_had_data)) return()
    report_had_data <<- has
    session$sendCustomMessage("studio-report-tab",
                              list(tab = if (has) "interpret" else "reproduce"))
  })

  # A non-clickable placeholder shown when an export is not yet possible, so the
  # user cannot trigger a download that would error.
  export_disabled_btn <- function(label, hint, primary = FALSE) {
    tagList(
      tags$button(type = "button", class = if (primary) "btn btn-primary sf-primary" else "btn btn-outline sf-secondary", disabled = NA,
        shiny::icon("download"), " ", label),
      tags$p(class = "hint", hint)
    )
  }

  # The .sframe text Download .sframe writes, worked out before the button
  # shows, so the download always holds a file. A draft is written with no
  # load record. A locked questionnaire with a change that is not recorded
  # is written only as a new questionnaire, when that box is ticked.
  sframe_download <- reactive({
    draft <- draft_result()
    if (!isTRUE(draft$valid)) {
      return(list(text = NULL, problem = "Open or build a valid questionnaire before downloading the .sframe file."))
    }
    ins <- sframe_studio_writable(draft$instrument, studio_locked())
    as_new <- !is.null(draft$revision_problem) && isTRUE(input$export_as_new)
    if (!is.null(draft$revision_problem) && !as_new) {
      return(list(text = NULL, problem = draft$revision_problem, instrument = ins))
    }
    if (as_new) {
      ins$amendments <- list()
      ins$seal <- NULL
      attr(ins, "sframe_origin") <- NULL
    }
    tmp <- tempfile(fileext = ".sframe")
    on.exit(unlink(tmp), add = TRUE)
    tryCatch({
      suppressMessages(write_sframe(ins, tmp, overwrite = TRUE))
      list(text = readLines(tmp, warn = FALSE, encoding = "UTF-8"), problem = NULL,
           instrument = ins)
    }, error = function(e) list(text = NULL, problem = conditionMessage(e), instrument = ins))
  })
  studio_sframe_download_handler <- function() {
    downloadHandler(
      filename = function() {
        offset <- suppressWarnings(as.numeric(input$sf_tz_offset %||% 0))
        sframe_studio_copy_filename(sframe_download()$instrument, sub(" .*$", "", studio_plan_state()$id),
                                    format(Sys.time() - offset * 60, "%Y-%m-%d_%H%M%S", tz = "UTC"))
      },
      content = function(file) {
        out <- sframe_download()
        if (is.null(out$text)) {
          showNotification(out$problem %||% "The .sframe could not be written.", type = "error")
          writeLines(character(0), file)
          return(invisible(NULL))
        }
        writeLines(out$text, file, useBytes = TRUE)
        # The downloaded file holds the open questionnaire, so its changes
        # are written.
        rv$written <- unique(c(rv$written, sframe_studio_written_hashes(rv$instrument)))
        rv$session_only <- FALSE
        if (is.null(rv$demo)) {
          work <- rv$work
          work$file_at <- studio_now()
          rv$work <- work
        }
      },
      contentType = "application/json"
    )
  }

  output$export_sframe_ui <- renderUI({
    dl <- sframe_download()
    if (isTRUE(draft_result()$valid) && !is.null(draft_result()$revision_problem)) {
      # An edited file needs its change disclosed on the Amendments screen, or
      # an explicit decision to save it as a new instrument.
      tagList(
        tags$p(class = "hint", draft_result()$revision_problem),
        checkboxInput("export_as_new",
          "Save as a new questionnaire, without the previous amendment log",
          value = isTRUE(isolate(input$export_as_new))),
        if (!is.null(dl$text))
          downloadButton("download_sframe_btn", "Download a copy", class = "btn-outline sf-secondary")
        else
          export_disabled_btn("Download a copy", "Tick the box above to download it as a new questionnaire.")
      )
    } else if (!is.null(dl$text)) {
      downloadButton("download_sframe_btn", "Download a copy", class = "btn-outline sf-secondary")
    } else if (isTRUE(draft_result()$valid)) {
      export_disabled_btn("Download a copy", dl$problem)
    } else {
      export_disabled_btn(
        "Download a copy",
        "Open or build a valid questionnaire before downloading the .sframe file.")
    }
  })

  output$export_report_ui <- renderUI({
    # A PDF in the browser is printed by the browser from a print view, so
    # there the buttons build that view and a dialog opens it.
    print_view <- studio_print_view_on()
    if (!is.null(rv$instrument) && is.null(rv$responses)) {
      # With no responses, render_report() writes the pre-analysis plan, the
      # document a student submits to OSF, Zenodo or an ethics committee, so
      # the button says so.
      tagList(
        if (print_view)
          studio_plan_print_button("Export pre-analysis plan", class = "btn-primary sf-primary")
        else
          downloadButton("download_report_btn", "Export pre-analysis plan", class = "btn-primary sf-primary"),
        tags$p(class = "hint",
          "No responses are loaded, so this writes your pre-analysis plan, ready to submit to OSF, Zenodo or an ethics committee."),
        if (!isTRUE(studio_locked())) tags$p(class = "hint", id = "plan_draft_note",
          "This survey is a draft, so the plan is marked Draft and you can keep editing. Seal the survey on Host to fix it."))
    } else if (!is.null(rv$instrument) && print_view) {
      tagList(
        actionButton("rpt_print_report", "Export report", icon = shiny::icon("print"),
                     class = "btn-primary sf-primary"),
        studio_plan_print_button("Export pre-analysis plan", class = "btn-outline sf-secondary"))
    } else if (!is.null(rv$instrument)) {
      # The plan stays 1 click away once responses are loaded: a study that
      # has collected data may still need it, for a registration or an
      # ethics committee.
      tagList(
        downloadButton("download_report_btn", "Export report", class = "btn-primary sf-primary"),
        downloadButton("download_plan_btn", "Export pre-analysis plan", class = "btn-outline sf-secondary"))
    } else {
      export_disabled_btn(
        "Export report",
        "Open or build a valid questionnaire before generating the report.", primary = TRUE)
    }
  })

  output$design_dl_ui <- renderUI({
    if (is.null(sframe_download()$text)) return(NULL)
    downloadButton("design_sframe_dl",
                   tagList(tags$span(class = "dl-long", "Download a copy"),
                           tags$span(class = "dl-short", "Download")),
                   class = "btn sf-secondary", `aria-label` = "Download a copy (.sframe)",
                   title = "Download the questionnaire as a .sframe file")
  })
  output$download_sframe_btn <- studio_sframe_download_handler()
  output$design_sframe_dl <- studio_sframe_download_handler()
  output$head_sframe_dl <- studio_sframe_download_handler()
  output$seal_sframe_dl <- studio_sframe_download_handler()
  outputOptions(output, "design_sframe_dl", suspendWhenHidden = FALSE)

  output$export_source_ui <- renderUI({
    if (!is.null(rv$instrument)) {
      downloadButton("download_source_btn", "Download source (.zip)", class = "btn-outline sf-secondary")
    } else {
      export_disabled_btn("Download source (.zip)",
        "Open or build a valid questionnaire before writing the source.")
    }
  })

  output$export_registration_ui <- renderUI({
    if (!is.null(rv$instrument)) {
      downloadButton("download_registration_btn", "Download answers", class = "btn-outline sf-secondary")
    } else {
      export_disabled_btn("Download answers",
        "Open or build a valid questionnaire before writing the registration answers.")
    }
  })

  # Word when Quarto is found, else a web page, which needs nothing.
  registration_format <- function() if (isTRUE(sframe_studio_quarto_note()$ok)) "docx" else "html"
  output$download_registration_btn <- downloadHandler(
    filename = function() paste0(
      gsub("[^a-zA-Z0-9]", "_", (rv$instrument$meta$title %||% "survey")), "_",
      input$reg_registry %||% "osf", "_registration.", registration_format()),
    content = function(file) {
      tryCatch({
        tmp <- tempfile(fileext = paste0(".", registration_format()))
        sframe_registration_answers(rv$instrument, input$reg_registry %||% "osf",
                                    output_file = tmp, format = registration_format())
        file.copy(tmp, file, overwrite = TRUE)
      }, error = function(e) {
        showNotification(paste("Registration answers error:", conditionMessage(e)), type = "error")
      })
    }
  )

  # The .qmd folder from render_report(format = "qmd"), zipped with the
  # folder at its root, so it unpacks as 1 folder for RStudio or Positron.
  output$download_source_btn <- downloadHandler(
    filename = function() paste0(
      gsub("[^a-zA-Z0-9]", "_", (rv$instrument$meta$title %||% "survey")), "_report_source.zip"),
    content = function(file) {
      # The finished report is rendered too, which can take a minute.
      showNotification("Building the source folder and the finished report. This can take a minute.",
                       id = "src_busy", duration = NULL, type = "message")
      on.exit(removeNotification("src_busy"), add = TRUE)
      tryCatch({
        dir <- file.path(tempfile("src-"), "report_source")
        dir.create(dirname(dir))
        studio_excl(do.call(render_report, c(studio_report_args(), list(format = "qmd", output_file = dir))))
        # The finished report beside the folder, in the format chosen on
        # Export report, so the zip holds what the source renders to.
        fmt <- studio_report_format()
        finished <- paste0(if (is.null(rv$responses)) "pre_analysis_plan." else "report.", fmt)
        made <- tryCatch({
          studio_excl(do.call(render_report, c(studio_report_args(),
                                   list(format = fmt, output_file = file.path(dirname(dir), finished)))))
          file.exists(file.path(dirname(dir), finished))
        }, error = function(e) FALSE)
        old <- setwd(dirname(dir))
        on.exit(setwd(old), add = TRUE)
        utils::zip(file, c(basename(dir), if (isTRUE(made)) finished), flags = "-r9Xq")
      }, error = function(e) {
        showNotification(paste("Source error:", conditionMessage(e)), type = "error")
      })
    }
  )

  # The Interpretations card is a JASP/JAMOVI-style output canvas: every
  # research question is one self-contained block in reading order (badges,
  # the APA line, the numbers table, the chart), the planned decision rule
  # sits directly above the box where you write the interpretation that
  # answers it, and a "Copy result" button gets one output out without
  # generating a whole report. This is the single place to read a result and
  # write about it, rather than switching between the Run stage (which has
  # the chart but no writing box) and a text-only interpretation list.
  # "Not written yet", or "Written · 2 sentences", as the Interpret card
  # shows it; the page's script keeps it current as the user types.
  studio_interp_status <- function(text) {
    text <- trimws(text %||% "")
    if (!nzchar(text)) return("Not written yet")
    ends <- gregexpr("[.!?](\\s|$)", text)[[1]]
    n <- max(1L, sum(ends > 0))
    paste0("Written \u00b7 ", n, if (n == 1) " sentence" else " sentences")
  }
  # A result's table and chart, folded under the interpretation box's
  # heading, so 36 research questions still read as a list.
  studio_interp_more <- function(i, result, label = sprintf("RQ %d", i)) {
    block_id <- result$block_id %||% ""
    tags$details(class = "result-canvas-block sf-interp-more", `data-rq` = block_id,
      tags$summary("Table and chart"),
      tags$div(
        tags$span(class = "vbadge", sframe_method_words(result$method %||% result$test %||% "")),
        if (!is.null(result$effect_label)) {
          tags$span(class = "vbadge", paste(result$effect_label, "effect"))
        }
      ),
      studio_result_tables(result, paste(label, "result table")),
      if (!is.null(result$syntax)) tags$pre(class = "sf-code", result$syntax),
      studio_chart_slot(i, result),
      studio_copy_result_btn())
  }

  output$export_interpretations_ui <- renderUI({
    req(rv$instrument)
    plan <- rv$instrument$analysis_plan %||% list()
    if (length(plan) == 0) {
      return(tags$p(class = "hint",
        "Declare the analyses in Plan to add interpretations."))
    }
    if (is.null(rv$responses)) {
      return(studio_next_stage(paste(
        "Interpret needs response data. Each result shows here once responses",
        "are loaded, with a box to write what it means. Collect them, or upload",
        "a file of responses."), c("collect", "responses"), primary = "collect"))
    }
    # The interpretations kept on this computer fill the boxes not typed in
    # yet this session.
    saved <- interp_saved_r()
    key <- interp_key_r()
    # Each block is named as the plan, the registration answers and the
    # report name it: RQ n or Check n, never its internal id.
    labels <- sframe_plan_labels(plan)
    fields <- lapply(seq_along(plan), function(i) {
      block <- plan[[i]]
      block_id <- block$id %||% ""
      label <- labels[[i]]
      fld <- studio_interp_input_id(i, block_id, key)
      # Each research question shows its result and, side by side, the
      # interpretation box and how the report reads it. The result fills in
      # by its own output as its research question finishes.
      typed <- shiny::isolate(input[[fld]])
      written <- typed %||% saved[[block_id]] %||% ""
      tags$div(class = "card sf-interp-card", `data-rq` = block_id,
        tags$div(class = "sf-interp-head",
          tags$span(class = "sf-interp-q",
            tags$span(class = "card-title", label),
            tags$span(class = "sf-interp-text", sframe_plan_question(block$research_question, label))),
          uiOutput(paste0("sf_interp_result_", i)),
          if (nzchar(block$decision_rule %||% "")) {
            tags$p(class = "hint", paste("Planned decision rule:", block$decision_rule))
          }),
        uiOutput(paste0("sf_interp_more_", i)),
        tags$div(class = "sf-interp-foot",
          tags$label(class = "vmeta-lbl", `for` = fld, "Interpretation"),
          tags$span(class = "sf-interp-status", `data-written` = tolower(nzchar(trimws(written))),
                    studio_interp_status(written))),
        # The text on the left and how the report prints it on the right,
        # stacked on a narrow screen.
        tags$div(class = "sf-interp-write",
          htmltools::tagQuery(sframe_studio_cite_field(textAreaInput(fld, NULL,
            value = written,
            rows = 6, width = "100%",
            placeholder = "State what this result means for the research question."), sprintf("Interpretation of %s", label)))$
            find("textarea")$addAttrs(`data-preview-label` = "How it reads in the report")$allTags())
      )
    })
    tagList(
      tags$p(class = "hint",
        "Read each result and write what it means. The box beside or below it shows how the report reads it. Open Table and chart for the numbers behind it. The report prints your interpretation after the result. It goes into the report only, never into the questionnaire file."),
      tags$p(class = "hint sf-interp-saved",
        "Saved as you type, on this computer, and filled in again when this questionnaire opens. ",
        actionLink("interp_clear", "Clear saved interpretations")),
      uiOutput("sf_plan_progress_report"), do.call(tagList, fields))
  })

  # Collect the non-empty Export-screen interpretation fields as the named
  # list render_report() expects, keyed by plan block id.
  studio_collect_interpretations <- function() {
    out <- studio_interp_current()
    if (length(out) > 0) out else NULL
  }

  # Each research question's interpretation: the box's text, or the saved
  # text for a box not shown yet (the Interpret tab never opened).
  interp_saved_r <- reactive(sframe_interp_store_read(rv$instrument))
  interp_key_r <- reactive(substr(sframe_interp_store_key(rv$instrument), 1L, 8L))
  studio_interp_current <- function() {
    plan <- rv$instrument$analysis_plan %||% list()
    saved <- interp_saved_r()
    out <- list()
    for (i in seq_along(plan)) {
      block_id <- plan[[i]]$id %||% ""
      if (!nzchar(block_id)) next
      typed <- input[[studio_interp_input_id(i, block_id, interp_key_r())]]
      text <- trim_or_null(if (is.null(typed)) saved[[block_id]] else typed)
      if (!is.null(text)) out[[block_id]] <- text
    }
    out
  }
  # Saved as the user types, once the boxes are on the page for this
  # questionnaire.
  interp_to_save <- debounce(reactive({
    plan <- rv$instrument$analysis_plan %||% list()
    shown <- any(vapply(seq_along(plan), function(i)
      !is.null(input[[studio_interp_input_id(i, plan[[i]]$id %||% "", interp_key_r())]]), logical(1)))
    list(shown = shown, interp = studio_interp_current())
  }), 800)
  observe({
    x <- interp_to_save()
    if (!isTRUE(x$shown) || is.null(shiny::isolate(rv$instrument))) return()
    shiny::isolate({
      # With the store switched off nothing is kept, by the user's choice.
      ok <- sframe_interp_store_write(rv$instrument, x$interp) || is.null(sframe_interp_store_dir())
      plan <- rv$instrument$analysis_plan %||% list()
      text <- lapply(plan, function(b) trimws(x$interp[[b$id %||% ""]] %||% ""))
      names(text) <- vapply(seq_along(plan), function(i)
        studio_interp_input_id(i, plan[[i]]$id %||% "", interp_key_r()), character(1))
      session$sendCustomMessage("studio-interp-kept", list(ok = isTRUE(ok), text = text))
    })
  })
  observeEvent(input$interp_clear, {
    showModal(modalDialog(
      title = "Clear the saved interpretations?",
      "This empties every interpretation of this questionnaire, here and on this computer. It cannot be undone.",
      footer = tagList(modalButton("Keep them"),
                       actionButton("interp_clear_ok", "Clear interpretations", class = "btn-danger"))))
  })
  observeEvent(input$interp_clear_ok, {
    removeModal()
    plan <- rv$instrument$analysis_plan %||% list()
    for (i in seq_along(plan))
      updateTextAreaInput(session, studio_interp_input_id(i, plan[[i]]$id %||% "", interp_key_r()), value = "")
    sframe_interp_store_write(rv$instrument, list())
    showNotification("The saved interpretations are cleared.", type = "message")
  })

  # Configure shows the instrument's own title and authors, set in Survey
  # settings, so the user sees what the report will print. Changing a field
  # overrides it for the report only; left as filled, the instrument's own
  # are used, which keeps each author's ORCID iD and affiliation and lets
  # the plan keep its "Pre-analysis plan:" title.
  studio_meta_title <- function() as.character(rv$instrument$meta$title %||% "")[1]
  studio_meta_authors <- function() {
    paste(vapply(sframe_author_list(rv$instrument$meta$authors),
                 function(a) as.character(a$name %||% "")[1], character(1)), collapse = ", ")
  }
  rpt_meta_shown <- reactiveValues(title = NULL, authors = NULL, study = NULL)
  observeEvent(rv$instrument, {
    t <- studio_meta_title(); a <- studio_meta_authors()
    # Another study starts from its own title and authors. The creation time
    # names a study, since its title can be edited.
    study <- as.character(rv$instrument$meta$created_at %||% t)[1]
    if (!is.null(rpt_meta_shown$study) && !identical(study, rpt_meta_shown$study)) {
      rpt_meta_shown$title <- rpt_meta_shown$authors <- NULL
    }
    rpt_meta_shown$study <- study
    # A field the user has not changed follows the instrument.
    if (is.null(rpt_meta_shown$title) || identical(input$rpt_title %||% "", rpt_meta_shown$title %||% "") ||
        !nzchar(input$rpt_title %||% "")) updateTextInput(session, "rpt_title", value = t)
    if (is.null(rpt_meta_shown$authors) || identical(input$rpt_authors %||% "", rpt_meta_shown$authors %||% "") ||
        !nzchar(input$rpt_authors %||% "")) updateTextInput(session, "rpt_authors", value = a)
    rpt_meta_shown$title <- t
    rpt_meta_shown$authors <- a
  }, ignoreNULL = TRUE)

  studio_report_title <- function() {
    t <- trim_or_null(input$rpt_title)
    if (is.null(t) || identical(t, studio_meta_title())) NULL else t
  }

  studio_report_authors <- function() {
    if (identical(trimws(input$rpt_authors %||% ""), studio_meta_authors())) return(NULL)
    a <- trimws(strsplit(input$rpt_authors %||% "", ",", fixed = TRUE)[[1]])
    a <- a[nzchar(a)]
    if (length(a) > 0) a else NULL
  }

  # Only the figure settings given, so an empty field keeps the engine's own.
  studio_report_figures <- function() {
    f <- list(width = input$rpt_fig_width, height = input$rpt_fig_height,
              dpi = input$rpt_fig_dpi)
    f <- Filter(function(v) is.numeric(v) && length(v) == 1 && !is.na(v) && v > 0, f)
    if ((input$rpt_fig_format %||% "default") %in% c("png", "svg")) f$format <- input$rpt_fig_format
    if (length(f) > 0) f else NULL
  }

  # The format the report is written in: a PDF choice writes HTML in the
  # browser, where PDF cannot be made, and the Export buttons build a print
  # view the browser saves as PDF.
  studio_report_format <- function() sframe_studio_report_format(input$rpt_format)
  studio_print_view_on <- function() sframe_in_webr() && identical(input$rpt_format, "pdf")
  output$rpt_pdf_note <- renderUI({
    note <- sframe_studio_pdf_note(input$rpt_format)
    if (is.null(note)) return(NULL)
    tags$div(class = "sf-pdf-note plan-msg",
      tags$p(note[1]),
      tags$ol(lapply(note[-1], tags$li)))
  })
  studio_plan_print_button <- function(label, class) {
    actionButton("rpt_print_plan", label, icon = shiny::icon("print"), class = class)
  }
  # Builds the report or the plan as a print view, sends it to the page and
  # opens the dialog whose link opens it in a new tab. TRUE when it was sent.
  studio_send_print_view <- function(plan_only) {
    tmp <- tempfile(fileext = ".html")
    on.exit(unlink(c(tmp, unlist(sframe_record_paths(tmp))), force = TRUE), add = TRUE)
    args <- studio_report_args()
    if (plan_only) args$data <- NULL
    # In the browser the build can take a minute, so a progress note shows
    # it is under way and the button is not pressed twice.
    made <- shiny::withProgress(message = "Building the print view", value = 0.3, tryCatch({
      studio_excl(do.call(render_report, c(args, list(format = "html", output_file = tmp))))
      TRUE
    }, error = function(e) {
      showNotification(paste(if (plan_only) "Plan error:" else "Report error:", conditionMessage(e)),
                       type = "error")
      FALSE
    }))
    if (!isTRUE(made)) return(FALSE)
    session$sendCustomMessage("sf-print-view", list(
      html = sframe_report_print_view(readLines(tmp, warn = FALSE, encoding = "UTF-8"))))
    showModal(modalDialog(
      title = "The print view is ready",
      tags$p(sframe_studio_print_ready()),
      footer = tagList(
        modalButton("Close"),
        tags$a(class = "btn btn-primary sf-primary sf-print-open", href = "#", target = "_blank",
               rel = "noopener", "Open print view"))))
    TRUE
  }
  observeEvent(input$rpt_print_report, studio_send_print_view(is.null(rv$responses)))
  observeEvent(input$rpt_print_plan, studio_send_print_view(TRUE))

  # Which engine will write the report, and what the built-in one cannot do.
  output$export_engine_note <- renderUI({
    note <- sframe_studio_quarto_note()
    tags$p(id = "quarto_status", class = paste("plan-msg", if (note$ok) "ok"), note$text)
  })

  # The Export report pane is hidden until it is opened, and its link must
  # be ready before, as a hidden output is otherwise not drawn.
  for (o in c("export_report_ui", "export_engine_note", "export_source_ui", "export_registration_ui"))
    outputOptions(output, o, suspendWhenHidden = FALSE)
  # Which sections have nothing to show, and why, so their switches say so.
  observe({
    session$sendCustomMessage("studio-rpt-sections",
      as.list(sframe_studio_report_section_reasons(rv$instrument, rv$responses)))
  })
  # Preview: an HTML render into a folder Shiny serves, shown in a frame.
  # The options it was built with are kept, so the pane says when one has
  # changed since.
  preview_dir <- tempfile("sf-preview-")
  dir.create(preview_dir)
  shiny::addResourcePath("sf-preview", preview_dir)
  preview_state <- reactiveValues(file = NULL, key = NULL, error = NULL)
  studio_preview_key <- function() {
    a <- studio_report_args()
    a$instrument <- if (is.null(a$instrument)) "" else sframe_hash_value(a$instrument)
    a$data <- if (is.null(a$data)) "" else sframe_sha256_text(paste(utils::capture.output(utils::write.csv(a$data)), collapse = "\n"))
    paste(deparse(a), collapse = "\n")
  }
  observeEvent(input$rpt_preview_btn, {
    req(rv$instrument)
    name <- sprintf("preview-%s.html", format(Sys.time(), "%H%M%OS3"))
    out <- file.path(preview_dir, gsub("[^A-Za-z0-9.-]", "", name))
    key <- studio_preview_key()
    res <- shiny::withProgress(message = "Building the preview", value = 0.3, tryCatch({
      studio_excl(do.call(render_report, c(studio_report_args(), list(format = "html", output_file = out))))
      NULL
    }, error = function(e) conditionMessage(e)))
    if (is.null(res) && file.exists(out)) {
      old <- preview_state$file
      if (!is.null(old)) unlink(file.path(preview_dir, old))
      preview_state$file <- basename(out)
      preview_state$key <- key
      preview_state$error <- NULL
    } else {
      preview_state$error <- res %||% "The preview could not be built."
    }
  })
  output$rpt_preview_status <- renderUI({
    if (!is.null(preview_state$error)) {
      return(tags$span(class = "plan-msg", paste("The preview could not be built:", preview_state$error)))
    }
    if (is.null(preview_state$file)) return(tags$span(class = "hint", "No preview yet."))
    if (!identical(preview_state$key, studio_preview_key())) {
      return(tags$span(class = "plan-msg", id = "rpt_preview_stale",
                       "An option or the data has changed since this preview. Build it again to see the change."))
    }
    tags$span(class = "plan-msg ok", "Up to date with the options on Configure.")
  })
  output$rpt_preview_frame <- renderUI({
    req(preview_state$file)
    tags$iframe(id = "rpt_preview_iframe", src = paste0("sf-preview/", preview_state$file),
                title = "Report preview", class = "rpt-preview")
  })
  # The Sections choice. Standard and Full tick their boxes; a box ticked by
  # hand moves the choice to whichever preset it now matches, else Custom.
  studio_section_boxes <- c(study = "rpt_study", quality = "rpt_quality", missing = "rpt_missing",
                            descriptives = "rpt_descriptives", distributions = "rpt_distributions",
                            reliability = "rpt_reliability", analysis = "rpt_analysis",
                            references = "rpt_references", codebook = "rpt_codebook",
                            models = "rpt_models", provenance = "rpt_provenance",
                            reproducibility = "rpt_reproducibility")
  observeEvent(input$rpt_preset, {
    if (identical(input$rpt_preset, "custom")) return()
    preset <- sframe_report_section_defaults(input$rpt_preset)
    for (k in names(studio_section_boxes))
      updateCheckboxInput(session, studio_section_boxes[[k]], value = preset[[k]])
  }, ignoreInit = TRUE)
  observe({
    ticked <- vapply(studio_section_boxes, function(id) isTRUE(input[[id]]), logical(1))
    matches <- function(p) identical(unname(ticked), unname(sframe_report_section_defaults(p)[names(studio_section_boxes)]))
    now <- if (matches("standard")) "standard" else if (matches("full")) "full" else "custom"
    if (!identical(isolate(input$rpt_preset), now))
      updateRadioButtons(session, "rpt_preset", selected = now)
  })
  # The options on Configure, shared by the finished report and the source.
  studio_report_args <- function() list(
    instrument = rv$instrument,
    data = rv$responses,
    open = FALSE,
    include_codebook = isTRUE(input$rpt_codebook),
    include_quality = isTRUE(input$rpt_quality),
    include_missing = isTRUE(input$rpt_missing),
    include_descriptives = isTRUE(input$rpt_descriptives),
    include_reliability = isTRUE(input$rpt_reliability),
    include_analysis = isTRUE(input$rpt_analysis),
    include_models = isTRUE(input$rpt_models),
    include_study = !isFALSE(input$rpt_study),
    include_distributions = isTRUE(input$rpt_distributions),
    include_references = !isFALSE(input$rpt_references),
    include_provenance = isTRUE(input$rpt_provenance),
    include_reproducibility = isTRUE(input$rpt_reproducibility),
    # Full prints the whole Descriptives table; Standard and Custom leave out
    # what a research question in Results reports.
    sections = if (identical(input$rpt_preset, "full")) "full" else "standard",
    plot_palette = input$rpt_palette %||% "web",
    interpretations = studio_collect_interpretations(),
    show_code = !isFALSE(input$rpt_show_code),
    title = studio_report_title(),
    authors = studio_report_authors(),
    csl = sframe_studio_csl(input$rpt_style, input$rpt_csl),
    figures = studio_report_figures() %||% getOption("surveyframe.figures"),
    plan_receipt = rv$plan_receipt
  )

  output$download_report_btn <- downloadHandler(
    filename = function() {
      paste0(
        gsub("[^a-zA-Z0-9]", "_", (rv$instrument$meta$title %||% "survey")),
        if (is.null(rv$responses)) "_pre_analysis_plan." else "_report.",
        studio_report_format()
      )
    },
    content = function(file) {
      plan_only <- is.null(rv$responses)
      # The file arrives only when the build ends, so a progress note shows
      # the export is under way.
      shiny::withProgress(message = if (plan_only) "Building the plan" else "Building the report",
                          value = 0.3, tryCatch({
        studio_excl(do.call(render_report, c(studio_report_args(), list(format = studio_report_format(), output_file = file))))
      }, error = function(e) {
        showNotification(paste("Report error:", conditionMessage(e)), type = "error")
      }))
    }
  )
  # The pre-analysis plan with responses loaded: the same render without them.
  # What a preregistration asks for that the plan does not state yet. The
  # plan document prints only what was planned, so the list lives here.
  output$plan_todo_ui <- renderUI({
    req(rv$instrument)
    todo <- sframe_plan_todo(rv$instrument)
    if (!length(todo)) {
      return(tags$p(class = "hint", id = "plan_todo_none", paste(
        "The plan fills every preregistration field surveyframe tracks.",
        "A registry may ask for more, so read the registration answers below before you submit.")))
    }
    tagList(
      tags$p(class = "hint", paste0(
        "A preregistration also asks for ", length(todo), " thing", if (length(todo) > 1) "s",
        " the plan does not state yet. Add them on Design, in Survey settings under Study, ",
        "and a decision rule in each research question's Plan dialog.")),
      tags$ul(class = "plan-todo", lapply(todo, tags$li)))
  })

  output$download_plan_btn <- downloadHandler(
    filename = function() paste0(gsub("[^a-zA-Z0-9]", "_", (rv$instrument$meta$title %||% "survey")),
                                 "_pre_analysis_plan.", studio_report_format()),
    content = function(file) {
      tryCatch({
        args <- studio_report_args()
        args$data <- NULL
        studio_excl(do.call(render_report, c(args, list(format = studio_report_format(), output_file = file))))
      }, error = function(e) {
        showNotification(paste("Plan error:", conditionMessage(e)), type = "error")
      })
    }
  )
  outputOptions(output, "download_report_btn", suspendWhenHidden = FALSE)
  outputOptions(output, "download_plan_btn", suspendWhenHidden = FALSE)
  outputOptions(output, "download_source_btn", suspendWhenHidden = FALSE)
  outputOptions(output, "download_registration_btn", suspendWhenHidden = FALSE)
}

shinyApp(ui = ui, server = server)
