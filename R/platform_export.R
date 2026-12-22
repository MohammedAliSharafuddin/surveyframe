# R/platform_export.R
#
# A questionnaire written for 2 platforms a university may already approve:
# a REDCap data dictionary (CSV) and a LimeSurvey survey structure (.lss).
# Each writer reports every item it could not carry over, and every item it
# carried over in a weaker form. Neither file has been imported into a
# running REDCap or LimeSurvey by this package's tests: the tests read each
# file back with read_redcap_dictionary() and read_limesurvey().

# Platform names for an instrument's items, columns and codes, built once so
# the writers, the readers and read_platform_responses() agree.

# A REDCap variable name: lower case letters, digits and single underscores,
# starting with a letter.
sframe_redcap_name <- function(x) {
  x <- tolower(as.character(x))
  x <- gsub("[^a-z0-9]+", "_", x)
  x <- gsub("^_+|_+$", "", x)
  x <- ifelse(grepl("^[a-z]", x), x, paste0("v_", x))
  sframe_unique_names(x, sep = "_")
}

# A LimeSurvey question or subquestion code: letters and digits, starting
# with a letter, at most 20 characters.
sframe_limesurvey_code <- function(x, prefix = "Q", max = 20L) {
  x <- gsub("[^A-Za-z0-9]", "", as.character(x))
  x <- ifelse(grepl("^[A-Za-z]", x), x, paste0(prefix, x))
  x <- substr(x, 1L, max)
  sframe_unique_names(x, sep = "", max = max)
}

# Names made unique by a number on the end, kept within `max` characters.
sframe_unique_names <- function(x, sep = "_", max = Inf) {
  out <- x
  for (i in seq_along(out)) {
    if (i > 1L && out[i] %in% out[seq_len(i - 1L)]) {
      k <- 2L
      repeat {
        tail <- paste0(sep, k)
        cand <- paste0(substr(x[i], 1L, max - nchar(tail)), tail)
        if (!cand %in% out[seq_len(i - 1L)]) break
        k <- k + 1L
      }
      out[i] <- cand
    }
  }
  out
}

# A choice code as a platform code. REDCap takes letters, digits and
# underscores; LimeSurvey answer codes take letters and digits, at most 5.
sframe_platform_codes <- function(values, platform) {
  v <- as.character(values)
  if (platform == "redcap") {
    ok <- grepl("^[A-Za-z0-9_]+$", v)
    if (all(ok) && !anyDuplicated(v)) return(v)
    return(as.character(seq_along(v)))
  }
  ok <- grepl("^[A-Za-z0-9]{1,5}$", v)
  if (all(ok) && !anyDuplicated(v)) return(v)
  paste0("A", seq_along(v))
}

sframe_item_choices <- function(instrument, item) {
  cs <- as.character(item$choice_set %||% "")[1]
  set <- Filter(function(s) identical(as.character(s$id), cs), instrument$choices %||% list())
  if (!length(set)) return(NULL)
  set[[1]]
}

# 1 row for each item: its type, what the platform makes of it ("full",
# "partial" or "none"), and why.
sframe_platform_fit <- function(type, platform) {
  fit <- switch(type,
    likert = , single_choice = , multiple_choice = , numeric = , text = ,
    textarea = , date = , matrix = , text_block = , section_break = "full",
    slider = "partial", rating = "partial",
    ranking = if (platform == "limesurvey") "full" else "none",
    pairwise_comparison = , criteria_weight = "none",
    "none")
  why <- switch(type,
    slider = if (platform == "redcap") "REDCap's slider runs from 0 to 100 and keeps no step. The bounds go in its validation."
             else "Written as a number question with LimeSurvey's slider layout. The step is kept only where the version supports it.",
    rating = "Written as a single choice from 1 to the rating maximum. The icons are not kept.",
    ranking = "REDCap has no ranking field.",
    pairwise_comparison = "Neither platform has a pairwise comparison question.",
    criteria_weight = "Neither platform has a points allocation question with surveyframe's checks.",
    "")
  list(fit = fit, why = why)
}

