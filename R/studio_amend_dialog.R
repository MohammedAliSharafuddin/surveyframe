# R/studio_amend_dialog.R
#
# SurveyStudio's 1 amendment dialog. Every
# change Studio records as an amendment opens it: a save from Design on an
# instrument with a history, a revised file imported on the Amendments
# screen, and later the Drop from scale, Put back, Quality and Responses and
# plan-change starts. Before anything is applied it shows what the change
# touches, from sframe_amendment_preview(), and the version suggested, from
# sframe_suggest_version(). Its verbs are "Record amendment" and "Cancel",
# with "Save as a new questionnaire" where the start allows it. No screen
# applies a change itself: they all call open() and get the amended
# instrument back.

sframe_studio_reason_choices <- stats::setNames(names(sframe_amendment_reason_labels),
                                                 unname(sframe_amendment_reason_labels))

# A dialog button. Each click sends 1 event input, `action`, naming the
# button. An actionButton would not do: the dialog is drawn again for each
# opening, each new button counts from 0, and a click that repeats a count
# the server already saw does not reach the observer.
sframe_studio_amend_button <- function(ns, what, label, class) {
  shiny::tags$button(id = ns(what), type = "button", class = paste("btn", class),
    onclick = sprintf(paste0("Shiny.setInputValue('%s', {what: '%s', at: Date.now()}, ",
                             "{priority: 'event'})"), ns("action"), what),
    label)
}

# What the change touches, as plain lines for the dialog.
sframe_studio_amend_summary <- function(preview) {
  lines <- character(0)
  if (!isTRUE(preview$changed)) {
    # A change to the data, from Quality or Responses: a note, not a warning.
    return(paste("The questionnaire itself stays as it is.",
                 "Recording this adds an entry to the amendment log and sets the new version,",
                 "which is how a change to the data is recorded."))
  }
  lines <- c(lines, paste0("Changed: ",
                           sframe_amendment_changed_label(preview$changed_fields, capital = FALSE), "."))
  if (length(preview$scales)) {
    lines <- c(lines, paste0("Scales whose scoring changes: ",
                             paste(preview$scales, collapse = ", "), "."))
  }
  if (length(preview$models)) {
    lines <- c(lines, paste0("Models: ", paste(sprintf("%s (%s)", preview$models,
      unlist(preview$model_detail[preview$models])), collapse = ", "), "."))
  }
  if (length(preview$plan_blocks)) {
    lines <- c(lines, paste0("Research questions: ", paste(sprintf("%s (%s)", preview$plan_blocks,
      unlist(preview$plan_detail[preview$plan_blocks])), collapse = ", "), "."))
  }
  if (isTRUE(preview$design_forced)) {
    lines <- c(lines, paste0("This changes ", paste(preview$design_changes, collapse = " and "),
      ", so it is a design amendment and needs a deviation report."))
  }
  lines
}

# What removing a response, or putting it back, does, for the dialog's note.
# The plan records it on its data quality question, which the dialog's own
# summary would list as a changed research question.
sframe_studio_removal_summary <- function(id, restore = FALSE) {
  c(if (restore) {
      paste0("Respondent ", id, " comes back into every analysis: Quality, Reliability ",
             "and validity, Analyse and Report.")
    } else {
      paste0("Respondent ", id, " is left out of every analysis: Quality, Reliability ",
             "and validity, Analyse and Report.")
    },
    "The response file is not changed.",
    paste0("Recording this adds an entry to the amendment log that names the respondent and ",
           "the reason, and sets the new version."))
}

# A long text field that takes the shared format toolbar and citation
# picker in Studio: its textarea carries data-cite, the field's name.
sframe_studio_cite_field <- function(tag, label) {
  htmltools::tagQuery(tag)$find("textarea")$addAttrs(`data-cite` = label)$allTags()
}

