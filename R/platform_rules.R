# R/platform_rules.R
#
# The names a REDCap or LimeSurvey file gives each item, row and choice, and
# surveyframe's branching rules written in, and read back from, each
# platform's logic. The writers, the readers and read_platform_responses()
# all take their names from sframe_platform_names(), so they cannot drift.

# A REDCap name before it is made unique: lower case letters, digits and
# single underscores, starting with a letter.
sframe_redcap_base <- function(x) {
  x <- tolower(as.character(x))
  x <- gsub("[^a-z0-9]+", "_", x)
  x <- gsub("^_+|_+$", "", x)
  ifelse(grepl("^[a-z]", x), x, paste0("v_", x))
}

# A LimeSurvey subquestion code for a multiple-choice option.
sframe_limesurvey_option_code <- function(code) {
  substr(gsub("[^A-Za-z0-9]", "", paste0("SQ", code)), 1L, 20L)
}

# Every platform name in the file, per item. REDCap variable names are
# unique across the whole file, so a matrix row and an item can never share
# one: record_id is reserved, and names are made unique in the order the
# fields stand in the file. `field` holds an item's own name (for a matrix,
# its matrix group name), `rows` a matrix's row names, `codes` and `set` an
# item's choice codes and choice set, and `options` a multiple-choice item's
# option names (REDCap checkbox codes, LimeSurvey subquestion codes).
sframe_platform_names <- function(instrument, platform) {
  items <- instrument$items %||% list()
  ids <- vapply(items, function(it) as.character(it$id)[1], "")
  types <- vapply(items, function(it) as.character(it$type)[1], "")
  rows <- stats::setNames(vector("list", length(items)), ids)
  if (platform == "redcap") {
    raw <- character(0); owner <- character(0)
    for (i in seq_along(items)) {
      if (types[i] == "section_break") next
      if (types[i] == "matrix") {
        mrows <- as.character(items[[i]]$matrix_items %||% character(0))
        raw <- c(raw, sframe_redcap_base(paste0(ids[i], "_", mrows)))
        owner <- c(owner, rep(ids[i], length(mrows)))
      } else {
        raw <- c(raw, sframe_redcap_base(ids[i]))
        owner <- c(owner, ids[i])
      }
    }
    uniq <- sframe_unique_names(c("record_id", raw), sep = "_")[-1]
    field <- stats::setNames(rep(NA_character_, length(ids)), ids)
    for (i in seq_along(items)) {
      if (types[i] == "matrix") {
        rows[[ids[i]]] <- uniq[owner == ids[i]]
      } else if (types[i] != "section_break") {
        field[[ids[i]]] <- uniq[match(ids[i], owner)]
      }
    }
    groups <- sframe_unique_names(sframe_redcap_base(ids[types == "matrix"]), sep = "_")
    field[types == "matrix"] <- groups
  } else {
    field <- stats::setNames(sframe_limesurvey_code(ids), ids)
    for (i in which(types == "matrix")) {
      k <- length(items[[i]]$matrix_items %||% character(0))
      rows[[ids[i]]] <- sprintf("SQ%03d", seq_len(k))
    }
  }
  sets <- lapply(items, function(it) {
    if (identical(as.character(it$type), "rating")) {
      k <- as.integer(it$rating_max %||% 5L)
      return(list(values = seq_len(k), labels = as.character(seq_len(k))))
    }
    sframe_item_choices(instrument, it)
  })
  names(sets) <- ids
  codes <- lapply(sets, function(s) if (!is.null(s)) sframe_platform_codes(s$values, platform))
  options <- lapply(seq_along(items), function(i) {
    if (types[i] != "multiple_choice" || is.null(codes[[i]])) return(NULL)
    if (platform == "redcap") tolower(codes[[i]]) else sframe_limesurvey_option_code(codes[[i]])
  })
  names(options) <- ids
  list(platform = platform, ids = ids, types = stats::setNames(types, ids), field = field,
       rows = rows, set = sets, codes = codes, options = options)
}

# A rule's values as the platform's choice codes for item `dep`. NULL when a
# value is not a code of the item's choice set.
sframe_platform_rule_codes <- function(nm, dep, values) {
  set <- nm$set[[dep]]
  if (is.null(set)) return(values)
  hit <- match(as.character(values), as.character(set$values))
  if (anyNA(hit)) return(NULL)
  nm$codes[[dep]][hit]
}