# The unmatched and weakened items, as a data frame the writers return.
sframe_platform_report <- function(instrument, platform) {
  rows <- lapply(instrument$items %||% list(), function(it) {
    f <- sframe_platform_fit(as.character(it$type), platform)
    if (f$fit == "full") return(NULL)
    data.frame(item_id = as.character(it$id), type = as.character(it$type),
               result = if (f$fit == "none") "left out" else "approximated",
               reason = f$why, stringsAsFactors = FALSE)
  })
  rows <- Filter(Negate(is.null), rows)
  if (!length(rows)) {
    return(data.frame(item_id = character(0), type = character(0),
                      result = character(0), reason = character(0)))
  }
  do.call(rbind, rows)
}

sframe_platform_inform <- function(report, platform_name, path) {
  msg <- c(paste0("Wrote the ", platform_name, " file: ", sframe_show_path(path)))
  if (nrow(report)) {
    msg <- c(msg, stats::setNames(sprintf("%s (%s): %s. %s", report$item_id, report$type,
                                          report$result, report$reason),
                                  rep("!", nrow(report))))
  }
  msg <- c(msg, i = paste0("This file has not been tested by importing it into ", platform_name,
                           ". Import it into a test project there and check it before you collect data."))
  rlang::inform(msg, class = "sframe_platform_export")
}

# A branching rule as a condition the platform reads, or NULL.
sframe_platform_condition <- function(rule, name_of, platform) {
  dep <- name_of[as.character(rule$depends_on)]
  if (is.na(dep)) return(NULL)
  vals <- if (identical(rule$operator, "%in%")) sframe_branch_in_values(rule$value) else as.character(rule$value)[1]
  q <- function(v) if (grepl("^-?[0-9.]+$", v)) v else paste0("'", gsub("'", "", v), "'")
  if (platform == "redcap") {
    one <- function(op, v) sprintf("[%s] %s %s", dep, op, q(v))
    cond <- switch(rule$operator,
      "==" = one("=", vals), "!=" = one("<>", vals),
      "%in%" = paste0("(", paste(vapply(vals, function(v) one("=", v), ""), collapse = " or "), ")"),
      one(rule$operator, vals))
  } else {
    one <- function(op, v) sprintf("%s %s %s", dep, op, if (grepl("^-?[0-9.]+$", v)) v else paste0("\"", gsub("\"", "", v), "\""))
    cond <- switch(rule$operator,
      "%in%" = paste0("(", paste(vapply(vals, function(v) one("==", v), ""), collapse = " or "), ")"),
      one(rule$operator, vals))
  }
  if (identical(rule$action, "hide")) cond <- paste0("not (", cond, ")")
  cond
}

