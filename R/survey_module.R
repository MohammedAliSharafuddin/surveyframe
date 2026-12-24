# survey_module.R

#' Shiny module UI for an embedded survey
#'
#' Places a survey inside a larger Shiny application. Pair with
#' [sframe_survey_server()] in the server function. The module shows a
#' welcome screen, the instrument's pages with branching and required-item
#' checks, and a thank-you screen.
#'
#' Every item type is drawn with the same controls [run_survey()] uses, so
#' a response collected through the module has the same columns as one
#' collected there. [sframe_survey_server()] describes what is returned.
#'
#' @param id A character string. The module namespace ID, passed identically
#'   to [sframe_survey_server()].
#' @param width Character. CSS width for the survey card. Defaults to
#'   `"100%"`.
#'
#' @return A `shiny.tag` object.
#' @export
#' @seealso [sframe_survey_server()], [run_survey()],
#'   [export_survey()]
#'
#' @examples
#' if (interactive()) {
#' library(shiny)
#' library(surveyframe)
#'
#' cs    <- sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA"))
#' item <- sframe_item("q1", "Rate your experience.", type = "likert",
#'                     choice_set = "ag5", required = TRUE)
#' instr <- sframe_instrument("Quick Survey", components = list(cs, item))
#' store <- file.path(tempdir(), "responses.csv")
#'
#' ui <- fluidPage(
#'   sframe_survey_ui("demo"),
#'   verbatimTextOutput("result")
#' )
#'
#' server <- function(input, output, session) {
#'   resp <- sframe_survey_server(
#'     "demo", instrument = instr,
#'     # Called before the survey is marked complete. An error here keeps the
#'     # respondent on the last page with a message, so nothing is lost.
#'     on_submit = function(response) {
#'       row <- as.data.frame(response, check.names = FALSE)
#'       utils::write.table(row, store, sep = ",", row.names = FALSE,
#'                          col.names = !file.exists(store),
#'                          append = file.exists(store))
#'     }
#'   )
#'   output$result <- renderPrint({
#'     req(resp())
#'     resp()
#'   })
#' }
#'
#' shinyApp(ui, server)
#' }
#' @family Collect functions
sframe_survey_ui <- function(id, width = "100%") {
  rlang::check_installed("shiny", reason = "to embed a survey module.")
  ns <- shiny::NS(id)

  shiny::div(
    id = ns("sf_module"),
    style = paste0("max-width:", width, ";margin:0 auto;font-family:",
                   "system-ui,-apple-system,'Segoe UI',sans-serif;"),
    shiny::tags$script(shiny::HTML(sframe_survey_js())),
    shiny::uiOutput(ns("survey_ui")),
    # Page changes bring the module itself into view. Scrolling the window
    # moved the whole host application.
    shiny::tags$script(
      shiny::HTML(
        sprintf(
          "Shiny.addCustomMessageHandler(%s, function(msg) {
             if (msg.action === 'scrollTop') {
               var el = document.getElementById(%s);
               if (el) el.scrollIntoView({block: 'start', behavior: 'smooth'});
             }
           });",
          sframe_js_string(ns("sfControl")), sframe_js_string(ns("sf_module"))
        )
      )
    )
  )
}