# 1 comparison in the platform's own words.
sframe_platform_atom <- function(platform, field, op, value, option = NULL) {
  # A checkbox state is quoted, as REDCap writes it.
  num <- grepl("^-?[0-9]+(\\.[0-9]+)?$", value) && is.null(option)
  if (platform == "redcap") {
    op <- c("==" = "=", "!=" = "<>")[op] %|NA|% op
    target <- if (!is.null(option)) sprintf("[%s(%s)]", field, option) else sprintf("[%s]", field)
    val <- if (num) value else paste0("'", gsub("'", "", value), "'")
    sprintf("%s %s %s", target, op, val)
  } else {
    target <- if (!is.null(option)) paste0(field, "_", option) else field
    val <- if (num) value else paste0("\"", gsub("\"", "", value), "\"")
    sprintf("%s %s %s", target, op, val)
  }
}

sframe_platform_empty <- function(platform, fields) {
  one <- if (platform == "redcap") sprintf("[%s] = ''", fields) else sprintf("is_empty(%s)", fields)
  if (length(one) == 1) one else paste0("(", paste(one, collapse = " and "), ")")
}
# The field is answered: REDCap writes it as not empty, LimeSurvey with
# !is_empty().
sframe_platform_answered <- function(platform, field) {
  if (platform == "redcap") sprintf("[%s] <> ''", field) else sprintf("!is_empty(%s)", field)
}
# The field a written answered check names, or NULL.
sframe_platform_answered_field <- function(x, platform) {
  re <- if (platform == "redcap") "^\\[([a-z0-9_]+)\\] *<> *''$" else "^!is_empty\\(([A-Za-z0-9_]+)\\)$"
  x <- trimws(x)
  if (grepl(re, x)) sub(re, "\\1", x) else NULL
}
# A show rule as written without the answered checks the writer adds, so
# the reader reads it as the rule it was declared as. A check is dropped
# only beside a condition on the same field.
sframe_platform_strip_answered <- function(x, platform) {
  x0 <- sframe_logic_unwrap(x)
  key <- function(a) if (platform == "redcap") a$field else sub("_[^_]*$", "", a$field)
  on <- if (platform == "redcap") "1" else "Y"
  off <- if (platform == "redcap") "0" else ""
  ands <- sframe_logic_split(x0, " and ")
  # Multiple choice: an option not ticked, and any option ticked.
  if (length(ands) == 2) {
    a <- sframe_platform_parse_atom(ands[1], platform)
    grp <- lapply(sframe_logic_split(sframe_logic_unwrap(ands[2]), " or "), sframe_platform_parse_atom, platform = platform)
    if (!is.null(a) && a$op == "==" && identical(a$value, off) && length(grp) > 1 &&
        all(vapply(grp, function(g) !is.null(g) && g$op == "==" && identical(g$value, on) &&
                   identical(key(g), key(a)), logical(1)))) {
      return(ands[1])
    }
  }
  strip_part <- function(p) {
    parts <- sframe_logic_split(sframe_logic_unwrap(p), " and ")
    if (length(parts) == 2) {
      f <- sframe_platform_answered_field(parts[2], platform)
      a <- sframe_platform_parse_atom(parts[1], platform)
      if (!is.null(f) && !is.null(a) && identical(a$field, f)) return(parts[1])
    }
    p
  }
  ors <- sframe_logic_split(x0, " or ")
  if (length(ors) > 1) return(paste0("(", paste(vapply(ors, strip_part, ""), collapse = " or "), ")"))
  if (length(ands) == 2 && !is.null(sframe_platform_answered_field(ands[2], platform))) return(strip_part(x0))
  if (length(ands) > 1) {
    s <- vapply(ands, strip_part, "")
    if (!identical(unname(s), ands)) return(paste0("(", paste(s, collapse = " and "), ")"))
  }
  x
}

sframe_platform_join <- function(atoms, joiner) {
  if (length(atoms) == 1) atoms else paste0("(", paste(atoms, collapse = paste0(" ", joiner, " ")), ")")
}

sframe_platform_negate_op <- function(op) {
  c("==" = "!=", "!=" = "==", ">" = "<=", ">=" = "<", "<" = ">=", "<=" = ">")[[op]]
}

