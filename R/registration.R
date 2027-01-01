# R/registration.R
#
# Registration answers: the instrument's study, plan and preregistration
# fields written as answers to 1 registry's questions, ready to paste into
# its form. The .sframe stays registry-neutral; each registry is a profile in
# inst/extdata/registries.json, mapping its questions onto neutral concepts:
# the preregistration fields (R/study.R) and concepts derived from the file
# (measured variables, indices, models, inference criteria, exclusions,
# missing-data rules). A profile records the template version and the date
# it was checked against the live form.

#' Answers for a registry's preregistration form
#'
#' Writes the instrument's study, analysis plan and preregistration fields
#' as answers to a registry's questions, in the registry's own order, so
#' each can be pasted into the form. The `.sframe` file stays the same
#' whichever registry is chosen: the registry is only a way of arranging
#' the answers.
#'
#' * `"generic"`: every field, under surveyframe's own headings, for any
#'   registry or an ethics application.
#' * `"osf"`: the 29 questions of the OSF Preregistration template (6 of them
#'   metadata), in its sections. Questions OSF answers with a choice (study type, foreknowledge
#'   of the data, causal interpretation, blinding) show the instrument's text
#'   to choose by.
#' * `"aspredicted"`: AsPredicted's 8 questions and its title.
#'
#' Answers the file can give are built from it: the hypotheses from the plan
#' research questions, the measured variables from the items, the indices from the
#' scales, the statistical models from the plan and the models, the
#' inference criteria from each research question's significance level and decision
#' rule, and exclusions from the data quality question's rules and the
#' attention checks. A question the file
#' cannot answer reads "Not specified", with where to add it. The
#' instrument's SHA-256 hash is at the top, and surveyframe and R are cited
#' with a reference list at the end.
#'
#' @param instrument An `sframe` object.
#' @param registry `"generic"` (the default), `"osf"` or `"aspredicted"`.
#' @param output_file Character or `NULL`. Where to write the answers. With
#'   `NULL` nothing is written and the answers are returned.
#' @param format `"docx"` (the default), `"md"`, `"html"` or `"pdf"`, used
#'   when `output_file` is given. Word and PDF need Quarto.
#' @return With `output_file = NULL`, a data frame with 1 row per question:
#'   `section`, `question`, `asks` and `answer`. Otherwise the path to the
#'   file written, invisibly.
#' @export
#' @family Report functions
#' @examples
#' ins <- sframe_demo("first_survey")$instrument
#' ans <- sframe_registration_answers(ins, "aspredicted")
#' ans[, c("question", "answer")]
#' out <- sframe_registration_answers(ins, "osf",
#'                                    output_file = tempfile(fileext = ".md"),
#'                                    format = "md")
sframe_registration_answers <- function(instrument,
                                        registry = c("generic", "osf", "aspredicted"),
                                        output_file = NULL,
                                        format = c("docx", "md", "html", "pdf")) {
  sframe_check_instrument(instrument)
  registry <- rlang::arg_match(registry)
  format <- rlang::arg_match(format)
  prof <- sframe_registry_profiles()[[registry]]
  concepts <- sframe_registration_concepts(instrument)
  rows <- lapply(prof$questions, function(q) {
    keys <- unlist(q$answer %||% list())
    vals <- concepts[keys]
    filled <- Filter(function(v) length(v) && any(nzchar(v)), vals)
    answer <- if (!length(keys)) {
      q$hint %||% "Optional."
    } else if (!length(filled)) {
      sframe_registration_missing(keys[1])
    } else if (length(filled) == 1) {
      paste(filled[[1]], collapse = "\n\n")
    } else {
      paste(vapply(names(filled), function(k) {
        paste0(sframe_registration_concept_label(k), ": ", paste(filled[[k]], collapse = "\n\n"))
      }, character(1)), collapse = "\n\n")
    }
    if (isTRUE(q$choose) && length(filled)) {
      answer <- paste0("The questionnaire says: ", answer)
    }
    data.frame(section = q$section %||% "", question = q$title, asks = q$asks %||% "",
               answer = answer, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  attr(out, "registry") <- prof
  if (is.null(output_file)) return(out)
  res <- sframe_write_registration(instrument, out, prof, output_file, format)
  sframe_next_stage(
    "The registration answers are written.",
    paste("paste each answer into the matching question on the registry's form,",
          "choosing the option that fits where the form offers options, and write",
          "any answer that reads Not specified. Attach the .sframe file and the",
          "pre-analysis plan, so a reader can check the hash."),
    caller = parent.frame())
  res
}

# The registry profiles, read once from registries.json.
sframe_registry_profiles <- function() {
  path <- system.file("extdata", "registries.json", package = "surveyframe")
  if (!nzchar(path)) rlang::abort("registries.json is missing from the surveyframe installation.")
  jsonlite::fromJSON(path, simplifyVector = FALSE)
}

# What a question the file cannot answer says. Where to add it is
# SurveyStudio's and the console message's to say, not the document's.
sframe_registration_missing <- function(key) {
  if (identical(key, "indices")) return("None: the questionnaire has no scales.")
  key <- c(exclusion = "exclusion_rules", missing = "missing_data")[key] %|NA|% key
  "Not specified."
}

sframe_registration_concept_label <- function(key) {
  derived <- c(title = "Title", description = "Description", authors = "Authors",
               hypotheses = "Research questions and hypotheses", sample_size = "Sample size",
               measured_variables = "Measured variables", indices = "Indices",
               models = "Statistical models", inference = "Inference criteria",
               exclusion = "Exclusions", missing = "Missing data",
               instrument_file = "Questionnaire file")
  if (key %in% names(derived)) derived[[key]]
  else if (key %in% names(sframe_prereg_labels)) sframe_prereg_labels[[key]]
  else key
}

# Every neutral concept the profiles can ask for, each a character vector of
# paragraphs, empty when the instrument does not say.
sframe_registration_concepts <- function(instrument) {
  meta <- instrument$meta %||% list()
  st <- instrument$study %||% list()
  pr <- st$preregistration %||% list()
  txt <- function(x) { x <- trimws(as.character(x %||% "")[1]); if (is.na(x)) "" else x }
  items <- Filter(function(it) !(it$type %in% c("section_break", "text_block")), instrument$items %||% list())
  labels <- stats::setNames(vapply(items, function(it) it$label %||% it$id, character(1)),
                            vapply(items, function(it) it$id, character(1)))
  plan <- instrument$analysis_plan %||% list()
  out <- list()
  out$title <- txt(meta$title)
  out$description <- Filter(nzchar, c(txt(meta$description), txt(st$problem)))
  out$authors <- sframe_author_lines(meta$authors)
  plan_labels <- sframe_plan_labels(plan)
  # Measurement checks are no research questions: they are listed under
  # the analyses, by their check label, and left out of the hypotheses.
  rq_i <- which(!startsWith(plan_labels, "Check"))
  out$hypotheses <- unlist(lapply(rq_i, function(i) {
    b <- plan[[i]]
    d <- sframe_plan_declaration(b)
    c(sframe_plan_heading(plan_labels[i], b$research_question),
      if (length(d)) paste0(names(d)[names(d) != "Planned decision rule"], ": ",
                            d[names(d) != "Planned decision rule"]))
  }))
  out$hypotheses <- out$hypotheses[!grepl(": $", out$hypotheses)]
  for (f in sframe_preregistration_fields) out[[f]] <- txt(pr[[f]])
  sp <- st$sampling %||% list()
  method <- if (identical(sp$method, "other")) txt(sp$method_other) else gsub("_", " ", txt(sp$method))
  out$data_collection <- Filter(nzchar, c(
    out$data_collection,
    if (nzchar(txt(sp$population))) paste0("Population: ", txt(sp$population), "."),
    if (nzchar(method)) paste0("Sampling method: ", method, ".")))
  out$sample_size <- if (!is.null(sp$planned_n)) {
    paste0("Planned sample size: ", sp$planned_n, " respondents",
           if (nzchar(method)) paste0(", by ", method, " sampling"), ".")
  } else ""
  out$measured_variables <- if (length(items)) {
    vapply(items, function(it) paste0(it$id, ": ", it$label %||% it$id, " (",
                                      tolower(sframe_type_words[[it$type]] %||% it$type), ")"),
           character(1))
  } else "None: the questionnaire has no questions yet."
  scales <- instrument$scales %||% list()
  out$indices <- if (length(scales)) vapply(scales, function(s) {
    its <- unlist(s$items); rev <- unlist(s$reverse_items %||% character(0))
    k <- s$min_valid %||% length(its)
    paste0(s$label %||% s$id, " (", s$id, "): the ", if (identical(s$method, "sum")) "sum" else "mean",
           " of ", paste(its, collapse = ", "),
           if (length(rev)) paste0(", with ", paste(rev, collapse = ", "), " reverse-scored") else "",
           if (k >= length(its)) paste0(". ", sframe_capitalise(sframe_all_items_words(length(its))), " must be answered.")
           else paste0(". At least ", k, " of ", length(its), " items must be answered."))
  }, character(1)) else character(0)
  models <- instrument$models %||% list()
  out$models <- c(
    vapply(seq_along(plan), function(i) {
      b <- plan[[i]]
      roles <- Filter(length, sframe_analysis_roles(b))
      rl <- vapply(names(roles), function(r) {
        v <- as.character(unlist(roles[[r]]))
        paste0(sframe_capitalise(gsub("_", " ", r)), ": ",
               paste(ifelse(v %in% names(labels) & labels[v] != v,
                            paste0(v, " (", labels[v], ")"), v), collapse = ", "))
      }, character(1))
      # Each role is its own sentence, so the line needs no semicolons.
      fallback <- sframe_block_fallback_words(b)
      paste0(plan_labels[i], ": ", sframe_block_method_words(b),
             if (length(rl)) paste0(". ", paste(rl, collapse = ". ")), ".",
             if (nzchar(fallback)) paste0(" ", fallback),
             if (length(fx <- sframe_model_block_registration(b))) paste0(" ", paste(fx, collapse = " ")))
    }, character(1)),
    vapply(models, function(md) paste0("Model ", sframe_model_words(md)), character(1)))
  out$inference <- unlist(lapply(seq_along(plan), function(i) {
    b <- plan[[i]]
    m <- sframe_analysis_method(b)
    rule <- sframe_written_text(b$decision_rule)
    alpha <- b$options$alpha
    a <- if (sframe_method_uses_alpha(m)) {
      paste0("alpha = ", if (is.numeric(alpha) && length(alpha) == 1) alpha else ".05")
    } else ""
    if (!nzchar(rule) && !nzchar(a)) return(character(0))
    paste0(plan_labels[i], ": ", paste(Filter(nzchar, c(a, rule)), collapse = ". "),
           if (!grepl("[.!?]$", rule) || !nzchar(rule)) "." else "")
  }))
  checks <- instrument$checks %||% list()
  # The rules the data quality question applies, as the Quality screen runs
  # them, after the rules written in words.
  quality_rules <- unlist(lapply(plan, function(b) {
    r <- sframe_quality_rule_words(b, instrument)
    if (length(r)) paste(r, collapse = " ")
  }))
  out$exclusion <- c(out$exclusion_rules[nzchar(out$exclusion_rules)], quality_rules, vapply(checks, function(ch) {
    paste0("Attention check ", ch$id, " on ", ch$item_id, ": a respondent who fails it is ",
           if (identical(ch$fail_action, "exclude")) "excluded." else "flagged, and kept.")
  }, character(1)))
  out$missing <- c(out$missing_data[nzchar(out$missing_data)],
                   if (length(scales)) "Each scale score follows its own rule for missing answers, listed under Indices.")
  out$instrument_file <- paste0("The questionnaire is the attached .sframe file, version ",
                                meta$version %||% "", ", SHA-256 ", sframe_hash_value(instrument),
                                ". Anyone can check that a file is this one at ", sframe_verify_url,
                                " or with read_sframe() in R.")
  # Each receipt and registration the file holds, as the report says them,
  # with the fingerprint it names.
  records <- sframe_plan_records(instrument)
  if (nrow(records)) {
    out$instrument_file <- c(out$instrument_file,
      paste0(records$sentence, " Fingerprint: ", records$fingerprint,
             ifelse(records$current, ", this version's.", ".")))
  }
  out
}

# A model in words: its label, constructs and paths.
sframe_model_words <- function(md) {
  cons <- md$measurement$constructs %||% list()
  paths <- md$structural$paths %||% list()
  # Each construct carries its items in brackets, so the list of constructs
  # needs no semicolons: "intention (it_1, it_2 and it_3)".
  cl <- vapply(cons, function(cn) {
    its <- if (length(cn$constructs)) paste0("higher order over ", sframe_and_list(unlist(cn$constructs))) else sframe_and_list(unlist(cn$items))
    if (!is.null(cn$label) && !identical(cn$label, cn$id)) paste0(cn$label, " (", cn$id, ": ", its, ")")
    else paste0(cn$id, " (", its, ")")
  }, character(1))
  pl <- vapply(paths, function(p) paste(p$from, "->", p$to), character(1))
  type <- c(cb_sem = "covariance-based SEM", pls_sem = "PLS-SEM", cfa = "confirmatory factor analysis")
  tw <- type[md$type %||% ""] %|NA|% gsub("_", " ", md$type %||% "model")
  paste0(md$label %||% md$id, " (", tw, ")",
         if (length(cl)) paste0(". Constructs: ", sframe_and_list(cl)),
         if (length(pl)) paste0(". Paths: ", paste(pl, collapse = ", ")), ".")
}

# The answers as a document, laid out by R/registration_layout.R: a cover
# table with the hash, the questions in the registry's order, and the references.
sframe_write_registration <- function(instrument, ans, prof, output_file, format) {
  doc <- sframe_registration_doc(instrument, ans, prof)
  title <- paste0(doc$title, ": ", doc$study)
  md <- sframe_registration_md(doc)
  output_file <- normalizePath(output_file, mustWork = FALSE)
  if (format == "md") {
    writeLines(md, output_file, useBytes = TRUE)
  } else if (format == "html") {
    writeLines(sframe_registration_html(doc, instrument), output_file, useBytes = TRUE)
  } else {
    quarto <- sframe_quarto_find()$path
    if (is.na(quarto)) {
      rlang::abort(sprintf(paste("Writing the answers as %s needs Quarto, which was not found.",
                                 "Use format = \"md\" or \"html\", or install Quarto from https://quarto.org."),
                           if (format == "docx") "Word" else "PDF"))
    }
    dir <- tempfile("sf-registration-")
    dir.create(dir)
    on.exit(unlink(dir, recursive = TRUE), add = TRUE)
    qmd <- file.path(dir, "answers.qmd")
    fm <- c("---", paste0("title: ", as.character(jsonlite::toJSON(title, auto_unbox = TRUE))),
            if (format == "docx") c("format:", "  docx:", "    reference-doc: apa-reference.docx")
            else c("format:", "  typst:", "    papersize: a4"),
            "---", "")
    if (format == "docx") {
      file.copy(system.file("templates", "apa-reference.docx", package = "surveyframe"), dir)
    }
    # No words broken at line ends in Typst, as in the report and the plan:
    # its line-end hyphen shares a glyph with a typed one, so a break made
    # every hyphen in that face copy as a space.
    typst_nohyph <- if (format == "pdf") c("```{=typst}", "#set text(hyphenate: false)", "#set par(justify: false)", "```", "")
    writeLines(c(fm, typst_nohyph, md[-1]), qmd, useBytes = TRUE)
    res <- suppressWarnings(system2(quarto, c("render", shQuote(qmd), "--quiet"), stdout = TRUE, stderr = TRUE))
    built <- file.path(dir, paste0("answers.", if (format == "docx") "docx" else "pdf"))
    if (!file.exists(built)) {
      rlang::abort(c("Quarto could not write the registration answers.", i = paste(utils::tail(res, 5), collapse = "\n")))
    }
    file.copy(built, output_file, overwrite = TRUE)
  }
  invisible(output_file)
}

`%|NA|%` <- function(x, y) if (length(x) != 1 || is.na(x)) y else unname(x)

# The fixed choices of a fitted model block, as a registration states them:
# the estimator, missing data, the bootstrap with its seed and the cutoffs,
# each as declared or as the default the fit will use. A block with no
# model method gives none.
sframe_model_block_registration <- function(b) {
  m <- sframe_analysis_method(b)
  if (!m %in% c("cfa_fit", "sem_fit", "pls_sem_fit", "invariance", "cmv")) return(character(0))
  o <- sframe_model_block_options(b$options %||% list(),
                                  c("estimator", "missing", "ordered", "thresholds", "bootstrap",
                                    "inner_weights", "predict", "folds", "residual_covariances"))
  declared <- function(nm) !is.null(o[[nm]])
  said <- function(nm) if (declared(nm)) "declared" else "the default"
  out <- character(0)
  if (m %in% c("cfa_fit", "sem_fit", "invariance")) {
    est <- if (declared("estimator")) o$estimator else if (isTRUE(o$ordered)) "WLSMV" else "MLR"
    out <- c(out, paste0("Estimator: ", est, " (", said("estimator"), ", with lavaan)",
                         if (isTRUE(o$ordered)) ", with the indicators treated as ordered" else "", "."),
             paste0("Missing data: ", if (declared("missing")) o$missing else "listwise", " (", said("missing"), ")."))
    if (length(o$residual_covariances)) {
      out <- c(out, paste0("Residual covariances: ", paste(vapply(o$residual_covariances, function(cv)
        paste(cv$from, "with", cv$to), character(1)), collapse = ", "), "."))
    }
  }
  if (identical(m, "pls_sem_fit")) {
    out <- c(out, paste0("Missing data: ", if (declared("missing")) gsub("_", " ", o$missing) else "mean replacement",
                         " (", said("missing"), ", with seminr)."),
             paste0("Inner weighting: ", gsub("_", " ", o$inner_weights %||% "path_weighting"), " (", said("inner_weights"), ")."))
    if (!isFALSE(o$predict)) out <- c(out, paste0("PLSpredict with ", o$folds %||% 10, " folds."))
  }
  if (m %in% c("sem_fit", "pls_sem_fit")) {
    n <- o$bootstrap %||% 5000
    seed <- sframe_block_seed(b$options$seed %||% 1L, b$id)
    out <- c(out, if (n > 0) paste0("Bootstrap: ", format(n, big.mark = ","), " resamples (", said("bootstrap"),
                                    "), seed ", seed, ", set from the block id so the intervals can be reproduced.")
             else "Bootstrap: none, so no interval is reported.")
  }
  type <- switch(m, cfa_fit = "cfa", sem_fit = "cb_sem", pls_sem_fit = "pls_sem", invariance = "invariance", cmv = "cmv")
  th <- tryCatch(sframe_model_thresholds(type, o$thresholds), error = function(e) NULL)
  if (length(th)) {
    rule <- c(">=" = "at least", "<=" = "at most", "<" = "below", ">" = "above")
    num <- function(v) sub("^(-?)0\\.", "\\1.", if (abs(v) >= 1 || abs(v * 100 - round(v * 100)) > 1e-9) format(v) else sprintf("%.2f", v))
    cuts <- vapply(th, function(t) paste(t$label, rule[t$rule] %|NA|% t$rule, num(t$value)), character(1))
    out <- c(out, paste0("Cutoffs (", if (declared("thresholds")) "declared, with the defaults for the rest" else "the defaults",
                         "): ", sframe_and_list(cuts), "."))
  }
  out
}
