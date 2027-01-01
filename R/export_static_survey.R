# export_static_survey.R

# The fields of meta, each item, each check and render that the survey page
# reads (inst/static_survey/template.html). A shared survey carries these
# and nothing else of them. surveyHtml() in inst/builder/survey_builder.html
# keeps the same 4 lists. A check's pass values would give away its answer,
# and an item's scale and reverse keying the construct structure. The
# description is the study's research description, often with citations,
# and is no text for respondents, so it stays out too.
sframe_survey_meta_fields <- "title"

# The title respondents see: the welcome page's title, else the survey title.
# meta$title is often the study's working title, and showing it above the
# questions gave the survey 2 titles. respTitle() in
# inst/static_survey/template.html and the builder's surveyHtml() use the
# same rule.
sframe_respondent_title <- function(instrument) {
  nonblank <- function(x) {
    x <- as.character(unlist(x %||% ""))[1]
    if (is.na(x) || !nzchar(trimws(x))) NULL else trimws(x)
  }
  nonblank(instrument$render$welcome$title) %||% nonblank(instrument$meta$title) %||% "Survey"
}
sframe_survey_item_fields <- c("id", "type", "label", "required", "choice_set", "help",
                               "placeholder", "matrix_items", "comparison_items",
                               "comparison_scale", "slider_min", "slider_max",
                               "slider_step", "rating_max", "rating_icon", "date_min",
                               "date_max", "section_intro", "page", "matrix_style",
                               "row_labels")
sframe_survey_check_fields <- "item_id"
sframe_survey_render_fields <- c("header", "mode", "save_draft", "submit_label",
                                 "thankyou", "theme", "welcome", "matrix_style")

# Right-to-left scripts: Arabic, Central Kurdish, Dhivehi, Hebrew, Pashto,
# Persian, Sindhi, Uyghur, Urdu and Yiddish. The survey page takes its lang
# and dir attributes from the first code in meta$languages. surveyLangDir()
# in inst/builder/survey_builder.html keeps the same list.
sframe_rtl_languages <- c("ar", "ckb", "dv", "fa", "he", "ps", "sd", "ug", "ur", "yi")

sframe_survey_lang_dir <- function(languages) {
  code <- trimws(strsplit(paste(as.character(unlist(languages)), collapse = ","),
                          "[,; ]+")[[1]])
  code <- code[nzchar(code)][1]
  if (is.na(code) || !grepl("^[A-Za-z]{2,3}([_-][A-Za-z0-9]{1,8})*$", code)) code <- "en"
  code <- gsub("_", "-", code, fixed = TRUE)
  primary <- tolower(sub("-.*$", "", code))
  list(lang = code, dir = if (primary %in% sframe_rtl_languages) "rtl" else "ltr")
}