# A branching rule in the platform's logic, or the reason it cannot be
# written. Returns list(expr, gap). A hide rule is written as its negation,
# or an empty answer, since a hide rule shows the item while its source is
# unanswered, and REDCap logic has no "not".
sframe_platform_rule <- function(rule, nm) {
  platform <- nm$platform
  dep <- as.character(rule$depends_on)[1]
  gap <- function(why) list(expr = NULL, gap = why)
  if (!dep %in% nm$ids) return(gap(sprintf("It depends on '%s', which is no item.", dep)))
  type <- nm$types[[dep]]
  if (type %in% c("section_break", "text_block", "pairwise_comparison", "criteria_weight") ||
      (type == "ranking" && platform == "redcap")) {
    return(gap(sprintf("It depends on %s item '%s', which the file does not hold as a question.", type, dep)))
  }
  if (type == "ranking") {
    return(gap(sprintf("It depends on ranking item '%s', and a rule on a ranking has no LimeSurvey form here.", dep)))
  }
  op <- as.character(rule$operator)[1]
  values <- if (identical(op, "%in%")) sframe_branch_in_values(rule$value) else as.character(rule$value)[1]
  numeric_op <- op %in% c(">", ">=", "<", "<=")
  codes <- sframe_platform_rule_codes(nm, dep, values)
  if (is.null(codes)) {
    return(gap(sprintf("Its value %s is not a code of '%s'.", paste(values, collapse = ", "), dep)))
  }
  set <- nm$set[[dep]]
  if (numeric_op && !is.null(set) && !identical(nm$codes[[dep]], as.character(set$values))) {
    return(gap(sprintf("It compares '%s' by size, and the file renames its codes, so the comparison would change.", dep)))
  }
  hide <- identical(rule$action, "hide")
  base_op <- if (op == "%in%") "==" else op
  if (type == "multiple_choice") {
    if (numeric_op) return(gap(sprintf("It compares multiple-choice item '%s' by size.", dep)))
    opt <- nm$options[[dep]][match(codes, nm$codes[[dep]])]
    on <- if (platform == "redcap") "1" else "Y"
    off <- if (platform == "redcap") "0" else ""
    f <- nm$field[[dep]]
    # Show when selected: "== on", any of them. Show when not selected: "==
    # off" (REDCap writes 0 for an unticked box, LimeSurvey leaves it
    # empty). Hide when selected: "!= on", every one of them, which is also
    # true while the question is unanswered, as a hide rule is.
    if (!hide && base_op == "==") {
      atoms <- vapply(opt, function(o) sframe_platform_atom(platform, f, "==", on, option = o), "")
      return(list(expr = sframe_platform_join(atoms, "or"), gap = NULL))
    }
    if (!hide && base_op == "!=") {
      # Not ticked, and at least 1 option ticked: on the page the rule is
      # false while the question is unanswered, so the follow-up waits.
      ticked <- vapply(nm$options[[dep]], function(o) sframe_platform_atom(platform, f, "==", on, option = o), "")
      return(list(expr = paste0("(", sframe_platform_atom(platform, f, "==", off, option = opt), " and ",
                                sframe_platform_join(ticked, "or"), ")"), gap = NULL))
    }
    if (hide && base_op == "==") {
      atoms <- vapply(opt, function(o) sframe_platform_atom(platform, f, "!=", on, option = o), "")
      return(list(expr = sframe_platform_join(atoms, "and"), gap = NULL))
    }
    return(gap(sprintf("It hides the item while option %s of '%s' is not selected, which has no form in the file.",
                       paste(values, collapse = ", "), dep)))
  }
  fields <- if (type != "matrix") nm$field[[dep]]
            else if (platform == "limesurvey") paste0(nm$field[[dep]], "_", nm$rows[[dep]])
            else nm$rows[[dep]]
  if (!length(fields)) return(gap(sprintf("Item '%s' has no field in the file.", dep)))
  # Show: any answer meets the rule (for != every answer differs). A matrix
  # answers on each row, and a rule on it reads every row.
  # A show rule with !=, < or <= was true on a blank answer, where the page
  # shows nothing until the question is answered, so each of its answers
  # also needs the field filled. A hide rule keeps its own form below.
  show_atoms <- function(o, need_answer = FALSE) {
    unlist(lapply(fields, function(f) vapply(codes, function(v) {
      a <- sframe_platform_atom(platform, f, o, v)
      if (need_answer) paste0("(", a, " and ", sframe_platform_answered(platform, f), ")") else a
    }, "")))
  }
  if (!hide) {
    atoms <- show_atoms(base_op, need_answer = base_op %in% c("!=", "<", "<="))
    expr <- sframe_platform_join(atoms, if (base_op == "!=") "and" else "or")
  } else {
    neg <- sframe_platform_negate_op(base_op)
    atoms <- show_atoms(neg)
    inner <- sframe_platform_join(atoms, if (base_op == "!=") "or" else "and")
    expr <- paste0("(", inner, " or ", sframe_platform_empty(platform, fields), ")")
  }
  list(expr = expr, gap = NULL)
}

