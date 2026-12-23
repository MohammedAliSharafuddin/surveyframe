# R/platform_import.R
#
# Readers for 3 platforms: a REDCap data dictionary and a LimeSurvey survey
# structure (.lss) read as an instrument, and a REDCap, LimeSurvey or Kobo
# response export read against an instrument. A file surveyframe wrote keeps
# every id, code and label through the tokens export_redcap() and
# export_limesurvey() leave in it. A file made in the platform itself reads
# with names and codes taken from the platform.

sframe_platform_left_out <- function(id, type, reason) {
  data.frame(item_id = id, type = type, result = "left out", reason = reason,
             stringsAsFactors = FALSE)
}

# Choice values from their text: whole numbers when every code is one, or
# when the file says they were numbers.
sframe_platform_values <- function(codes, tokens) {
  if (!is.null(tokens$values)) codes <- strsplit(tokens$values, "\t", fixed = TRUE)[[1]]
  if (isTRUE(tokens$numeric == "TRUE") || all(grepl("^-?[0-9]+$", codes))) {
    num <- suppressWarnings(as.integer(codes))
    if (!anyNA(num)) return(num)
  }
  codes
}

# HTML as plain text: the surveyframe comment, tags and entities removed.
sframe_platform_plain <- function(x) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  x <- gsub("(?s)<!--.*?-->", "", x, perl = TRUE)
  x <- gsub("<br */?>", "\n", x, ignore.case = TRUE)
  x <- gsub("<[^>]+>", "", x)
  x <- gsub("&lt;", "<", x, fixed = TRUE)
  x <- gsub("&gt;", ">", x, fixed = TRUE)
  x <- gsub("&quot;", "\"", x, fixed = TRUE)
  x <- gsub("&#39;", "'", x, fixed = TRUE)
  x <- gsub("&nbsp;", " ", x, fixed = TRUE)
  x <- gsub("&amp;", "&", x, fixed = TRUE)
  trimws(x)
}

# A set of components put together as an instrument, keeping the first
# choice set of each id.
sframe_platform_instrument <- function(title, items, sets, branches, report, description = NULL,
                                       scales = NULL) {
  set_ids <- vapply(sets, function(s) as.character(s$id), "")
  sets <- sets[!duplicated(set_ids)]
  # A file surveyframe wrote carries each scale whole (sframe_platform_scale_tokens()).
  # Otherwise a scale's members carry its id, so the scale is rebuilt from
  # them, scored by the mean, and the report says its label and rule are lost.
  sid <- vapply(items, function(it) as.character(it$scale_id %||% NA_character_)[1], "")
  if (length(scales)) {
    sid <- character(0)
  } else if (any(!is.na(sid))) {
    lost <- unique(sid[!is.na(sid)])
    report <- rbind(report, data.frame(item_id = lost, type = "scale", result = "approximated",
      reason = "Rebuilt from its items, scored by the mean. Its label, scoring method and minimum valid count were not in the file.",
      stringsAsFactors = FALSE))
  }
  scales <- c(scales, lapply(unique(sid[!is.na(sid)]), function(s) {
    members <- items[!is.na(sid) & sid == s]
    ids <- vapply(members, function(it) as.character(it$id), "")
    rev <- ids[vapply(members, function(it) isTRUE(it$reverse), logical(1))]
    sframe_scale(s, gsub("_", " ", s), ids, reverse_items = if (length(rev)) rev)
  }))
  ins <- sframe_instrument(title = title, description = description,
                           components = c(sets, items, scales, branches))
  attr(ins, "sframe_platform_report") <- report
  ins
}

`%|NA|%` <- function(a, b) ifelse(is.na(a), b, a)

# The reader's lookup for sframe_platform_parse_logic(): what each name in
# the file stands for, and each item's choice codes with their values.
sframe_platform_lookup <- function(field_to_id, row_to_id, option_to, code_maps) {
  list(
    field = field_to_id,
    row = row_to_id,
    option = function(field, option) option_to(field, option),
    decode = function(id, code) {
      m <- code_maps[[id]]
      if (is.null(m)) return(code)
      hit <- match(tolower(code), tolower(m$codes))
      if (is.na(hit)) code else as.character(m$values[hit])
    })
}

# The rules read back from each item's logic, and a report row for each
# condition that could not be read.
sframe_platform_read_rules <- function(pending, lookup, platform) {
  branches <- list(); report <- list()
  for (id in names(pending)) {
    r <- sframe_platform_parse_logic(pending[[id]], id, lookup, platform)
    branches <- c(branches, r$rules)
    for (l in r$lost) {
      report[[length(report) + 1L]] <- data.frame(item_id = id, type = "branching", result = "left out",
        reason = sprintf("The condition %s has a form surveyframe cannot read as a rule.", l),
        stringsAsFactors = FALSE)
    }
  }
  list(branches = branches, report = report)
}