#' Shiny module server for an embedded survey
#'
#' Draws the survey and collects the respondent's answers. Returns a
#' `reactive` holding `NULL` until the survey has been submitted and saved.
#'
#' The survey's own wording, such as its buttons, messages and thank-you
#' screen, follows the first code in `meta$languages`, with the same wording
#' as [export_survey()]: English or Arabic, and English for any other
#' language. The module's own `lang` and `dir` are set to match.
#'
#' # Supported item types
#'
#' Every item type is supported, with the same controls [run_survey()]
#' uses: likert, single choice, multiple choice, numeric, text, text area,
#' date, slider, rating, ranking, matrix, pairwise comparison and criteria
#' weight, plus section breaks and text blocks.
#'
#' # What is submitted
#'
#' `on_submit` is given the response as a 1-row data frame, the shape
#' `DBI::dbAppendTable()` and other table writers take, as [run_survey()]
#' gives it. The returned reactive holds the same response as a named list.
#' It starts with `response_id`, then `respondent_id`, which holds the same
#' value, `started_at` and `submitted_at`, followed by one element per
#' response column, named as [read_responses()] expects. A multi-column item contributes one element per
#' column: `item__row` for a matrix, `item__option` for ranking and multiple
#' choice, and one element per pair or criterion for decision items. Values
#' are character.
#'
#' An item hidden by branching is `NA`, so an answer given before branching
#' hid its item is never submitted. An unanswered item is `NA` too. A slider
#' counts as answered once the respondent moves it, and a ranking once the
#' respondent reorders it or chooses "Keep this order". Date questions start
#' empty.
#'
#' # Saving, and a failed save
#'
#' `on_submit` is called with the response before the survey is marked
#' complete. If it raises an error, the respondent sees a plain message that
#' the answers could not be saved and stays on the last page, can submit
#' again, and the returned reactive stays `NULL`. The error itself is never
#' shown to the respondent, since a database's message can name a host, a
#' table or a user. It is raised as a warning in the R console. Every attempt
#' to submit 1 respondent's answers carries the same `response_id`, so a store
#' that keys on it, such as a database table with `response_id` as its
#' primary key, keeps 1 row where a save reached the store and then reported
#' an error.
#' The thank-you screen appears only after `on_submit` returns. Without
#' `on_submit` the module stores nothing, and its thank-you screen tells the
#' respondent the response has not been saved.
#'
#' # Changing the instrument
#'
#' When `instrument` is a reactive and its value changes, the survey returns
#' to the welcome screen, the returned reactive goes back to `NULL`, and no
#' answer given to the previous instrument carries into the new one.
#'
#' @param id A character string matching the `id` passed to
#'   [sframe_survey_ui()].
#' @param instrument An `sframe` object, or a `reactive` that returns one.
#' @param on_submit Optional function of one argument, called with the
#'   response as a 1-row data frame before the survey is marked complete. Use
#'   it to store the response. Where it raises an error, the respondent reads
#'   that the answers could not be saved, the error goes to the R console,
#'   and the survey stays open for another attempt.
#'
#' @return A `reactive` that returns `NULL` until a response is submitted and
#'   `on_submit`, when supplied, has returned. After that it returns the
#'   response list.
#' @export
#' @seealso [sframe_survey_ui()], [run_survey()], [read_responses()]
#'
#' @examples
#' if (interactive()) {
#' cs    <- sframe_choice_set("ag5", 1:5, c("SD", "D", "N", "A", "SA"))
#' item  <- sframe_item("q1", "Rate your experience.", type = "likert",
#'                      choice_set = "ag5", required = TRUE)
#' instr <- sframe_instrument("Quick Survey", components = list(cs, item))
#' store <- file.path(tempdir(), "response.rds")
#'
#' ui <- shiny::fluidPage(sframe_survey_ui("demo"))
#' server <- function(input, output, session) {
#'   sframe_survey_server("demo", instrument = instr,
#'                        on_submit = function(response) saveRDS(response, store))
#' }
#' shiny::shinyApp(ui, server)
#' }
#' @family Collect functions
sframe_survey_server <- function(id, instrument, on_submit = NULL) {
  rlang::check_installed("shiny", reason = "to use the survey module.")
  if (!is.null(on_submit) && !is.function(on_submit))
    rlang::abort("`on_submit` must be NULL or a function.", class = "sframe_error")

  shiny::moduleServer(id, function(input, output, session) {
    ns <- session$ns

    instr_rx <- if (shiny::is.reactive(instrument)) instrument
                else shiny::reactive(instrument)

    state <- shiny::reactiveValues(
      screen     = "welcome",   # "welcome" | "survey" | "thankyou"
      page       = 1L,
      submitted  = NULL,
      started_at = NULL,
      response_id = NULL,
      # Each instrument gets fresh input ids, so an answer given to a previous
      # instrument can never be read as an answer to the current one.
      generation = 1L
    )

    prefix_rx <- shiny::reactive(paste0("sf", state$generation, "_"))

    # The answers to the current instrument, keyed by item and expansion id.
    values_rx <- shiny::reactive({
      prefix <- prefix_rx()
      all <- shiny::reactiveValuesToList(input)
      keep <- startsWith(names(all), prefix)
      stats::setNames(all[keep], substring(names(all)[keep], nchar(prefix) + 1L))
    })

    scroll_to_top <- function() {
      session$sendCustomMessage(ns("sfControl"), list(action = "scrollTop"))
    }

    shiny::observeEvent(instr_rx(), {
      state$generation <- state$generation + 1L
      state$screen     <- "welcome"
      state$page       <- 1L
      state$submitted  <- NULL
      state$started_at <- NULL
      state$response_id <- NULL
    }, ignoreInit = TRUE)

    # The page is drawn from the answers held so far, read through isolate(),
    # so an answer never draws the page again. Branching visibility moves with
    # answers through the observer below.
    output$survey_ui <- shiny::renderUI({
      instr  <- instr_rx()
      prefix <- prefix_rx()
      values <- shiny::isolate(values_rx())
      # The module's own wording, lang and dir follow the survey's first
      # language, as on the exported page.
      ui_lang <- sframe_ui_language(instr)
      content <- switch(state$screen,
        welcome  = sf_mod_welcome(instr, ns, prefix, ui_lang$set),
        survey   = sf_mod_survey(instr, state$page, values, ns, prefix,
                                 ui_lang$set, ui_lang$dir),
        thankyou = sf_mod_thankyou(instr$render$thankyou %||% list(),
                                   state$delivery %||% "none", ui_lang$set)
      )
      shiny::tagList(sf_mod_css(instr),
                     shiny::div(class = "sf-mod", lang = ui_lang$lang,
                                dir = ui_lang$dir, content))
    })

    shiny::observe({
      if (!identical(state$screen, "survey")) return()
      instr  <- instr_rx()
      values <- values_rx()
      full   <- ns(prefix_rx())
      bl     <- sframe_branch_lookup(instr)
      ids    <- vapply(instr$items, function(i) i$id, character(1))
      shown  <- vapply(instr$items, function(i) {
        sframe_item_visible(i, values, bl)
      }, logical(1))
      session$sendCustomMessage("sf-visibility",
        list(show = as.list(paste0(full, ids[shown])),
             hide = as.list(paste0(full, ids[!shown]))))
    })

    shiny::observeEvent(input$sf_start, {
      consent <- input[[paste0(prefix_rx(), "consent")]]
      wl <- instr_rx()$render$welcome %||% list()
      if (isTRUE(wl$consent_required) && !isTRUE(consent)) {
        shiny::showNotification(
          sframe_ui_text(sframe_ui_language(instr_rx())$set, "consent_err"),
          type = "warning")
        return()
      }
      state$screen     <- "survey"
      state$page       <- 1L
      state$started_at <- Sys.time()
      # 1 identifier for this respondent's response, kept across every
      # attempt to submit it, so a store that keys on it holds 1 row even
      # where a save landed and then reported an error.
      state$response_id <- sframe_new_response_id()
      scroll_to_top()
    })

    shiny::observeEvent(input$sf_next, {
      # A press that arrives after the survey is complete, such as a double
      # click on Submit, submits nothing.
      if (!identical(state$screen, "survey")) return()
      instr  <- instr_rx()
      values <- values_rx()
      bl     <- sframe_branch_lookup(instr)
      pages  <- sframe_module_build_pages(instr)
      page_items <- pages[[state$page]]
      lang   <- sframe_ui_language(instr)$set

      missing <- Filter(function(i) {
        isTRUE(i$required) && sframe_item_visible(i, values, bl) &&
          sframe_missing_value(i, sframe_item_input_value(i, values))
      }, page_items)
      if (length(missing) > 0) {
        shiny::showNotification(sframe_required_message(missing, lang),
                                type = "warning", duration = 6)
        return()
      }

      unspecified <- sframe_other_unspecified_items(instr, page_items, values, bl)
      if (length(unspecified)) {
        shiny::showNotification(sframe_other_unspecified_message(unspecified, lang),
                                type = "warning", duration = 6)
        return()
      }

      outside <- sframe_out_of_range_items(page_items, values, bl)
      if (length(outside)) {
        shiny::showNotification(sframe_out_of_range_message(outside, lang),
                                type = "warning", duration = 6)
        return()
      }

      if (state$page >= length(pages)) {
        sframe_module_do_submit(state, instr, values, bl, on_submit, lang)
      } else {
        state$page <- state$page + 1L
        scroll_to_top()
      }
    })

    shiny::observeEvent(input$sf_back, {
      if (state$page > 1L) {
        state$page <- state$page - 1L
        scroll_to_top()
      }
    })

    shiny::reactive(state$submitted)
  })
}