#' Write a questionnaire for REDCap or LimeSurvey
#'
#' `export_redcap()` writes a REDCap data dictionary (CSV) and
#' `export_limesurvey()` a LimeSurvey survey structure file (`.lss`), so a
#' plan made in surveyframe can be collected in a platform the institution
#' already approves. Each writer names every item the platform cannot hold
#' and every item it holds in a weaker form, and returns the list.
#'
#' The platform's names follow its own rules: REDCap variable names are lower
#' case with underscores, LimeSurvey codes are letters and digits. Each
#' surveyframe id is kept in the file (the REDCap field annotation, a comment
#' in the LimeSurvey question text), so [read_redcap_dictionary()] and
#' [read_limesurvey()] give the ids back and [read_platform_responses()] can
#' match the platform's response export to the instrument.
#'
#' These files are tested by reading them back with surveyframe. They have
#' not been imported into a running REDCap or LimeSurvey by the package's
#' tests, so import each into a test project there before collecting data.
#'
#' @param instrument An `sframe` object.
#' @param path The file to write.
#'
#' @return Invisibly, a data frame with 1 row for each item left out or
#'   approximated: `item_id`, `type`, `result` and `reason`.
#' @export
#' @family Platform functions
#' @seealso [read_platform_responses()]
#' @examples
#' ins <- read_sframe(system.file("extdata", "surveyframe_input_types_demo.sframe",
#'                                package = "surveyframe"))
#' f <- tempfile(fileext = ".csv")
#' gaps <- export_redcap(ins, f)
#' gaps
#' back <- read_redcap_dictionary(f)
export_redcap <- function(instrument, path) {
  sframe_check_instrument(instrument)
  items <- instrument$items %||% list()
  ids <- vapply(items, function(it) as.character(it$id), "")
  name_of <- stats::setNames(sframe_redcap_name(ids), ids)
  form <- sframe_redcap_name(instrument$meta$title %||% "survey")[1]
  form <- substr(form, 1L, 50L)
  rows <- list()
  header <- ""
  add <- function(name, type, label, choices = "", note = "", valid = "", vmin = "", vmax = "",
                  required = FALSE, matrix = "", annotation = "", branching = "") {
    annotation <- trimws(paste(annotation, pending))
    rows[[length(rows) + 1L]] <<- c(name, form, header, type, label, choices, note, valid,
                                    vmin, vmax, "", branching, if (isTRUE(required)) "y" else "",
                                    "", "", matrix, "", annotation)
    header <<- ""
    pending <<- ""
  }
  choice_text <- function(set) {
    codes <- sframe_platform_codes(set$values, "redcap")
    paste(paste0(codes, ", ", gsub("\\|", "/", set$labels)), collapse = " | ")
  }
  ann <- function(it, extra = list()) {
    sframe_platform_tokens(it, sframe_item_choices(instrument, it), "redcap", extra)
  }
  # A section break becomes the next field's section header, and its id and
  # introduction ride on that field's annotation.
  pending <- ""
  logic <- list()
  for (rule in instrument$branching %||% list()) {
    cond <- sframe_platform_condition(rule, name_of, "redcap")
    if (!is.null(cond)) logic[[as.character(rule$item_id)]] <- c(logic[[as.character(rule$item_id)]], cond)
  }
  branch_of <- function(id) paste(logic[[id]] %||% character(0), collapse = " and ")
  # The record id comes first, as REDCap requires.
  rows[[1]] <- c("record_id", form, "", "text", "Record ID", "", "", "", "", "", "", "", "", "", "", "", "",
                 sframe_platform_tokens(list(), extra = list(title = instrument$meta$title, version = instrument$meta$version)))
  for (it in items) {
    type <- as.character(it$type)
    nm <- name_of[[as.character(it$id)]]
    label <- as.character(it$label %||% "")[1]
    note <- as.character(it$help %||% "")[1]
    br <- branch_of(as.character(it$id))
    set <- sframe_item_choices(instrument, it)
    switch(type,
      section_break = {
        header <- label
        pending <- sframe_platform_tokens(list(), extra = list(section = it$id, intro = it$section_intro))
      },
      text_block = add(nm, "descriptive", label, annotation = ann(it)),
      likert = , single_choice = add(nm, "radio", label, if (!is.null(set)) choice_text(set), note,
                                     required = it$required, annotation = ann(it), branching = br),
      multiple_choice = add(nm, "checkbox", label, if (!is.null(set)) choice_text(set), note,
                            required = it$required, annotation = ann(it), branching = br),
      numeric = add(nm, "text", label, note = note,
                    valid = if (isTRUE(all(c(it$slider_min %||% 0, it$slider_max %||% 0) %% 1 == 0))) "integer" else "number",
                    vmin = as.character(it$slider_min %||% ""), vmax = as.character(it$slider_max %||% ""),
                    required = it$required, annotation = ann(it), branching = br),
      text = add(nm, "text", label, note = note, required = it$required, annotation = ann(it), branching = br),
      textarea = add(nm, "notes", label, note = note, required = it$required, annotation = ann(it), branching = br),
      date = add(nm, "text", label, note = note, valid = "date_ymd",
                 vmin = as.character(it$date_min %||% ""), vmax = as.character(it$date_max %||% ""),
                 required = it$required, annotation = ann(it), branching = br),
      slider = add(nm, "slider", label, note = note, valid = "number",
                   vmin = as.character(it$slider_min %||% ""), vmax = as.character(it$slider_max %||% ""),
                   required = it$required,
                   annotation = ann(it, list(step = it$slider_step)),
                   branching = br),
      rating = {
        k <- as.integer(it$rating_max %||% 5L)
        add(nm, "radio", label, paste(paste0(seq_len(k), ", ", seq_len(k)), collapse = " | "), note,
            required = it$required, annotation = ann(it, list(rating_max = k)), branching = br)
      },
      matrix = {
        mrows <- as.character(it$matrix_items %||% character(0))
        rn <- sframe_redcap_name(paste0(as.character(it$id), "_", mrows))
        for (k in seq_along(mrows)) {
          add(rn[k], "radio", mrows[k], if (!is.null(set)) choice_text(set), note,
              required = it$required, matrix = nm,
              annotation = ann(it, c(list(row = mrows[k]), if (k == 1L) list(matrix_label = label))),
              branching = br)
        }
      },
      NULL)
  }
  heads <- c("Variable / Field Name", "Form Name", "Section Header", "Field Type", "Field Label",
             "Choices, Calculations, OR Slider Labels", "Field Note",
             "Text Validation Type OR Show Slider Number", "Text Validation Min",
             "Text Validation Max", "Identifier?", "Branching Logic (Show field only if...)",
             "Required Field?", "Custom Alignment", "Question Number (surveys only)",
             "Matrix Group Name", "Matrix Ranking?", "Field Annotation")
  dd <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
  names(dd) <- heads
  utils::write.csv(dd, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  report <- sframe_platform_report(instrument, "redcap")
  sframe_platform_inform(report, "REDCap", path)
  invisible(report)
}

# XML text, escaped.
sframe_xml_escape <- function(x) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  gsub(">", "&gt;", x, fixed = TRUE)
}