#' Read a questionnaire from REDCap or LimeSurvey
#'
#' `read_redcap_dictionary()` reads a REDCap data dictionary (CSV) and
#' `read_limesurvey()` a LimeSurvey survey structure (`.lss`), each as an
#' `sframe` instrument. A file written by [export_redcap()] or
#' [export_limesurvey()] gives back its surveyframe ids, item types, choice
#' codes and labels. A file made in the platform takes its names and codes
#' from there.
#'
#' Fields the instrument cannot hold, such as a REDCap calculated field or
#' file upload, are left out and listed in the attribute
#' `"sframe_platform_report"`, and named in a message.
#'
#' @param path The file to read.
#' @param title The instrument's title. Defaults to the form name (REDCap) or
#'   the survey title (LimeSurvey).
#'
#' @return An `sframe` object.
#' @export
#' @family Platform functions
#' @seealso [read_platform_responses()]
#' @examples
#' ins <- read_sframe(system.file("extdata", "surveyframe_input_types_demo.sframe",
#'                                package = "surveyframe"))
#' f <- tempfile(fileext = ".csv")
#' export_redcap(ins, f)
#' back <- read_redcap_dictionary(f)
#' length(back$items)
#' if (requireNamespace("xml2", quietly = TRUE)) {
#'   g <- tempfile(fileext = ".lss")
#'   export_limesurvey(ins, g)
#'   length(read_limesurvey(g)$items)
#' }
read_redcap_dictionary <- function(path, title = NULL) {
  if (!file.exists(path)) {
    sframe_abort_import(paste0("Data dictionary not found: '", path, "'."), path = path)
  }
  dd <- utils::read.csv(path, colClasses = "character", check.names = FALSE,
                        na.strings = character(0), encoding = "UTF-8")
  if (ncol(dd) < 6) {
    sframe_abort_import("This file has fewer than 6 columns, so it is not a REDCap data dictionary.", path = path)
  }
  col <- function(k) if (ncol(dd) >= k) dd[[k]] else rep("", nrow(dd))
  name <- col(1); form <- col(2); header <- col(3); ftype <- tolower(col(4)); label <- col(5)
  choices <- col(6); note <- col(7); vtype <- col(8); vmin <- col(9); vmax <- col(10)
  logic <- col(12); required <- tolower(col(13)) == "y"; mgroup <- col(16); annotation <- col(18)
  tokens <- lapply(annotation, sframe_platform_parse_tokens)
  items <- list(); sets <- list(); report <- list(); pending_logic <- list()
  id_of <- character(0); code_maps <- list(); checkbox <- character(0); scales <- list()
  parse_choices <- function(s) {
    parts <- trimws(strsplit(s, "|", fixed = TRUE)[[1]])
    parts <- parts[nzchar(parts)]
    list(codes = trimws(sub(",.*$", "", parts)), labels = trimws(sub("^[^,]*,", "", parts)))
  }
  add_set <- function(id, tok, ch, item_id) {
    vals <- sframe_platform_values(ch$codes, tok)
    sets[[length(sets) + 1L]] <<- sframe_choice_set(id, vals, ch$labels, ordered = isTRUE(tok$ordered == "TRUE"))
    code_maps[[item_id]] <<- list(codes = ch$codes, values = vals)
  }
  matrix_done <- character(0)
  sec_k <- 0L
  num <- function(v) if (nzchar(v)) as.numeric(v)
  for (i in seq_len(nrow(dd))) {
    tok <- tokens[[i]]
    if (i == 1 && name[i] == "record_id" && is.null(tok$id)) {
      title <- title %||% tok$title
      for (k in grep("^scale_[0-9]+$", names(tok), value = TRUE)) {
        scales[[length(scales) + 1L]] <- sframe_platform_scale_from_token(tok[[k]])
      }
      next
    }
    if (nzchar(header[i])) {
      sec_k <- sec_k + 1L
      items[[length(items) + 1L]] <- sframe_item(tok$section %||% paste0("section_", sec_k),
                                                 sframe_platform_plain(header[i]), "section_break",
                                                 section_intro = tok$intro)
    }
    type <- tok$type %||% switch(ftype[i],
      radio = , dropdown = , yesno = , truefalse = "single_choice",
      checkbox = "multiple_choice", notes = "textarea", slider = "slider",
      descriptive = "text_block",
      text = if (grepl("^date", vtype[i])) "date" else if (vtype[i] %in% c("integer", "number")) "numeric" else "text",
      NA_character_)
    id <- tok$id %||% name[i]
    id_of[name[i]] <- id
    if (is.na(type)) {
      report[[length(report) + 1L]] <- sframe_platform_left_out(id, ftype[i], paste0("REDCap's ", ftype[i], " field has no surveyframe item type."))
      next
    }
    lab <- sframe_platform_plain(label[i])
    help <- if (nzchar(note[i])) note[i]
    if (type == "matrix" || (nzchar(mgroup[i]) && is.null(tok$type))) {
      mid <- if (type == "matrix") id else mgroup[i]
      if (mid %in% matrix_done) next
      matrix_done <- c(matrix_done, mid)
      rows_i <- which(vapply(tokens, function(t) identical(t$id, mid) && identical(t$type, "matrix"), logical(1)) |
                        (mgroup == mgroup[i] & nzchar(mgroup[i])))
      mrows <- vapply(rows_i, function(r) tokens[[r]]$row %||% sframe_platform_plain(label[r]), "")
      set_id <- tok$set %||% paste0(mid, "_choices")
      add_set(set_id, tok, parse_choices(choices[i]), mid)
      items[[length(items) + 1L]] <- sframe_item(mid, tok$matrix_label %||% lab, "matrix", required = required[i],
                                                 choice_set = set_id, matrix_items = mrows, help = help)
      if (nzchar(logic[i])) pending_logic[[mid]] <- logic[i]
      next
    }
    set_id <- NULL
    if (type %in% c("single_choice", "likert", "multiple_choice", "ranking")) {
      ch <- if (ftype[i] == "yesno") list(codes = c("1", "0"), labels = c("Yes", "No"))
            else if (ftype[i] == "truefalse") list(codes = c("1", "0"), labels = c("True", "False"))
            else parse_choices(choices[i])
      set_id <- tok$set %||% paste0(id, "_choices")
      add_set(set_id, tok, ch, id)
      if (ftype[i] == "checkbox") checkbox <- c(checkbox, name[i])
    }
    if (type == "rating") {
      k <- as.integer(tok$rating_max %||% length(parse_choices(choices[i])$codes))
      code_maps[[id]] <- list(codes = as.character(seq_len(k)), values = seq_len(k))
    }
    item <- switch(type,
      rating = sframe_item(id, lab, "rating", required = required[i], help = help,
                           rating_max = as.integer(tok$rating_max %||% length(parse_choices(choices[i])$codes))),
      slider = sframe_item(id, lab, "slider", required = required[i], help = help,
                           slider_min = num(vmin[i]) %||% 0, slider_max = num(vmax[i]) %||% 100,
                           slider_step = if (!is.null(tok$step)) as.numeric(tok$step)),
      numeric = sframe_item(id, lab, "numeric", required = required[i], help = help,
                            slider_min = num(vmin[i]), slider_max = num(vmax[i])),
      date = sframe_item(id, lab, "date", required = required[i], help = help,
                         date_min = if (nzchar(vmin[i])) vmin[i], date_max = if (nzchar(vmax[i])) vmax[i]),
      text_block = sframe_item(id, lab, "text_block"),
      sframe_item(id, lab, type, required = required[i], choice_set = set_id, help = help,
                  scale_id = tok$scale, reverse = isTRUE(tok$reverse == "TRUE"),
                  placeholder = tok$placeholder))
    items[[length(items) + 1L]] <- item
    if (nzchar(logic[i])) pending_logic[[id]] <- logic[i]
  }
  lookup <- sframe_platform_lookup(
    field_to_id = id_of, row_to_id = character(0),
    option_to = function(field, option) {
      if (!field %in% checkbox || is.null(option)) return(NULL)
      list(id = id_of[[field]], code = option)
    },
    code_maps = code_maps)
  read <- sframe_platform_read_rules(pending_logic, lookup, "redcap")
  branches <- read$branches
  report <- c(report, read$report)
  report <- if (length(report)) do.call(rbind, report) else sframe_platform_report(list(items = list()), "redcap")
  if (nrow(report)) {
    rlang::inform(c("Some fields were left out:", stats::setNames(paste0(report$item_id, ": ", report$reason), rep("!", nrow(report)))),
                  class = "sframe_platform_import")
  }
  title <- title %||% (if (length(form) && nzchar(form[1])) gsub("_", " ", form[1]) else "REDCap instrument")
  sframe_platform_instrument(title, items, sets, branches, report, scales = scales)
}