# ---------------------------------------------------------------------------
# Internal module helpers
# ---------------------------------------------------------------------------

sframe_module_build_pages <- function(instr) {
  mode <- instr$render$mode %||% "standard"
  items <- instr$items

  if (mode == "conversational") {
    return(lapply(items, list))
  }

  page_nums <- vapply(items,
                      function(i) as.integer(i$page %||% 1L),
                      integer(1))
  uq <- sort(unique(page_nums))
  lapply(uq, function(p) items[page_nums == p])
}

# Builds the response with the same row builder run_survey() uses, so both
# Shiny routes submit the same columns. on_submit runs first, and the survey
# is marked complete only once it returns. on_submit is given the response
# as a 1-row data frame, the shape DBI::dbAppendTable() and the other table
# writers take, as run_survey() gives it. Every attempt carries the same
# identifier. Where on_submit fails, the respondent reads a plain message
# and the error itself goes to the R console, since a database's message
# can name a host, a table or a user.
sframe_module_do_submit <- function(state, instr, values, branch_lookup,
                                    on_submit, lang = "en") {
  id <- state$response_id %||% sframe_new_response_id()
  state$response_id <- id
  row <- sframe_response_row(instr, values, branch_lookup,
                             started_at = state$started_at %||% Sys.time(),
                             response_id = id)
  resp <- cbind(data.frame(response_id = id, stringsAsFactors = FALSE), row)
  if (is.function(on_submit)) {
    err <- tryCatch({ on_submit(resp); NULL }, error = function(e) e)
    if (!is.null(err)) {
      warning("Response ", id, " was not saved: ", conditionMessage(err), call. = FALSE)
      shiny::showNotification(sframe_ui_text(lang, "save_failed"), type = "error", duration = 8)
      return(invisible(FALSE))
    }
  }
  state$submitted <- as.list(resp)
  state$delivery  <- sframe_delivery_outcome(NULL, on_submit)
  state$screen    <- "thankyou"
  invisible(TRUE)
}