#' Export a self-contained static HTML survey
#'
#' Generates a single HTML file that presents the survey instrument in a
#' browser by itself, offline, with the Shiny server left out. Every item type,
#' branching, required-item checks and multi-page navigation run in the
#' browser's own JavaScript.
#'
#' When `output_path` is `NULL`, the file is written to [tempdir()]. Supply
#' an explicit `output_path` for any production export that should be kept.
#'
#' # How a response reaches you
#'
#' On submission the survey builds a one-row CSV in the browser's memory and
#' shows the thank-you screen. When `endpoint_url` is supplied, it also sends
#' the response as a POST request to that URL, for example a Google Apps
#' Script web app. The browser reads back none of the reply to that request, so the
#' survey treats it as sent and the respondent sees the thank-you screen
#' either way.
#'
#' The thank-you screen offers the CSV as a download button, which the
#' respondent chooses to use. It appears when the instrument's thank-you
#' settings ask for it, and whenever there is no `endpoint_url`, where that
#' file is the only copy of the response.
#'
#' Plan for both parts. Test the endpoint with a pilot submission and confirm
#' the row arrives before collecting, and treat the download as a route a
#' respondent may decline.
#'
#' # For a host page: confirmed delivery, restarts and drafts
#'
#' While a response is being sent, the survey shows a sending screen. A host
#' that can confirm delivery, such as a platform embedding the survey, defines
#' `window.sframeSendResponse(row)` in the page before the survey script runs.
#' The survey then hands each response to that function in place of its own
#' POST. It returns a Promise: resolving to `true`, or to `{confirmed: true}`,
#' shows the response as recorded. Resolving to anything else shows it as sent
#' and unconfirmed, and a rejection shows the failure screen with a retry.
#'
#' The thank-you screen states delivery itself, one line for each outcome:
#' recorded, sent but unconfirmed, not sent or failed. Write
#' `render$thankyou$message` as thanks, a debrief or contact details, and do
#' not state delivery in it. It appears below the status line in every case
#' except a failed send, and defaults to "Thank you for taking part." in the
#' page's language.
#'
#' Two settings in the instrument's `render` block suit a host too.
#' `render$thankyou$show_restart = FALSE` hides "Submit another response".
#' `render$save_draft = TRUE` keeps the answers in the browser's local storage
#' as the respondent goes, under a key drawn from the instrument's content, so
#' a respondent who closes the tab is offered to resume on return. The draft
#' is cleared once the response is submitted, and kept when delivery fails.
#'
#' The exported file works offline. It can be hosted on GitHub Pages,
#' Netlify, any static file server or e-mailed as an attachment for
#' opening directly from disk.
#'
#' # A link for each place the survey is shared
#'
#' To count the responses each class, mailing list or post brings, give a
#' short marker for each place in `places` and share the survey's address
#' with that marker after it, as in `https://example.org/survey.html?place=class-a`.
#' A marker is 1 to 20 lower-case letters, digits or hyphens and starts with a
#' letter. The page reads the marker from its own address and sends it with
#' the answers in the column `sframe_place`. A marker that is not in `places`
#' is stored as `unknown`, and a link with no marker stores a blank. A Google
#' Sheet that already holds responses gains the column at its right-hand end.
#' [sframe_quality_results()] and the report then give the count for each
#' place. SurveyStudio's Collect screen keeps the list and makes the links.
#'
#' A forwarded link keeps its marker, so a count says which link was opened.
#' A marker for a group of fewer than 10 people can help identify them, so
#' share 1 link across small groups. Anyone who opens the page's source can
#' read the markers, so put no personal detail in one.
#'
#' # An access code
#'
#' For a closed group, such as 1 class or 1 company, the survey can ask for
#' 1 shared code before its first question. It works with the Google Sheet
#' collector alone. Add the code in the Apps Script editor, under Project
#' Settings, then Script Properties, as the property `ACCESS_CODE`, and export
#' the survey with `ask_access_code = TRUE`. The code is never given to R.
#' The page sends what the respondent types to the collector, which replies
#' whether it is right, and stores only answers that come after a right code.
#' 5 wrong tries in 1 visit stop that visit for 10 minutes.
#'
#' A code keeps out people who have only the link. It does not show who
#' answered, and a respondent can pass it on. A short or common word can be
#' guessed by a script that opens the survey again and again, so use 8
#' characters or more with letters and digits. A page whose host sends the
#' answers through `window.sframeSendResponse` cannot check a code and lets no
#' one in.
#'
#' # The page's language
#'
#' The page's own wording, such as the consent box, the progress line, the
#' buttons, the error messages and the thank-you screen, follows the first
#' code in `meta$languages`. Arabic (`"ar"`) has its own wording and reads
#' right to left. Any other language reads English. Wording set in the
#' instrument, such as `render$submit_label`, `render$welcome$start_label`,
#' the consent text or the thank-you message, is shown as written.
#'
#' @param instrument An `sframe` object.
#' @param output_path Character. File path for the output HTML. When `NULL`,
#'   a `<survey_title>.html` file is written in [tempdir()].
#' @param open Logical. Whether to open the file in the default browser
#'   after writing. Defaults to `interactive()`.
#' @param endpoint_url Character or NULL. A URL to which responses are
#'   POSTed as JSON on submission. When NULL, CSV download is the only
#'   collection mechanism.
#' @param overwrite Logical. Whether to overwrite an existing file at
#'   `output_path`. Defaults to `FALSE`.
#' @param preview Logical. `TRUE` exports a survey that collects nothing: the
#'   collector endpoint and the completion redirect are both removed, and the
#'   thank-you screen says the response went nowhere, above the study's own
#'   message as respondents will read it. This is what SurveyStudio's
#'   preview uses, which keeps a test answer away from a live study's collector.
#'   Supplying `endpoint_url` alongside it is an error. Defaults to `FALSE`.
#' @param places Character or NULL. A marker for each place the survey is
#'   shared, such as `c("class-a", "newsletter")`. See the section on places.
#'   `NULL`, the default, adds nothing to the page or the responses.
#' @param ask_access_code Logical. `TRUE` makes the welcome page ask for the
#'   access code set in the Google Apps Script. See the section on access
#'   codes. Needs the web app address. Defaults to `FALSE`, which leaves the
#'   page as it was.
#'
#' @return The output path, invisibly.
#' @export
#' @seealso [launch_studio()], [launch_builder()], [run_survey()]
#'
#' @examples
#' cs <- sframe_choice_set("ag5", 1:5,
#'                         c("Strongly disagree", "Disagree", "Neutral",
#'                           "Agree", "Strongly agree"))
#' i1 <- sframe_item("sat_1", "Overall I am satisfied with the service.",
#'                   type = "likert", choice_set = "ag5", required = TRUE)
#' i2 <- sframe_item("comments", "Any additional comments?", type = "textarea")
#' instr <- sframe_instrument("Customer Satisfaction Survey",
#'                            components = list(cs, i1, i2))
#'
#' # Write to a temp file without opening the browser
#' out <- export_survey(instr,
#'                      output_path = file.path(tempdir(), "sat.html"),
#'                      open = FALSE, overwrite = TRUE)
#' sframe_show(out)
#'
#' \donttest{
#' # Write to a temp file and open in the default browser
#' export_survey(instr,
#'               output_path = file.path(tempdir(), "sat_browser.html"),
#'               overwrite = TRUE)
#'
#' # Write with a Google Apps Script endpoint for server-side collection
#' export_survey(
#'   instr,
#'   output_path  = file.path(tempdir(), "sat_endpoint.html"),
#'   endpoint_url = "https://script.google.com/macros/s/XXXXX/exec",
#'   open         = FALSE,
#'   overwrite    = TRUE
#' )
#' sframe_show(file.path(tempdir(), "sat_endpoint.html"))
#' }
#' @family Collect functions
export_survey <- function(
    instrument,
    output_path  = NULL,
    open         = interactive(),
    endpoint_url = NULL,
    overwrite    = FALSE,
    preview      = FALSE,
    places       = NULL,
    ask_access_code = FALSE
) {
  sframe_check_instrument(instrument)
  rlang::check_installed("jsonlite", reason = "to serialise the instrument as JSON.")
  # The instrument as given, before a preview strips its collector, is the
  # plan the responses are collected with.
  plan_instrument <- instrument

  # A preview has to be unable to collect, rather than merely expected not to.
  # SurveyStudio's preview exported the real instrument and the endpoint fell
  # back to its configured collector below, so test answers could land in a
  # live study's sheet beside real participants'.
  if (isTRUE(preview) && !is.null(endpoint_url)) {
    rlang::abort(
      paste0("A preview export collects nothing, so `endpoint_url` cannot be ",
             "supplied with `preview = TRUE`. Drop one of the two."),
      class = "sframe_error")
  }
  if (isTRUE(preview)) {
    instrument$render$google_sheets_endpoint <- NULL
    instrument$collection <- NULL
    places <- NULL
    ask_access_code <- FALSE
    # A redirect would carry the researcher out of the preview to whatever the
    # study points at on completion.
    instrument$render$thankyou$redirect_url <- NULL
  }

  places <- sframe_place_markers(places)

  # Fix B: fall back to endpoint stored by the builder if no argument supplied
  endpoint_url <- endpoint_url %||% sframe_collection_endpoint(instrument)
  if (isTRUE(ask_access_code) && !nzchar(endpoint_url)) {
    rlang::abort(
      "`ask_access_code = TRUE` needs `endpoint_url`, the web app that checks the code.",
      class = "sframe_error")
  }

  # Resolve output path
  if (is.null(output_path)) {
    slug <- gsub("[^a-zA-Z0-9]", "_", instrument$meta$title %||% "survey")
    slug <- gsub("_+", "_", slug)
    output_path <- file.path(tempdir(), paste0(slug, ".html"))
  }

  if (file.exists(output_path) && !overwrite) {
    rlang::abort(
      paste0("Output file already exists: '", output_path, "'. ",
             "Set overwrite = TRUE to replace it."),
      class = "sframe_error"
    )
  }

  # Load template
  tpl_path <- system.file("static_survey", "template.html",
                           package = "surveyframe")
  if (!nzchar(tpl_path) || !file.exists(tpl_path)) {
    rlang::abort(
      "Static survey template not found. Please reinstall surveyframe.",
      class = "sframe_error"
    )
  }
  tpl <- paste(readLines(tpl_path, encoding = "UTF-8"), collapse = "\n")

  html_escape <- function(x) {
    x <- gsub("&", "&amp;", x, fixed = TRUE)
    x <- gsub("<", "&lt;", x, fixed = TRUE)
    x <- gsub(">", "&gt;", x, fixed = TRUE)
    x <- gsub('"', "&quot;", x, fixed = TRUE)
    x
  }
  replace_placeholder <- function(x, placeholder, value) {
    paste(strsplit(x, placeholder, fixed = TRUE)[[1]], collapse = value)
  }
  strip_classes <- function(x) {
    if (is.list(x)) {
      x <- lapply(x, strip_classes)
      class(x) <- NULL
    }
    x
  }

  # Serialise only what the survey page reads. Anyone given the link can read
  # the page source, so the references, analysis plan, hypotheses, amendment
  # history, authors, check answers, item scales and hash stay out.
  # surveyHtml() in the builder keeps the same lists, so its Preview and a
  # draft saved there match this export.
  full <- strip_classes(instrument)
  keep <- function(x, fields) {
    x <- x[names(x) %in% fields]
    if (length(x) == 0L) structure(list(), names = character(0)) else x
  }
  instr_list <- Filter(Negate(is.null), list(
    meta      = keep(full$meta, sframe_survey_meta_fields),
    items     = lapply(full$items, keep, sframe_survey_item_fields),
    choices   = full$choices,
    branching = full$branching,
    checks    = if (!is.null(full$checks))
                  lapply(full$checks, keep, sframe_survey_check_fields),
    render    = keep(full$render, sframe_survey_render_fields)
  ))
  instr_json <- jsonlite::toJSON(instr_list, auto_unbox = TRUE, null = "null",
                                  digits = NA, pretty = FALSE)
  instr_json <- gsub("<", "\\u003c", instr_json, fixed = TRUE)

  # Resolve theme colour
  theme <- instrument$render$theme %||% "#2563eb"
  if (!grepl("^#[0-9A-Fa-f]{3,6}$", theme)) theme <- "#2563eb"

  # Substitute placeholders
  html <- tpl
  html <- replace_placeholder(html, "{{INSTRUMENT_JSON}}", instr_json)
  html <- replace_placeholder(
    html,
    "{{SURVEY_TITLE}}",
    html_escape(sframe_respondent_title(instrument))
  )
  html <- replace_placeholder(html, "{{THEME_COLOR}}", theme)
  html <- replace_placeholder(html, "{{ENDPOINT_URL}}", html_escape(endpoint_url))
  # Each response carries the fingerprint of the plan the page was made
  # from, so a report can say which version collected it. A preview carries
  # none.
  html <- replace_placeholder(html, "{{PLAN_FINGERPRINT}}",
                              if (isTRUE(preview)) "" else sframe_content_hash(plan_instrument))
  html <- replace_placeholder(html, "{{PREVIEW}}",
                              if (isTRUE(preview)) "true" else "false")
  # The markers of the places the link is shared (R/places.R). Blank when the
  # survey uses none, and the page then reads and sends no marker.
  html <- replace_placeholder(html, "{{PLACES}}", paste(places, collapse = " "))
  # Whether the page asks for an access code. The page never holds the code.
  html <- replace_placeholder(html, "{{ACCESS}}", if (isTRUE(ask_access_code)) "on" else "")
  lang_dir <- sframe_survey_lang_dir(instrument$meta$languages)
  html <- replace_placeholder(html, "{{LANG}}", lang_dir$lang)
  html <- replace_placeholder(html, "{{DIR}}", lang_dir$dir)

  # Write output
  dir.create(dirname(output_path), showWarnings = FALSE, recursive = TRUE)
  # The page is UTF-8 (its own wording carries an Arabic set), so it is
  # written as UTF-8 bytes whatever the session's locale. Writing through the
  # native encoding turned Arabic into <U+0642> codes in a non-UTF-8 locale.
  writeLines(enc2utf8(html), output_path, useBytes = TRUE)

  size_kb <- round(file.size(output_path) / 1024, 1)
  rlang::inform(
    sframe_path_line(paste0("Static survey written (", size_kb, " KB)"), output_path)
  )

  if (isTRUE(open)) {
    utils::browseURL(paste0("file://", normalizePath(output_path)))
  }
  sframe_next_stage(
    "The survey is ready to share with respondents.",
    "read their answers with read_responses().")

  invisible(output_path)
}