# The rows of 1 table of an .lss document as a data frame of text.
sframe_lss_read_table <- function(doc, name) {
  rows <- xml2::xml_find_all(doc, paste0("/document/", name, "/rows/row"))
  if (!length(rows)) return(NULL)
  recs <- lapply(rows, function(r) {
    kids <- xml2::xml_children(r)
    stats::setNames(xml2::xml_text(kids), xml2::xml_name(kids))
  })
  keys <- unique(unlist(lapply(recs, names)))
  out <- as.data.frame(lapply(keys, function(k) vapply(recs, function(r) if (k %in% names(r)) r[[k]] else "", "")),
                       stringsAsFactors = FALSE)
  names(out) <- keys
  out
}

#' @rdname read_redcap_dictionary
#' @export
read_limesurvey <- function(path, title = NULL) {
  rlang::check_installed("xml2", reason = "to read a LimeSurvey .lss file.")
  if (!file.exists(path)) {
    sframe_abort_import(paste0("LimeSurvey file not found: '", path, "'."), path = path)
  }
  doc <- xml2::read_xml(path)
  if (!identical(xml2::xml_text(xml2::xml_find_first(doc, "/document/LimeSurveyDocType")), "Survey")) {
    sframe_abort_import("This file is not a LimeSurvey survey structure (.lss).", path = path)
  }
  tab <- function(n) sframe_lss_read_table(doc, n)
  q <- tab("questions"); sq <- tab("subquestions"); ql <- tab("question_l10ns")
  an <- tab("answers"); al <- tab("answer_l10ns"); g <- tab("groups"); gl <- tab("group_l10ns")
  qa <- tab("question_attributes"); ls <- tab("surveys_languagesettings")
  lang <- xml2::xml_text(xml2::xml_find_first(doc, "/document/languages/language"))
  pick_lang <- function(d) if (!is.null(d) && "language" %in% names(d)) d[d$language %in% c(lang, ""), , drop = FALSE] else d
  # Before LimeSurvey 4 the text sat in the main tables, 1 row per language.
  if (is.null(ql) && !is.null(q) && "question" %in% names(q)) {
    q <- pick_lang(q); ql <- q[, intersect(c("qid", "question", "help"), names(q)), drop = FALSE]
    if (!is.null(sq)) { sq <- pick_lang(sq); ql <- rbind(ql, sq[, names(ql), drop = FALSE]) }
  } else ql <- pick_lang(ql)
  if (is.null(al) && !is.null(an) && "answer" %in% names(an)) {
    an <- pick_lang(an); an$aid <- an$aid %||% seq_len(nrow(an))
    al <- data.frame(aid = an$aid, answer = an$answer, stringsAsFactors = FALSE)
  } else al <- pick_lang(al)
  if (is.null(gl) && !is.null(g) && "group_name" %in% names(g)) {
    g <- pick_lang(g); gl <- g[, intersect(c("gid", "group_name", "description"), names(g)), drop = FALSE]
  } else gl <- pick_lang(gl)
  if (is.null(q)) sframe_abort_import("This .lss file holds no questions.", path = path)
  if (is.null(sq)) sq <- q[0, , drop = FALSE]
  text_of <- function(id) { r <- ql[ql$qid == id, , drop = FALSE]; if (nrow(r)) r$question[1] else "" }
  help_of <- function(id) { r <- ql[ql$qid == id, , drop = FALSE]; if (nrow(r) && "help" %in% names(r) && nzchar(r$help[1])) sframe_platform_plain(r$help[1]) }
  attr_of <- function(id, a) {
    if (is.null(qa)) return(NULL)
    r <- qa[qa$qid == id & qa$attribute == a, , drop = FALSE]
    if (nrow(r) && nzchar(r$value[1])) r$value[1]
  }
  answers_of <- function(id) {
    r <- an[an$qid == id, , drop = FALSE]
    if (!is.null(r$scale_id)) r <- r[r$scale_id %in% c("0", ""), , drop = FALSE]
    r <- r[order(as.numeric(r$sortorder)), , drop = FALSE]
    lab <- vapply(r$aid, function(a) { x <- al$answer[al$aid == a]; if (length(x)) sframe_platform_plain(x[1]) else "" }, "")
    list(codes = r$code, labels = lab)
  }
  subs_of <- function(id) {
    r <- sq[sq$parent_qid == id, , drop = FALSE]
    if (!is.null(r$scale_id)) r <- r[r$scale_id %in% c("0", ""), , drop = FALSE]
    r[order(as.numeric(r$question_order)), , drop = FALSE]
  }
  g <- g[order(as.numeric(g$group_order)), , drop = FALSE]
  items <- list(); sets <- list(); report <- list(); branches <- list(); code_to_id <- character(0)
  rels <- list(); code_maps <- list(); subcodes <- list()
  stok <- if (!is.null(ls) && nrow(pick_lang(ls))) sframe_platform_parse_tokens(pick_lang(ls)$surveyls_description[1]) else list()
  scales <- lapply(stok[grep("^scale_[0-9]+$", names(stok))], sframe_platform_scale_from_token)
  for (gi in seq_len(nrow(g))) {
    gr <- gl[gl$gid == g$gid[gi], , drop = FALSE]
    gtok <- sframe_platform_parse_tokens(if (nrow(gr)) gr$description[1] else "")
    if (gi > 1 || !is.null(gtok$section)) {
      intro <- if (nrow(gr)) sframe_platform_plain(gr$description[1]) else ""
      items[[length(items) + 1L]] <- sframe_item(gtok$section %||% paste0("section_", g$gid[gi]),
                                                 if (nrow(gr)) gr$group_name[1] else paste("Section", gi),
                                                 "section_break", section_intro = if (nzchar(intro)) intro)
    }
    qs <- q[q$gid == g$gid[gi] & q$parent_qid %in% c("0", ""), , drop = FALSE]
    qs <- qs[order(as.numeric(qs$question_order)), , drop = FALSE]
    for (k in seq_len(nrow(qs))) {
      qq <- qs[k, ]
      raw <- text_of(qq$qid)
      tok <- sframe_platform_parse_tokens(raw)
      id <- tok$id %||% qq$title
      code_to_id[qq$title] <- id
      lab <- sframe_platform_plain(raw)
      req <- identical(qq$mandatory, "Y")
      help <- help_of(qq$qid)
      ltype <- qq$type
      # Each type letter gets a prefix: a bare E would match switch()'s own
      # EXPR argument.
      key <- paste0("t_", ltype)
      type <- tok$type %||% switch(key,
        t_L = , "t_!" = , t_5 = , t_Y = , t_O = "single_choice", t_M = , t_P = "multiple_choice",
        t_F = , t_A = , t_B = , t_C = , t_E = , t_H = "matrix", t_N = if (identical(attr_of(qq$qid, "slider_layout"), "1")) "slider" else "numeric",
        t_S = "text", t_T = , t_U = "textarea", t_D = "date", t_X = "text_block", t_R = "ranking", NA_character_)
      if (is.na(type)) {
        report[[length(report) + 1L]] <- sframe_platform_left_out(id, ltype, paste0("LimeSurvey question type ", ltype, " has no surveyframe item type."))
        next
      }
      set_id <- NULL
      ch <- NULL
      if (type %in% c("single_choice", "likert", "multiple_choice", "ranking", "matrix")) {
        ch <- switch(key,
          t_5 = list(codes = as.character(1:5), labels = as.character(1:5)),
          t_Y = list(codes = c("Y", "N"), labels = c("Yes", "No")),
          t_A = list(codes = as.character(1:5), labels = as.character(1:5)),
          t_B = list(codes = as.character(1:10), labels = as.character(1:10)),
          t_C = list(codes = c("Y", "U", "N"), labels = c("Yes", "Uncertain", "No")),
          t_E = list(codes = c("I", "S", "D"), labels = c("Increase", "Same", "Decrease")),
          t_M = , t_P = { s <- subs_of(qq$qid); list(codes = if (is.null(tok$values)) sub("^SQ", "", s$title) else s$title,
                                                labels = vapply(s$qid, function(x) sframe_platform_plain(text_of(x)), "")) },
          answers_of(qq$qid))
        set_id <- tok$set %||% paste0(id, "_choices")
        if (length(ch$codes)) {
          vals <- sframe_platform_values(ch$codes, tok)
          sets[[length(sets) + 1L]] <- sframe_choice_set(set_id, vals, ch$labels,
                                                         ordered = isTRUE(tok$ordered == "TRUE"))
          code_maps[[id]] <- list(codes = ch$codes, values = vals)
        }
        if (key %in% c("t_M", "t_P", "t_F", "t_A", "t_B", "t_C", "t_E", "t_H")) {
          s_ <- subs_of(qq$qid)
          subcodes[[qq$title]] <- list(id = id, titles = s_$title,
            codes = if (key %in% c("t_M", "t_P")) ch$codes else NULL,
            kind = if (key %in% c("t_M", "t_P")) "option" else "row")
        }
      }
      if (type == "rating") {
        k <- as.integer(tok$rating_max %||% length(answers_of(qq$qid)$codes))
        code_maps[[id]] <- list(codes = as.character(seq_len(k)), values = seq_len(k))
      }
      num <- function(v) if (!is.null(v)) as.numeric(v)
      item <- switch(type,
        rating = sframe_item(id, lab, "rating", required = req, help = help,
                             rating_max = as.integer(tok$rating_max %||% length(answers_of(qq$qid)$codes))),
        matrix = { s <- subs_of(qq$qid)
          sframe_item(id, lab, "matrix", required = req, help = help, choice_set = set_id,
                      matrix_items = vapply(s$qid, function(x) sframe_platform_plain(text_of(x)), "")) },
        slider = sframe_item(id, lab, "slider", required = req, help = help,
                             slider_min = num(attr_of(qq$qid, "slider_min")) %||% 0,
                             slider_max = num(attr_of(qq$qid, "slider_max")) %||% 100,
                             slider_step = num(tok$step)),
        numeric = sframe_item(id, lab, "numeric", required = req, help = help,
                              slider_min = num(attr_of(qq$qid, "min_num_value_n")),
                              slider_max = num(attr_of(qq$qid, "max_num_value_n"))),
        date = sframe_item(id, lab, "date", required = req, help = help,
                           date_min = attr_of(qq$qid, "date_min"), date_max = attr_of(qq$qid, "date_max")),
        text_block = sframe_item(id, lab, "text_block"),
        sframe_item(id, lab, type, required = req, choice_set = set_id, help = help,
                    scale_id = tok$scale, reverse = isTRUE(tok$reverse == "TRUE"), placeholder = tok$placeholder))
      items[[length(items) + 1L]] <- item
      if (!is.null(qq$relevance) && nzchar(qq$relevance) && qq$relevance != "1") rels[[id]] <- qq$relevance
    }
  }
  lookup <- sframe_platform_lookup(
    field_to_id = code_to_id, row_to_id = character(0),
    option_to = function(field, option) {
      for (qc in names(subcodes)) {
        sc <- subcodes[[qc]]
        hit <- match(field, paste0(qc, "_", sc$titles))
        if (!is.na(hit)) {
          return(list(id = sc$id, kind = sc$kind,
                      code = if (sc$kind == "option") sc$codes[hit] else sc$titles[hit]))
        }
      }
      NULL
    },
    code_maps = code_maps)
  read <- sframe_platform_read_rules(rels, lookup, "limesurvey")
  branches <- read$branches
  report <- c(report, read$report)
  report <- if (length(report)) do.call(rbind, report) else sframe_platform_report(list(items = list()), "limesurvey")
  if (nrow(report)) {
    rlang::inform(c("Some questions were left out:", stats::setNames(paste0(report$item_id, ": ", report$reason), rep("!", nrow(report)))),
                  class = "sframe_platform_import")
  }
  ls <- pick_lang(ls)
  title <- title %||% (if (!is.null(ls) && nrow(ls)) ls$surveyls_title[1] else "LimeSurvey instrument")
  desc <- if (!is.null(ls) && nrow(ls) && nzchar(ls$surveyls_description[1])) sframe_platform_plain(ls$surveyls_description[1])
  sframe_platform_instrument(title, items, sets, branches, report, description = desc, scales = scales)
}