# A table of an .lss document: its field names, then 1 row element each.
sframe_lss_table <- function(name, fields, rows) {
  cdata <- function(v) paste0("<![CDATA[", gsub("]]>", "]]]]><![CDATA[>", v, fixed = TRUE), "]]>")
  body <- vapply(rows, function(r) {
    paste0("<row>", paste0("<", names(r), ">", vapply(r, cdata, ""), "</", names(r), ">", collapse = ""), "</row>")
  }, "")
  paste0("<", name, "><fields>", paste0("<fieldname>", fields, "</fieldname>", collapse = ""),
         "</fields><rows>", paste(body, collapse = ""), "</rows></", name, ">")
}

#' @rdname export_redcap
#' @export
export_limesurvey <- function(instrument, path) {
  sframe_check_instrument(instrument)
  items <- instrument$items %||% list()
  ids <- vapply(items, function(it) as.character(it$id), "")
  code_of <- stats::setNames(sframe_limesurvey_code(ids), ids)
  lang <- as.character(instrument$meta$languages %||% "en")[1]
  sid <- 100000L + (sum(utf8ToInt(paste(ids, collapse = ""))) %% 800000L)
  groups <- list(); group_l10n <- list(); questions <- list(); subq <- list()
  q_l10n <- list(); answers <- list(); a_l10n <- list(); attrs <- list()
  gid <- 0L; qid <- 0L; aid <- 0L; lid <- 0L; order_q <- 0L
  new_group <- function(title, intro = "") {
    gid <<- gid + 1L
    groups[[length(groups) + 1L]] <<- list(gid = gid, sid = sid, group_order = gid, randomization_group = "", grelevance = "1")
    group_l10n[[length(group_l10n) + 1L]] <<- list(id = gid, gid = gid, group_name = title, description = intro, language = lang)
    order_q <<- 0L
  }
  relevance <- list()
  for (rule in instrument$branching %||% list()) {
    cond <- sframe_platform_condition(rule, code_of, "limesurvey")
    if (!is.null(cond)) relevance[[as.character(rule$item_id)]] <- c(relevance[[as.character(rule$item_id)]], cond)
  }
  add_q <- function(type, it, parent = 0L, title = NULL, text = NULL, order = NULL, help = "") {
    qid <<- qid + 1L
    rel <- if (parent == 0L && length(relevance[[as.character(it$id)]])) paste(relevance[[as.character(it$id)]], collapse = " and ") else "1"
    row <- list(qid = qid, parent_qid = parent, sid = sid, gid = gid, type = type,
                title = title %||% code_of[[as.character(it$id)]], preg = "", other = "N",
                mandatory = if (parent == 0L && isTRUE(it$required)) "Y" else "N", encrypted = "N",
                question_order = order %||% { order_q <<- order_q + 1L; order_q }, scale_id = 0L,
                same_default = 0L, relevance = rel, question_theme_name = "", modulename = "", same_script = 0L)
    if (parent == 0L) questions[[length(questions) + 1L]] <<- row else subq[[length(subq) + 1L]] <<- row
    lid <<- lid + 1L
    q_l10n[[length(q_l10n) + 1L]] <<- list(id = lid, qid = qid, question = text, help = help, script = "", language = lang)
    qid
  }
  add_answers <- function(q, set) {
    codes <- sframe_platform_codes(set$values, "limesurvey")
    for (k in seq_along(codes)) {
      aid <<- aid + 1L
      answers[[length(answers) + 1L]] <<- list(aid = aid, qid = q, code = codes[k], sortorder = k, assessment_value = 0L, scale_id = 0L)
      a_l10n[[length(a_l10n) + 1L]] <<- list(id = aid, aid = aid, answer = sframe_xml_escape(set$labels[k]), language = lang)
    }
  }
  add_attr <- function(q, attribute, value) {
    attrs[[length(attrs) + 1L]] <<- list(qid = q, attribute = attribute, value = as.character(value), language = "")
  }
  # The surveyframe id and type in a comment, so the file reads back.
  tag <- function(it, extra = list()) {
    sprintf("<!-- %s -->", sframe_platform_tokens(it, sframe_item_choices(instrument, it), "limesurvey", extra))
  }
  new_group(as.character(instrument$meta$title %||% "Survey")[1])
  first <- TRUE
  for (it in items) {
    type <- as.character(it$type)
    label <- sframe_xml_escape(as.character(it$label %||% "")[1])
    help <- as.character(it$help %||% "")[1]
    set <- sframe_item_choices(instrument, it)
    if (type == "section_break") {
      intro <- paste0(sframe_xml_escape(as.character(it$section_intro %||% "")[1]),
                      sprintf("<!-- %s -->", sframe_platform_tokens(list(), extra = list(section = it$id))))
      if (!first || length(questions)) new_group(as.character(it$label)[1], intro)
      else {
        group_l10n[[length(group_l10n)]]$group_name <- as.character(it$label)[1]
        group_l10n[[length(group_l10n)]]$description <- intro
      }
      first <- FALSE
      next
    }
    first <- FALSE
    text <- paste0(label, tag(it))
    switch(type,
      text_block = add_q("X", it, text = text),
      likert = , single_choice = { q <- add_q("L", it, text = text, help = help); if (!is.null(set)) add_answers(q, set) },
      rating = {
        k <- as.integer(it$rating_max %||% 5L)
        q <- add_q("L", it, text = paste0(label, tag(it, list(rating_max = k))), help = help)
        add_answers(q, list(values = seq_len(k), labels = as.character(seq_len(k))))
      },
      multiple_choice = {
        q <- add_q("M", it, text = text, help = help)
        if (!is.null(set)) {
          codes <- sframe_platform_codes(set$values, "limesurvey")
          for (k in seq_along(codes)) add_q("T", it, parent = q, title = sframe_limesurvey_code(paste0("SQ", codes[k]), max = 20L), text = sframe_xml_escape(set$labels[k]), order = k)
        }
      },
      matrix = {
        q <- add_q("F", it, text = text, help = help)
        mrows <- as.character(it$matrix_items %||% character(0))
        for (k in seq_along(mrows)) add_q("T", it, parent = q, title = sprintf("SQ%03d", k), text = sframe_xml_escape(mrows[k]), order = k)
        if (!is.null(set)) add_answers(q, set)
      },
      ranking = {
        q <- add_q("R", it, text = text, help = help)
        if (!is.null(set)) add_answers(q, set)
      },
      numeric = {
        q <- add_q("N", it, text = text, help = help)
        if (!is.null(it$slider_min)) add_attr(q, "min_num_value_n", it$slider_min)
        if (!is.null(it$slider_max)) add_attr(q, "max_num_value_n", it$slider_max)
      },
      slider = {
        q <- add_q("N", it, text = paste0(label, tag(it, list(step = it$slider_step))), help = help)
        add_attr(q, "slider_layout", 1)
        if (!is.null(it$slider_min)) add_attr(q, "slider_min", it$slider_min)
        if (!is.null(it$slider_max)) add_attr(q, "slider_max", it$slider_max)
        if (!is.null(it$slider_step)) add_attr(q, "slider_accuracy", it$slider_step)
      },
      text = add_q("S", it, text = text, help = help),
      textarea = add_q("T", it, text = text, help = help),
      date = {
        q <- add_q("D", it, text = text, help = help)
        add_attr(q, "date_format", "yyyy-mm-dd")
        if (!is.null(it$date_min)) add_attr(q, "date_min", it$date_min)
        if (!is.null(it$date_max)) add_attr(q, "date_max", it$date_max)
      },
      NULL)
  }
  qfields <- c("qid", "parent_qid", "sid", "gid", "type", "title", "preg", "other", "mandatory",
               "encrypted", "question_order", "scale_id", "same_default", "relevance",
               "question_theme_name", "modulename", "same_script")
  survey <- list(sid = sid, gsid = 1L, admin = "", expires = "", startdate = "", adminemail = "",
                 anonymized = "N", format = "G", savetimings = "N", template = "fruity_twentythree",
                 language = lang, additional_languages = "", datestamp = "Y", usecookie = "N",
                 allowregister = "N", allowsave = "Y", autonumber_start = 0L, autoredirect = "N",
                 allowprev = "Y", printanswers = "N", ipaddr = "N", refurl = "N", showsurveypolicynotice = 0L,
                 publicstatistics = "N", publicgraphs = "N", listpublic = "N", htmlemail = "Y",
                 sendconfirmation = "N", tokenanswerspersistence = "N", assessments = "N",
                 usecaptcha = "N", usetokens = "N", bounce_email = "", attributedescriptions = "",
                 emailresponseto = "", emailnotificationto = "", tokenlength = 15L, showxquestions = "Y",
                 showgroupinfo = "B", shownoanswer = "Y", showqnumcode = "X", bounceprocessing = "N",
                 showwelcome = "Y", showprogress = "Y", questionindex = 0L, navigationdelay = 0L,
                 nokeyboard = "N", alloweditaftercompletion = "N")
  settings <- list(surveyls_survey_id = sid, surveyls_language = lang,
                   surveyls_title = as.character(instrument$meta$title %||% "Survey")[1],
                   surveyls_description = as.character(instrument$meta$description %||% "")[1],
                   surveyls_welcometext = "", surveyls_endtext = "", surveyls_url = "",
                   surveyls_urldescription = "", surveyls_email_invite_subj = "", surveyls_email_invite = "",
                   surveyls_email_remind_subj = "", surveyls_email_remind = "",
                   surveyls_email_register_subj = "", surveyls_email_register = "",
                   surveyls_email_confirm_subj = "", surveyls_email_confirm = "",
                   surveyls_dateformat = 6L, surveyls_numberformat = 0L)
  xml <- paste0(
    "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<document>",
    "<LimeSurveyDocType>Survey</LimeSurveyDocType><DBVersion>623</DBVersion>",
    "<languages><language>", lang, "</language></languages>",
    sframe_lss_table("answers", c("aid", "qid", "code", "sortorder", "assessment_value", "scale_id"), answers),
    sframe_lss_table("answer_l10ns", c("id", "aid", "answer", "language"), a_l10n),
    sframe_lss_table("groups", c("gid", "sid", "group_order", "randomization_group", "grelevance"), groups),
    sframe_lss_table("group_l10ns", c("id", "gid", "group_name", "description", "language"), group_l10n),
    sframe_lss_table("questions", qfields, questions),
    sframe_lss_table("subquestions", qfields, subq),
    sframe_lss_table("question_l10ns", c("id", "qid", "question", "help", "script", "language"), q_l10n),
    sframe_lss_table("question_attributes", c("qid", "attribute", "value", "language"), attrs),
    sframe_lss_table("surveys", names(survey), list(survey)),
    sframe_lss_table("surveys_languagesettings", names(settings), list(settings)),
    "</document>\n")
  writeLines(enc2utf8(xml), path, useBytes = TRUE)
  report <- sframe_platform_report(instrument, "limesurvey")
  sframe_platform_inform(report, "LimeSurvey", path)
  invisible(report)
}