# Split a logic string at the top level, outside brackets and quotes.
sframe_logic_split <- function(x, sep) {
  x <- trimws(x)
  out <- character(0); depth <- 0L; quote <- ""; start <- 1L; i <- 1L
  n <- nchar(x); sl <- nchar(sep)
  while (i <= n) {
    ch <- substr(x, i, i)
    if (nzchar(quote)) {
      if (ch == quote) quote <- ""
    } else if (ch %in% c("'", "\"")) {
      quote <- ch
    } else if (ch == "(") depth <- depth + 1L
    else if (ch == ")") depth <- depth - 1L
    else if (depth == 0L && substr(x, i, i + sl - 1L) == sep) {
      out <- c(out, substr(x, start, i - 1L)); start <- i + sl; i <- i + sl; next
    }
    i <- i + 1L
  }
  trimws(c(out, substr(x, start, n)))
}

# Whether the whole of x sits inside 1 pair of brackets.
sframe_logic_wrapped <- function(x) {
  x <- trimws(x)
  if (!startsWith(x, "(") || !endsWith(x, ")")) return(FALSE)
  depth <- 0L; quote <- ""
  for (i in seq_len(nchar(x))) {
    ch <- substr(x, i, i)
    if (nzchar(quote)) { if (ch == quote) quote <- ""; next }
    if (ch %in% c("'", "\"")) { quote <- ch; next }
    if (ch == "(") depth <- depth + 1L
    if (ch == ")") { depth <- depth - 1L; if (depth == 0L && i < nchar(x)) return(FALSE) }
  }
  TRUE
}

sframe_logic_unwrap <- function(x) {
  x <- trimws(x)
  while (sframe_logic_wrapped(x)) x <- trimws(substr(x, 2L, nchar(x) - 1L))
  x
}

# 1 comparison read back: field, option (a checkbox code or subquestion),
# operator and value. NULL when it is no comparison this reader knows.
sframe_platform_parse_atom <- function(x, platform) {
  x <- trimws(x)
  if (platform == "redcap") {
    re <- "^\\[([a-z0-9_]+)(\\(([A-Za-z0-9_]+)\\))?\\] *(=|<>|>=|<=|>|<) *('([^']*)'|\"([^\"]*)\"|(-?[0-9.]+))$"
    if (!grepl(re, x)) return(NULL)
    m <- regmatches(x, regexec(re, x))[[1]]
    op <- c("=" = "==", "<>" = "!=")[m[5]] %|NA|% m[5]
    val <- if (nzchar(m[7]) || grepl("^'", m[6])) m[7] else if (nzchar(m[8])) m[8] else m[9]
    return(list(field = m[2], option = if (nzchar(m[4])) m[4], op = op, value = val))
  }
  re <- "^([A-Za-z][A-Za-z0-9_]*) *(==|!=|>=|<=|>|<|=) *(\"([^\"]*)\"|'([^']*)'|(-?[0-9.]+))$"
  if (!grepl(re, x)) return(NULL)
  m <- regmatches(x, regexec(re, x))[[1]]
  val <- if (startsWith(m[4], "\"")) m[5] else if (startsWith(m[4], "'")) m[6] else m[7]
  list(field = m[2], option = NULL, op = if (m[3] == "=") "==" else m[3], value = val)
}

sframe_platform_parse_empty <- function(x, platform) {
  parts <- sframe_logic_split(sframe_logic_unwrap(x), " and ")
  re <- if (platform == "redcap") "^\\[([a-z0-9_]+)\\] *= *''$" else "^is_empty\\(([A-Za-z0-9_]+)\\)$"
  if (!all(grepl(re, parts))) return(NULL)
  sub(re, "\\1", parts)
}