#' Read a REDCap, LimeSurvey or Kobo response export
#'
#' Reads the responses a platform exports and matches them to the
#' instrument's columns, then reads them with [read_responses()], so the
#' same checks run as on any surveyframe CSV.
#'
#' * REDCap: the records export as raw data (CSV). Variable names are matched
#'   through the names [export_redcap()] gives each item, and a checkbox's
#'   `name___code` columns become the instrument's `id__value` columns.
#'   REDCap's CSV export turns a line break inside an answer into spaces, so
#'   an open answer arrives with its lines joined.
#' * LimeSurvey: the responses export as a CSV with question codes as
#'   headings and answer codes as values. Codes are matched through the
#'   names [export_limesurvey()] gives each item, and answer codes are turned
#'   back into the instrument's values.
#' * Kobo: the data export as a CSV with XML names as headings. A group's
#'   path in front of a name (`group/question`) is dropped, and a select
#'   multiple question reads from its `question/choice` columns or its
#'   space-separated codes. The form's names have to be the instrument's
#'   item ids.
#'
#' The platform's own columns (record ids, timestamps, completion flags) are
#' kept as metadata: `respondent_id`, `started_at` and `submitted_at` where
#' the platform has them.
#'
#' @param x A path to the exported CSV, or a data frame read from it.
#' @param instrument The `sframe` object the survey was built from.
#' @param platform One of `"redcap"`, `"limesurvey"` or `"kobo"`.
#' @param ... Passed to [read_responses()], such as `strict` or `values`.
#'
#' @return The data frame [read_responses()] returns.
#' @export
#' @family Platform functions
#' @examples
#' ins <- sframe_instrument("Visit", components = list(
#'   sframe_choice_set("yn", c("yes", "no"), c("Yes", "No")),
#'   sframe_item("returning", "Have you visited before?", "single_choice",
#'               choice_set = "yn")))
#' # A REDCap records export, as raw data
#' rc <- data.frame(record_id = c("1", "2"), returning = c("yes", "no"))
#' read_platform_responses(rc, ins, "redcap")
read_platform_responses <- function(x, instrument, platform = c("redcap", "limesurvey", "kobo"), ...) {
  sframe_check_instrument(instrument)
  platform <- match.arg(platform)
  if (is.character(x)) {
    if (!file.exists(x)) sframe_abort_import(paste0("Response file not found: '", x, "'."), path = x)
    x <- utils::read.csv(x, colClasses = "character", check.names = FALSE, na.strings = character(0),
                         sep = sframe_resolve_delim(x), encoding = "UTF-8")
  }
  if (!is.data.frame(x)) {
    rlang::abort("`x` must be a path to a CSV file or a data frame.", class = "sframe_error")
  }
  names(x) <- sframe_strip_bom(names(x))
  out <- switch(platform,
    redcap = sframe_from_redcap(x, instrument),
    limesurvey = sframe_from_limesurvey(x, instrument),
    kobo = sframe_from_kobo(x, instrument))
  meta <- intersect(c("started_at", "submitted_at"), names(out$data))
  read_responses(out$data, instrument, respondent_id = "respondent_id",
                 meta_cols = c(meta, out$meta), ...)
}