# The dialog itself. `defaults` may hold reason_code, reason_text and
# deviation_report, which a start fills in (Drop from scale fills the reason
# from sframe_item_flags()), summary, lines that replace the summary of what
# the change touches, and must_name, a text the reason has to keep (Remove a
# response names the respondent).
sframe_studio_amend_modal <- function(ns, preview, start_label, defaults = list(),
                                      allow_new = FALSE) {
  code <- defaults$reason_code %||% "instrument_revision"
  tier <- if (isTRUE(preview$design_forced)) "design" else
    if (isTRUE(preview$wording_only) && identical(code, "instrument_revision")) "pipeline" else
    sframe_amendment_default_tier(code)
  tiers <- c("Correction: data or wording" = "pipeline",
             "Design amendment: what is measured or analysed" = "design")
  if (isTRUE(preview$design_forced)) tiers <- tiers[tiers == "design"]
  sug <- preview$suggest[[tier]]
  why <- vapply(c("design", "pipeline"), function(t) {
    s <- preview$suggest[[t]]
    if (is.null(s$version)) s$reason else sprintf("Suggested version %s, for %s. %s", s$version,
      if (t == "design") "a design amendment" else "a correction", s$reason)
  }, character(1))
  shiny::modalDialog(
    title = "Record an amendment",
    size = "l",
    easyClose = FALSE,
    shiny::tags$p(class = "hint", start_label),
    shiny::tags$div(class = if (isTRUE(preview$changed) && is.null(defaults$summary)) "plan-msg"
                            else "plan-msg neutral",
                    id = ns("summary"),
                    lapply(defaults$summary %||% sframe_studio_amend_summary(preview), shiny::tags$div)),
    shiny::selectInput(ns("reason_code"), "Why was this change made?", choices = sframe_studio_reason_choices,
                       selected = code),
    shiny::textAreaInput(ns("reason_text"), "What changed and why", rows = 3, width = "100%",
                         value = defaults$reason_text %||% "",
                         placeholder = "Required."),
    shiny::selectInput(ns("tier"), "Type of change", choices = tiers, selected = tier),
    shiny::tags$p(class = "hint", "A correction fixes data or wording. A design amendment changes what is measured or analysed, and needs a deviation report."),
    shiny::conditionalPanel(
      condition = "input.tier == 'design'", ns = ns,
      sframe_studio_cite_field(shiny::textAreaInput(ns("deviation_report"), "Deviation report", rows = 3, width = "100%",
        value = defaults$deviation_report %||% "",
        placeholder = "What changed in the research question, method or model, and why."), "Deviation report")),
    shiny::fluidRow(
      shiny::column(6, shiny::textInput(ns("author"), "Author (optional)")),
      shiny::column(6, shiny::textInput(ns("signoff"), "Second reviewer's name, as sign-off (optional)"))
    ),
    shiny::textInput(ns("version"), "Version after the amendment",
                     value = sug$version %||% (preview$version %||% "")),
    shiny::tags$p(class = "hint", id = ns("version_why"),
                  paste0("Currently ", preview$version %||% "", ". ",
                         paste(why, collapse = " "))),
    footer = shiny::tagList(
      sframe_studio_amend_button(ns, "cancel", "Cancel", "btn-default"),
      if (isTRUE(allow_new)) sframe_studio_amend_button(ns, "as_new", "Save as a new questionnaire", "btn-default"),
      sframe_studio_amend_button(ns, "record", "Record amendment", "btn-primary")
    )
  )
}

# What the builder's own amendment dialog needs to ask the same question,
# for a save made from the builder in its own tab: the summary Studio's
# dialog shows, the versions it suggests and what it fills in. Every field
# is plain text or a list of it, so the message carries no R value.
sframe_studio_amend_info <- function(preview, start_label, defaults = list(),
                                     allow_new = FALSE, error = NULL) {
  sug <- function(t) {
    s <- preview$suggest[[t]]
    list(version = s$version %||% "", reason = s$reason %||% "")
  }
  list(
    lead = start_label %||% "",
    summary = as.list(defaults$summary %||% sframe_studio_amend_summary(preview)),
    version = preview$version %||% "",
    changed_fields = as.list(preview$changed_fields %||% character(0)),
    design_changes = as.list(preview$design_changes %||% character(0)),
    design_forced = isTRUE(preview$design_forced),
    wording_only = isTRUE(preview$wording_only),
    can_amend = TRUE,
    suggest_design = sug("design"),
    suggest_pipeline = sug("pipeline"),
    new_version = preview$suggest$design$version %||% "",
    defaults = list(reason_code = defaults$reason_code %||% "instrument_revision",
                    reason_text = defaults$reason_text %||% "",
                    deviation_report = defaults$deviation_report %||% ""),
    allow_new = isTRUE(allow_new),
    error = error %||% ""
  )
}