# The reader's map from a platform name to what it stands for: a plain
# item, a matrix row, or a multiple-choice option. `lookup` is a list with
# `field` (name -> item id), `row` (name -> matrix id), `option` (a
# function of field and option giving list(id, code) or NULL), and
# `decode` (a function of item id and code giving the value).
sframe_platform_parse_rule <- function(x, item_id, lookup, platform) {
  x <- sframe_platform_strip_answered(x, platform)
  x <- sframe_logic_unwrap(x)
  ors <- sframe_logic_split(x, " or ")
  hide <- FALSE
  if (length(ors) == 2) {
    empty <- sframe_platform_parse_empty(ors[2], platform)
    if (!is.null(empty)) { hide <- TRUE; x <- sframe_logic_unwrap(ors[1]) }
  }
  ors <- sframe_logic_split(x, " or ")
  ands <- sframe_logic_split(x, " and ")
  joiner <- if (length(ors) > 1) "or" else if (length(ands) > 1) "and" else "one"
  parts <- if (joiner == "or") ors else ands
  atoms <- lapply(parts, sframe_platform_parse_atom, platform = platform)
  if (any(vapply(atoms, is.null, logical(1)))) return(NULL)
  # What each atom names.
  refs <- lapply(atoms, function(a) {
    if (platform == "limesurvey" && is.null(a$option)) {
      opt <- lookup$option(a$field, NULL)
      if (!is.null(opt)) return(list(id = opt$id, kind = opt$kind, code = opt$code))
    }
    if (!is.null(a$option)) {
      opt <- lookup$option(a$field, a$option)
      if (is.null(opt)) return(NULL)
      return(list(id = opt$id, kind = "option", code = opt$code))
    }
    id <- lookup$field[a$field]
    if (!is.na(id)) return(list(id = id[[1]], kind = "field"))
    mid <- lookup$row[a$field]
    if (!is.na(mid)) return(list(id = mid[[1]], kind = "row"))
    NULL
  })
  if (any(vapply(refs, is.null, logical(1)))) return(NULL)
  deps <- unique(vapply(refs, function(r) r$id, ""))
  if (length(deps) != 1) return(NULL)
  dep <- deps
  ops <- vapply(atoms, function(a) a$op, "")
  kind <- refs[[1]]$kind
  if (kind == "option") {
    on <- if (platform == "redcap") "1" else "Y"
    off <- if (platform == "redcap") "0" else ""
    cls <- vapply(atoms, function(a) {
      if (a$op == "==" && a$value == on) "sel"
      else if (a$op == "==" && a$value == off) "unsel"
      else if (a$op == "!=" && a$value == on) "hidesel"
      else "other"
    }, "")
    if (length(unique(cls)) != 1 || cls[1] == "other") return(NULL)
    vals <- vapply(refs, function(r) as.character(lookup$decode(dep, r$code)), "")
    if (cls[1] == "sel") {
      if (length(vals) == 1) return(sframe_branch(item_id, dep, "==", vals, "show"))
      if (joiner != "or") return(NULL)
      return(sframe_branch(item_id, dep, "%in%", vals, "show"))
    }
    if (cls[1] == "unsel") {
      if (length(vals) != 1) return(NULL)
      return(sframe_branch(item_id, dep, "!=", vals, "show"))
    }
    if (length(vals) == 1) return(sframe_branch(item_id, dep, "==", vals, "hide"))
    if (joiner != "and") return(NULL)
    return(sframe_branch(item_id, dep, "%in%", vals, "hide"))
  }
  vals <- vapply(atoms, function(a) as.character(lookup$decode(dep, a$value)), "")
  uvals <- unique(vals)
  uops <- unique(ops)
  if (length(uops) != 1) return(NULL)
  op <- uops
  action <- "show"
  if (hide) {
    op <- sframe_platform_negate_op(op)
    action <- "hide"
    joiner <- c(or = "and", and = "or", one = "one")[[joiner]]
  }
  # A show rule's atoms join with "or" (any answer meets it), and != with
  # "and" (every answer differs). A matrix repeats each value on every row.
  multi_row <- kind == "row"
  if (op == "!=") {
    if (!(joiner %in% c("and", "one"))) return(NULL)
    if (length(uvals) != 1) return(NULL)
    return(sframe_branch(item_id, dep, "!=", uvals, action))
  }
  if (!(joiner %in% c("or", "one"))) return(NULL)
  if (length(uvals) == 1) return(sframe_branch(item_id, dep, op, uvals, action))
  if (op != "==") return(NULL)
  sframe_branch(item_id, dep, "%in%", uvals, action)
}