# Each answerable item with its platform name, choice set and codes.
sframe_platform_items <- function(instrument, platform) {
  nm <- sframe_platform_names(instrument, platform)
  lapply(seq_along(instrument$items %||% list()), function(i) {
    it <- instrument$items[[i]]
    id <- nm$ids[i]
    list(item = it, name = nm$field[[id]], rows = nm$rows[[id]], options = nm$options[[id]],
         set = nm$set[[id]], codes = nm$codes[[id]])
  })
}

sframe_platform_decode <- function(v, codes, values) {
  v <- as.character(v)
  hit <- match(v, codes)
  out <- ifelse(is.na(hit), v, as.character(values)[hit])
  out[is.na(v) | !nzchar(trimws(v))] <- NA_character_
  out
}

sframe_from_redcap <- function(x, instrument) {
  out <- data.frame(respondent_id = if ("record_id" %in% names(x)) x$record_id else as.character(seq_len(nrow(x))),
                    stringsAsFactors = FALSE)
  used <- "record_id"
  for (p in sframe_platform_items(instrument, "redcap")) {
    it <- p$item; id <- as.character(it$id); type <- as.character(it$type)
    if (type %in% c("section_break", "text_block", "pairwise_comparison", "criteria_weight", "ranking")) next
    if (type == "multiple_choice" && !is.null(p$set)) {
      for (k in seq_along(p$codes)) {
        col <- paste0(p$name, "___", p$options[k])
        if (col %in% names(x)) {
          out[[paste0(id, "__", p$set$values[k])]] <- x[[col]]
          used <- c(used, col)
        }
      }
    } else if (type == "matrix") {
      mrows <- as.character(it$matrix_items %||% character(0))
      rn <- p$rows
      for (k in seq_along(mrows)) {
        if (rn[k] %in% names(x)) {
          out[[paste0(id, "__", mrows[k])]] <- sframe_platform_decode(x[[rn[k]]], p$codes, p$set$values)
          used <- c(used, rn[k])
        }
      }
    } else if (p$name %in% names(x)) {
      v <- x[[p$name]]
      if (!is.null(p$set)) v <- sframe_platform_decode(v, p$codes, p$set$values)
      out[[id]] <- v
      used <- c(used, p$name)
    }
  }
  # REDCap's own columns are kept as metadata.
  ts <- grep("_timestamp$", names(x), value = TRUE)
  if (length(ts)) { out$submitted_at <- x[[ts[1]]]; used <- c(used, ts[1]) }
  extra <- setdiff(names(x), used)
  for (e in extra) out[[e]] <- x[[e]]
  list(data = out, meta = extra)
}