# What is wrong with a version typed in the dialog, or NULL. Studio takes
# numbers and dots, the form sframe_suggest_version() counts on, since the
# version names every downloaded copy. A study already on another scheme, such
# as "2026-spring", keeps it.
sframe_studio_version_problem <- function(version, current = NULL) {
  numbered <- function(v) grepl("^[0-9]+([.][0-9]+){0,2}$", v)
  current <- trimws(as.character(current %||% "")[1])
  if (!nzchar(version) || numbered(version)) return(NULL)
  if (!is.na(current) && nzchar(current) && !numbered(current)) return(NULL)
  "the version has to be a number such as 1.1.0."
}

# The module. open(before, after, start_label, on_apply, on_cancel, defaults,
# allow_new, ask_tab) shows the dialog. on_apply(instrument, how) receives the
# amended instrument, with how = "amendment", or the new instrument, with
# how = "new". With ask_tab = TRUE the dialog's question also goes to the
# builder in its own tab, as the message surveyframe-amend-needed, and
# answer(ans) applies the answer the builder sends back: a list with mode
# "amend" or "new" and the dialog's fields, or NULL for Cancel. answer()
# returns NULL once applied, or the message saying why nothing was recorded.
sframe_studio_amend_server <- function(id) {
  shiny::moduleServer(id, function(input, output, session) {
    pending <- NULL
    open <- function(before, after, start_label, on_apply, on_cancel = NULL,
                     defaults = list(), allow_new = FALSE, ask_tab = FALSE) {
      preview <- sframe_amendment_preview(before, after)
      pending <<- list(before = before, after = after, preview = preview,
                       on_apply = on_apply, on_cancel = on_cancel,
                       must_name = defaults$must_name, prefill = defaults$reason_text,
                       allow_new = allow_new, ask_tab = isTRUE(ask_tab),
                       start_label = start_label, defaults = defaults)
      shiny::showModal(sframe_studio_amend_modal(session$ns, preview, start_label,
                                                 defaults, allow_new))
      if (isTRUE(ask_tab)) ask_builder()
    }
    # The same question, for the builder in its own tab. Studio's page
    # passes it on only while that tab is open.
    ask_builder <- function(error = NULL) {
      p <- pending
      if (is.null(p) || !isTRUE(p$ask_tab)) return(invisible(NULL))
      session$sendCustomMessage("surveyframe-amend-needed",
        sframe_studio_amend_info(p$preview, p$start_label, p$defaults, p$allow_new, error))
    }
    # A field of the answer: from the builder's answer when there is one,
    # otherwise from the dialog's own input.
    field <- function(ans, name, input_name = name) {
      v <- if (is.null(ans)) input[[input_name]] else ans[[name]]
      if (is.null(v) || length(v) == 0) "" else as.character(v)[1]
    }
    refuse <- function(msg) {
      shiny::showNotification(msg, type = "error", duration = 10)
      msg
    }
    shiny::observeEvent(input$reason_code, {
      p <- pending
      if (is.null(p) || isTRUE(p$preview$design_forced)) return()
      t <- if (isTRUE(p$preview$wording_only) && identical(input$reason_code, "instrument_revision")) "pipeline" else
        sframe_amendment_default_tier(input$reason_code)
      shiny::updateSelectInput(session, "tier", selected = t)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$tier, {
      p <- pending
      if (is.null(p) || !input$tier %in% names(p$preview$suggest)) return()
      v <- p$preview$suggest[[input$tier]]$version
      if (!is.null(v)) shiny::updateTextInput(session, "version", value = v)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$action, {
      switch(input$action$what %||% "",
             cancel = do_cancel(), record = do_record(), as_new = do_as_new())
    })
    do_cancel <- function() {
      p <- pending
      pending <<- NULL
      shiny::removeModal()
      if (!is.null(p$on_cancel)) p$on_cancel()
    }
    do_record <- function(ans = NULL) {
      p <- pending
      if (is.null(p)) return(invisible(NULL))
      version <- trimws(field(ans, "version"))
      bad <- sframe_studio_version_problem(version, p$before$meta$version)
      if (!is.null(bad)) return(refuse(paste("Not recorded:", bad)))
      reason_text <- field(ans, "reason_text")
      if (!is.null(p$must_name) && !grepl(p$must_name, reason_text, fixed = TRUE)) {
        return(refuse(paste0("Not recorded: the reason has to name ", p$must_name, ".")))
      }
      if (!is.null(p$must_name) &&
          identical(trimws(reason_text), trimws(p$prefill %||% ""))) {
        return(refuse("Not recorded: say why, after the words filled in."))
      }
      err <- NULL
      amended <- tryCatch(suppressMessages(amend_sframe(
        p$before, p$after,
        reason_code = field(ans, "reason_code"),
        reason_text = reason_text,
        tier = if (isTRUE(p$preview$design_forced)) "design" else field(ans, "tier"),
        author = sframe_empty_to_null(trimws(field(ans, "author"))),
        deviation_report = sframe_empty_to_null(trimws(field(ans, "deviation_report"))),
        second_signoff = sframe_empty_to_null(trimws(field(ans, "signoff"))),
        version = if (nzchar(version)) version else NULL
      )), error = function(e) {
        err <<- refuse(paste("Not recorded:", conditionMessage(e)))
        NULL
      })
      if (is.null(amended)) return(err)
      pending <<- NULL
      shiny::removeModal()
      p$on_apply(amended, "amendment")
      invisible(NULL)
    }
    do_as_new <- function(ans = NULL) {
      p <- pending
      if (is.null(p)) return(invisible(NULL))
      version <- trimws(field(ans, "version"))
      if (!nzchar(version) || (identical(version, p$before$meta$version %||% "") &&
          identical(p$after$meta$title %||% "", p$before$meta$title %||% ""))) {
        return(refuse("A new questionnaire needs a new version or title. Nothing was saved."))
      }
      bad <- sframe_studio_version_problem(version, p$before$meta$version)
      if (!is.null(bad)) return(refuse(paste("Nothing was saved:", bad)))
      fresh <- p$after
      fresh$amendments <- list()
      fresh$seal <- NULL
      fresh$plan_records <- NULL
      fresh$meta$reviews <- NULL
      fresh$meta$pilots <- NULL
      fresh$meta$version <- version
      attr(fresh, "sframe_origin") <- NULL
      attr(fresh, "sframe_verified") <- NULL
      pending <<- NULL
      shiny::removeModal()
      p$on_apply(fresh, "new")
      invisible(NULL)
    }
    # The builder's answer from its own tab. An answer that does not record
    # goes back to the builder with its reason, so it can ask again there.
    answer <- function(ans) {
      if (is.null(pending)) return(invisible(NULL))
      if (is.null(ans) || !is.list(ans)) {
        do_cancel()
        return(invisible(NULL))
      }
      mode <- field(ans, "mode")
      err <- if (identical(mode, "new")) {
        if (!isTRUE(pending$allow_new)) refuse("This change cannot be saved as a new questionnaire.")
        else do_as_new(ans)
      } else {
        do_record(ans)
      }
      if (!is.null(err)) ask_builder(err)
      invisible(err)
    }
    list(open = open, answer = answer)
  })
}

# The version and the amendment count, as Studio's status line and Open card
# show them: "1.1.0, 2 amendments".
sframe_studio_version_label <- function(instrument) {
  n <- length(instrument$amendments %||% list())
  paste0(instrument$meta$version %||% "no version", ", ",
         if (n == 0) "no amendments" else if (n == 1) "1 amendment"
         else paste(n, "amendments"))
}

# The full amendment history for the Amendments screen, oldest first: date,
# tier, reason, what changed, the deviation report, the author, who signed
# off, and the content fingerprints before and after. An
# entry records no version, so the screen gives the current version in its
# heading instead.
sframe_studio_amendment_history <- function(instrument) {
  log <- sframe_get_amendments(instrument)
  if (nrow(log) == 0) return(NULL)
  codes <- stats::setNames(names(sframe_studio_reason_choices),
                           unname(sframe_studio_reason_choices))
  reason <- ifelse(log$reason_code %in% names(codes), codes[log$reason_code],
                   log$reason_code)
  short <- function(h) ifelse(is.na(h) | !nzchar(h), "", substr(h, 1, 12))
  data.frame(
    Date = substr(log$timestamp, 1, 10),
    Kind = sframe_amendment_tier_label(log$tier),
    Reason = paste0(reason, ": ", log$reason_text),
    `What changed` = sframe_amendment_changed_labels(log$changed_fields),
    `Deviation report` = ifelse(is.na(log$deviation_report), "", log$deviation_report),
    # As the web verifier shows them. An older entry may lack either field.
    Author = ifelse(is.na(log$author), "", log$author),
    `Signed off by` = ifelse(is.na(log$signoff) | !nzchar(log$signoff), "none", log$signoff),
    # Content fingerprints, which leave out the hash, the amendments and the
    # references, so they never equal the file's hash.
    `Content fingerprint before` = short(log$previous_hash),
    `Content fingerprint after` = short(log$new_hash),
    check.names = FALSE, stringsAsFactors = FALSE
  )
}