sf_mod_css <- function(instr) {
  theme <- instr$render$theme %||% "#2563eb"
  shiny::tags$style(shiny::HTML(sprintf(
    ".sf-mod{--cp:%s;font-family:system-ui,-apple-system,'Segoe UI',sans-serif;font-size:14px;color:#0f172a}
     .sf-mod .card{background:#fff;border-radius:10px;box-shadow:0 2px 8px rgba(0,0,0,.07);padding:28px;margin-bottom:12px}
     .sf-mod .sf-item-wrap{margin-bottom:22px}
     .sf-mod .sf-label-row{display:flex;align-items:center;gap:6px;font-weight:600;font-size:14px}
     .sf-mod .sf-required{color:#dc2626;font-size:11px}
     .sf-mod .sf-help-text{font-size:12px;color:#64748b;margin:3px 0 0;font-weight:400}
     .sf-mod .btn-p{background:var(--cp);color:#fff;border:none;border-radius:8px;padding:10px 24px;font-size:14px;font-weight:600;cursor:pointer;width:100%%}
     .sf-mod .btn-p:hover{filter:brightness(.92)}
     .sf-mod .btn-s,.sf-mod .btn-secondary{background:#f1f5f9;color:#0f172a;border:none;border-radius:8px;padding:10px 24px;font-size:14px;cursor:pointer}
     .sf-mod .nav{display:flex;gap:10px;margin-top:20px}
     .sf-mod .nav .sp{flex:1}
     .sf-mod .sf-section-break{border-top:3px solid var(--cp);padding-top:16px;margin-bottom:16px}
     .sf-mod .sf-section-title{font-size:17px;font-weight:700}
     .sf-mod .sf-text-block{background:#eff6ff;border-inline-start:4px solid var(--cp);padding:12px;border-start-end-radius:8px;border-end-end-radius:8px;font-size:13px;color:#1e40af;margin-bottom:14px}
     .sf-mod .sf-matrix-scroll{overflow-x:auto}
     .sf-mod .sf-matrix{border-collapse:collapse;width:100%%}
     .sf-mod .sf-matrix th,.sf-mod .sf-matrix td{padding:8px 10px;border:1px solid #e2e8f0;text-align:center;font-size:13px}
     .sf-mod .sf-matrix-row-label{text-align:start!important}
     .sf-mod .sf-stars{display:flex;gap:6px;margin-top:8px}
     .sf-mod .sf-star-btn{background:none;border:none;font-size:26px;cursor:pointer;color:#cbd5e1;padding:0}
     .sf-mod .sf-star-btn.active{color:#f59e0b}
     .sf-mod .sf-rank-list{border:1.5px solid #e2e8f0;border-radius:8px;padding:8px;margin-top:8px}
     .sf-mod .sf-rank-item{display:flex;align-items:center;gap:10px;padding:8px 10px;background:#f8fafc;border-radius:6px;margin-bottom:5px;border:1px solid #e2e8f0;cursor:grab}
     .sf-mod .sf-rank-label{flex:1}
     .sf-mod .sf-rank-moves{display:flex;gap:4px}
     .sf-mod .sf-rank-move{width:32px;height:32px;border:1px solid #cbd5e1;border-radius:6px;background:#fff;cursor:pointer}
     .sf-mod .sf-rank-move:focus-visible,.sf-mod .sf-rank-keep:focus-visible{outline:3px solid var(--cp);outline-offset:2px}
     .sf-mod .sf-rank-input{display:none}
     .sf-mod .sf-rank-confirm{display:flex;flex-wrap:wrap;align-items:center;gap:10px;margin-top:8px}
     .sf-mod .sf-rank-status,.sf-mod .sf-slider-hint{font-size:13px;color:#475569;margin:4px 0 0}
     .sf-mod .sf-decision-row{margin-bottom:10px}
     .sf-mod .pg-info{font-size:11px;color:#64748b;margin-bottom:14px}
     .sf-mod .ty-ic{font-size:48px;text-align:center;margin-bottom:12px}
     .sf-mod .ty-t{font-size:20px;font-weight:700;text-align:center;margin-bottom:8px}
     .sf-mod .ty-m{color:#475569;text-align:center;font-size:13px}
     .sf-mod .ty-status{color:#0f172a;font-weight:600;margin-bottom:8px}",
    theme
  )))
}

sf_mod_consent_style <- paste0(
  "background:#eff6ff;border:1.5px solid #bfdbfe;border-radius:8px;",
  "padding:14px;font-size:13px;color:#1e40af;margin-bottom:14px;",
  "white-space:pre-wrap")

# The one consent wording a welcome page shows beside its checkbox: the
# study's own statement when it is set, else the default wording in the
# survey's language.
sframe_consent_label <- function(welcome, lang = "en") {
  text <- welcome$consent_text %||% ""
  if (nzchar(trimws(text))) text else sframe_ui_text(lang, "consent_chk")
}

sf_mod_welcome <- function(instr, ns, prefix, lang = "en") {
  wl <- instr$render$welcome %||% list()
  shiny::div(class = "card",
    shiny::tags$h2(style = "margin-bottom:8px", sframe_respondent_title(instr)),
    if (!is.null(wl$intro_text)) shiny::p(style = "white-space:pre-wrap", wl$intro_text),
    # 1 consent wording: the study's own statement labels the checkbox, or
    # the default wording when none is set.
    if (isTRUE(wl$consent_required))
      shiny::div(style = if (nzchar(trimws(wl$consent_text %||% ""))) sf_mod_consent_style,
                 shiny::checkboxInput(ns(paste0(prefix, "consent")),
                                      sframe_consent_label(wl, lang)))
    else if (nzchar(trimws(wl$consent_text %||% "")))
      shiny::div(style = sf_mod_consent_style, wl$consent_text),
    shiny::actionButton(ns("sf_start"),
                        wl$start_label %||% sframe_ui_text(lang, "start"),
                        class = "btn-p",
                        style = "margin-top:16px;width:100%")
  )
}

sf_mod_survey <- function(instr, page, values, ns, prefix, lang = "en",
                          dir = "ltr") {
  pages <- sframe_module_build_pages(instr)
  max_page <- length(pages)
  page_items <- pages[[page]]
  choices_lookup <- sframe_choices_lookup(instr)
  bl <- sframe_branch_lookup(instr)

  # The shared renderer uses an item's id as its input id, so each item is
  # drawn under its namespaced id, with the answers keyed the same way.
  full <- ns(prefix)
  drawn_values <- if (length(values)) {
    stats::setNames(values, paste0(full, names(values)))
  } else {
    list()
  }

  item_uis <- lapply(page_items, function(item) {
    drawn <- item
    drawn$id <- paste0(full, item$id)
    shiny::div(class = "sf-item-wrap",
      id = paste0("sf_item_", drawn$id),
      style = if (!sframe_item_visible(item, values, bl)) "display:none",
      sframe_render_input(drawn, choices_lookup, drawn_values,
        sframe_item_allows_other(instr, item), lang))
  })

  rank_init <- lapply(
    Filter(function(i) identical(i$type, "ranking"), page_items),
    function(i) {
      shiny::tags$script(sprintf(
        "setTimeout(function(){initRanking(%s);},200);",
        sframe_js_string(paste0("rank_", full, i$id))))
    }
  )

  nav <- shiny::div(class = "nav",
    if (page > 1L)
      shiny::actionButton(ns("sf_back"), sframe_ui_back_label(lang, dir),
                          class = "btn-s"),
    shiny::div(class = "sp"),
    shiny::actionButton(
      ns("sf_next"),
      if (page < max_page) sframe_ui_next_label(lang, dir)
      else instr$render$submit_label %||% sframe_ui_text(lang, "submit"),
      class = "btn-p"
    )
  )

  shiny::div(class = "card",
    if (page == 1L) {
      shiny::tagList(
        # The respondent title only, without the study's research
        # description and its citations.
        shiny::tags$h2(style = "margin-bottom:6px", sframe_respondent_title(instr))
      )
    },
    if (max_page > 1L)
      shiny::div(class = "pg-info",
                 sframe_ui_text(lang, "page_of", n = page, total = max_page)),
    shiny::tagList(item_uis),
    shiny::tagList(rank_init),
    nav
  )
}

sf_mod_thankyou <- function(ty, outcome = "none", lang = "en") {
  shiny::div(class = "card",
    shiny::div(class = "ty-ic", "\u2714"),
    shiny::div(class = "ty-t", sframe_ui_text(lang, "thanks")),
    shiny::div(class = "ty-m ty-status", role = "status",
               sframe_delivery_status(outcome, lang)),
    shiny::div(class = "ty-m",
               ty$message %||% sframe_ui_text(lang, "ty_msg"))
  )
}