sframe_from_limesurvey <- function(x, instrument) {
  # A heading "code[sub]" also reads as "code_sub" or "code.sub" in some
  # export settings.
  key <- function(n) gsub("[^A-Za-z0-9]", "", n)
  nk <- key(names(x))
  col_of <- function(...) { want <- key(paste0(...)); hit <- match(want, nk); if (is.na(hit)) NULL else names(x)[hit] }
  idcol <- col_of("id")
  out <- data.frame(respondent_id = if (!is.null(idcol)) x[[idcol]] else as.character(seq_len(nrow(x))),
                    stringsAsFactors = FALSE)
  used <- idcol
  if (!is.null(c1 <- col_of("startdate"))) { out$started_at <- x[[c1]]; used <- c(used, c1) }
  if (!is.null(c2 <- col_of("submitdate"))) { out$submitted_at <- x[[c2]]; used <- c(used, c2) }
  for (p in sframe_platform_items(instrument, "limesurvey")) {
    it <- p$item; id <- as.character(it$id); type <- as.character(it$type)
    # A text display question still has a column in LimeSurvey's export,
    # always empty.
    if (type == "text_block" && !is.null(col <- col_of(p$name))) used <- c(used, col)
    if (type %in% c("section_break", "text_block", "pairwise_comparison", "criteria_weight")) next
    if (type == "multiple_choice" && !is.null(p$set)) {
      for (k in seq_along(p$codes)) {
        col <- col_of(p$name, p$options[k])
        if (!is.null(col)) {
          v <- x[[col]]
          out[[paste0(id, "__", p$set$values[k])]] <- ifelse(is.na(v) | !nzchar(v), "0", ifelse(v %in% c("Y", "1"), "1", "0"))
          used <- c(used, col)
        }
      }
    } else if (type == "matrix") {
      mrows <- as.character(it$matrix_items %||% character(0))
      for (k in seq_along(mrows)) {
        col <- col_of(p$name, p$rows[k])
        if (!is.null(col)) {
          out[[paste0(id, "__", mrows[k])]] <- sframe_platform_decode(x[[col]], p$codes, p$set$values)
          used <- c(used, col)
        }
      }
    } else if (type == "ranking" && !is.null(p$set)) {
      # LimeSurvey stores the option at each rank. The instrument stores the
      # rank of each option.
      ranks <- lapply(seq_along(p$codes), function(r) { col <- col_of(p$name, r); used <<- c(used, col); if (is.null(col)) rep(NA_character_, nrow(x)) else x[[col]] })
      for (k in seq_along(p$codes)) {
        rk <- vapply(seq_len(nrow(x)), function(i) {
          at <- which(vapply(ranks, function(r) identical(r[i], p$codes[k]), logical(1)))
          if (length(at)) as.character(at[1]) else NA_character_
        }, "")
        out[[paste0(id, "__", p$set$values[k])]] <- rk
      }
    } else if (!is.null(col <- col_of(p$name))) {
      v <- x[[col]]
      if (!is.null(p$set)) v <- sframe_platform_decode(v, p$codes, p$set$values)
      # LimeSurvey stores a date as a date and time at midnight.
      if (type == "date") v <- sub("[ T]00:00(:00)?$", "", v)
      out[[id]] <- v
      used <- c(used, col)
    }
  }
  extra <- setdiff(names(x), used)
  for (e in extra) out[[e]] <- x[[e]]
  list(data = out, meta = extra)
}