# The surveyframe fields a platform cannot hold, as "sf:key=value" tokens
# kept in the file, so a reader gives them back. Values are percent-encoded,
# so a token holds no space and a comment holds no "--".
sframe_platform_tokens <- function(it, set = NULL, platform = "redcap", extra = list()) {
  enc <- function(v) gsub("-", "%2D", utils::URLencode(as.character(v), reserved = TRUE), fixed = TRUE)
  tok <- list(id = it$id, type = it$type, set = it$choice_set, scale = it$scale_id,
              reverse = if (isTRUE(it$reverse)) "TRUE", placeholder = it$placeholder)
  if (!is.null(set)) {
    codes <- sframe_platform_codes(set$values, platform)
    if (!identical(codes, as.character(set$values))) {
      tok$values <- paste(as.character(set$values), collapse = "\t")
    }
    if (is.integer(set$values) || is.numeric(set$values)) tok$numeric <- "TRUE"
    if (isTRUE(set$ordered)) tok$ordered <- "TRUE"
  }
  tok <- c(tok, extra)
  tok <- tok[!vapply(tok, function(v) is.null(v) || !length(v) || is.na(v[1]) || !nzchar(as.character(v[1])), logical(1))]
  paste0("sf:", names(tok), "=", vapply(tok, function(v) enc(as.character(v)[1]), ""), collapse = " ")
}

# The tokens back as a named list, from any text that holds them.
sframe_platform_parse_tokens <- function(x) {
  x <- as.character(x)[1]
  if (is.na(x)) return(list())
  m <- regmatches(x, gregexpr("sf:[a-z_]+=[^ \t<>\"]*", x))[[1]]
  if (!length(m)) return(list())
  keys <- sub("^sf:([a-z_]+)=.*$", "\\1", m)
  vals <- vapply(sub("^sf:[a-z_]+=", "", m), utils::URLdecode, "", USE.NAMES = FALSE)
  stats::setNames(as.list(vals), keys)
}