# Every rule on 1 item read back from its logic: the logic splits at the top
# level on "and", 1 rule each, since rules on 1 item combine with "and". A
# single rule that is itself a group of "and" (a != on a matrix, or a hide
# on a multiple choice) is tried whole first. Returns list(rules, lost).
sframe_platform_parse_logic <- function(x, item_id, lookup, platform) {
  x <- trimws(x)
  if (!nzchar(x) || x == "1") return(list(rules = list(), lost = character(0)))
  whole <- sframe_platform_parse_rule(x, item_id, lookup, platform)
  if (!is.null(whole)) return(list(rules = list(whole), lost = character(0)))
  parts <- sframe_logic_split(sframe_logic_unwrap(x), " and ")
  rules <- list(); lost <- character(0)
  if (length(parts) < 2) return(list(rules = rules, lost = x))
  for (p in parts) {
    r <- sframe_platform_parse_rule(p, item_id, lookup, platform)
    if (is.null(r)) lost <- c(lost, p) else rules[[length(rules) + 1L]] <- r
  }
  list(rules = rules, lost = lost)
}

# What the file cannot hold beyond the items: branching rules it could not
# write, and the instrument's parts no platform file carries.
sframe_platform_extra_gaps <- function(instrument, rule_gaps) {
  rows <- list()
  for (g in rule_gaps) {
    rows[[length(rows) + 1L]] <- data.frame(item_id = g$item_id, type = "branching",
                                            result = "left out", reason = g$reason,
                                            stringsAsFactors = FALSE)
  }
  parts <- list(
    analysis_plan = "analysis plan block",
    models = "model",
    checks = "check",
    designs = "experimental design",
    references = "reference",
    amendments = "amendment")
  for (nm in names(parts)) {
    k <- length(instrument[[nm]] %||% list())
    if (k > 0) {
      rows[[length(rows) + 1L]] <- data.frame(
        item_id = "(instrument)", type = nm, result = "left out",
        reason = sprintf("%s %s %s not in the file. Keep the .sframe file beside it.",
                         k, if (k == 1) parts[[nm]] else paste0(parts[[nm]], "s"),
                         if (k == 1) "is" else "are"),
        stringsAsFactors = FALSE)
    }
  }
  st <- instrument$study %||% list()
  if (length(Filter(function(v) length(v) && !all(is.na(v)) && !identical(v, ""), st))) {
    rows[[length(rows) + 1L]] <- data.frame(item_id = "(instrument)", type = "study",
      result = "left out", reason = "The study details (problem, objectives, research questions) are not in the file.",
      stringsAsFactors = FALSE)
  }
  langs <- instrument$meta$languages %||% character(0)
  if (length(langs) > 1) {
    rows[[length(rows) + 1L]] <- data.frame(item_id = "(instrument)", type = "languages",
      result = "left out", reason = sprintf("Only %s is written. The other languages (%s) are not.",
                                            langs[1], paste(langs[-1], collapse = ", ")),
      stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(NULL)
  do.call(rbind, rows)
}

# A scale's definition as 1 token value: id, label, method, minimum valid,
# items, reversed items and weights, tab separated, lists comma separated.
sframe_platform_scale_token <- function(s) {
  paste(c(as.character(s$id), as.character(s$label %||% s$id), as.character(s$method %||% "mean"),
          if (is.null(s$min_valid)) "" else as.character(s$min_valid),
          paste(as.character(unlist(s$items)), collapse = ","),
          paste(as.character(unlist(s$reverse_items %||% character(0))), collapse = ","),
          paste(as.character(unlist(s$weights %||% numeric(0))), collapse = ",")),
        collapse = "\t")
}

sframe_platform_scale_from_token <- function(v) {
  f <- strsplit(v, "\t", fixed = TRUE)[[1]]
  f <- c(f, rep("", 7 - length(f)))
  split <- function(s) if (nzchar(s)) strsplit(s, ",", fixed = TRUE)[[1]]
  sframe_scale(f[1], f[2], split(f[5]), method = f[3],
               min_valid = if (nzchar(f[4])) as.numeric(f[4]),
               reverse_items = split(f[6]),
               weights = if (nzchar(f[7])) as.numeric(split(f[7])))
}

# The scale tokens of an instrument, keyed scale_1, scale_2 and so on.
sframe_platform_scale_tokens <- function(instrument) {
  sc <- instrument$scales %||% list()
  if (!length(sc)) return(list())
  stats::setNames(lapply(sc, sframe_platform_scale_token), paste0("scale_", seq_along(sc)))
}