sframe_from_kobo <- function(x, instrument) {
  short <- sub("^.*/", "", names(x))
  # A select multiple's choice columns keep their question in front:
  # "group/q/choice" is q's choice.
  parts <- strsplit(names(x), "/", fixed = TRUE)
  idcol <- intersect(c("_uuid", "_id", "meta/instanceID"), names(x))[1]
  out <- data.frame(respondent_id = if (!is.na(idcol)) x[[idcol]] else as.character(seq_len(nrow(x))),
                    stringsAsFactors = FALSE)
  used <- if (!is.na(idcol)) idcol else character(0)
  if ("start" %in% short) { c1 <- names(x)[match("start", short)]; out$started_at <- x[[c1]]; used <- c(used, c1) }
  sub_col <- intersect(c("end", "_submission_time"), short)[1]
  if (!is.na(sub_col)) { c2 <- names(x)[match(sub_col, short)]; out$submitted_at <- x[[c2]]; used <- c(used, c2) }
  for (it in instrument$items %||% list()) {
    id <- as.character(it$id); type <- as.character(it$type)
    if (type %in% c("section_break", "text_block")) next
    set <- sframe_item_choices(instrument, it)
    if (type == "multiple_choice" && !is.null(set)) {
      whole <- names(x)[short == id]
      for (v in as.character(set$values)) {
        col <- names(x)[vapply(parts, function(p) length(p) >= 2 && p[length(p) - 1] == id && p[length(p)] == v, logical(1))]
        target <- paste0(id, "__", v)
        if (length(col)) { out[[target]] <- x[[col[1]]]; used <- c(used, col[1]) }
        else if (length(whole)) {
          picks <- strsplit(trimws(x[[whole[1]]]), "\\s+")
          out[[target]] <- ifelse(is.na(x[[whole[1]]]) | !nzchar(trimws(x[[whole[1]]])), NA_character_,
                                  ifelse(vapply(picks, function(p) v %in% p, logical(1)), "1", "0"))
        }
      }
      used <- c(used, whole)
    } else {
      cols <- names(x)[short == id]
      if (length(cols)) { out[[id]] <- x[[cols[1]]]; used <- c(used, cols[1]) }
      # Expanded columns already named as the instrument names them.
      exp <- names(x)[startsWith(short, paste0(id, "__"))]
      for (e in exp) { out[[sub("^.*/", "", e)]] <- x[[e]]; used <- c(used, e) }
    }
  }
  extra <- setdiff(names(x), used)
  for (e in extra) out[[e]] <- x[[e]]
  list(data = out, meta = extra)
}
