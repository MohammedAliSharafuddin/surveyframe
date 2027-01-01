# R/places.R
#
# A marker for each place the survey link is shared, such as 1 class, 1
# mailing list or 1 post. The researcher types a short marker for each place
# on Collect. The link for that place ends in ?place=<marker>, the survey page
# reads the marker from its own address and sends it with the answers, and the
# collector stores it in the column sframe_place.
#
# The list of places is how the survey is run, so it stays out of the .sframe
# file, as the Google Sheet's address does. SurveyStudio keeps it on the
# researcher's own computer, beside what it remembers of Host and Collect
# (R/collection.R). The survey page carries the markers alone, never the
# places' names or sizes, and stores a marker that is not on its list as
# "unknown".

sframe_place_column <- "sframe_place"
sframe_place_unknown <- "unknown"
# A place likely to hold fewer people than this, or that gave fewer answers,
# is small enough for its marker to help identify a respondent.
sframe_place_small <- 10L

# Why `marker` cannot be used, or NULL. A marker opens with a letter, so a
# spreadsheet never reads it as a number or a date.
sframe_place_marker_problem <- function(marker, taken = character(0)) {
  if (!is.character(marker) || length(marker) != 1L || is.na(marker) || !nzchar(marker)) {
    return("Type a short marker for the place.")
  }
  if (!grepl("^[a-z][a-z0-9-]{0,19}$", marker)) {
    return("A marker is 1 to 20 lower-case letters, digits or hyphens, and starts with a letter.")
  }
  if (identical(marker, sframe_place_unknown)) {
    return("The marker \u201cunknown\u201d is kept for a link whose marker is not on the list. Type another.")
  }
  if (marker %in% taken) return(sprintf("The marker %s is already used. Type another.", marker))
  NULL
}

# The markers an export takes, checked.
sframe_place_markers <- function(places) {
  places <- as.character(unlist(places, use.names = FALSE))
  for (k in seq_along(places)) {
    why <- sframe_place_marker_problem(places[k], places[seq_len(k - 1L)])
    if (!is.null(why)) {
      rlang::abort(paste0("`places` cannot hold \"", places[k], "\". ", why), class = "sframe_error")
    }
  }
  places
}

# The survey's address with a marker. An address that already has a query or a
# fragment keeps both, and an earlier marker gives way.
sframe_place_link <- function(url, marker) {
  url <- trimws(as.character(url %||% "")[1])
  if (is.na(url) || !nzchar(url)) return("")
  at <- regexpr("#", url, fixed = TRUE)
  fragment <- if (at > 0) substring(url, at) else ""
  base <- if (at > 0) substr(url, 1L, at - 1L) else url
  parts <- strsplit(base, "?", fixed = TRUE)[[1]]
  query <- if (length(parts) > 1) strsplit(paste(parts[-1], collapse = "?"), "&", fixed = TRUE)[[1]] else character(0)
  query <- query[nzchar(query) & !grepl("^place(=|$)", query)]
  paste0(parts[1], "?", paste(c(query, paste0("place=", marker)), collapse = "&"), fragment)
}

# How many responses each place gave, largest first, then the unknown markers
# and the responses with none, under the name "". NULL when the data have no
# place at all, as when no marker was ever used.
sframe_place_tally <- function(x) {
  x <- trimws(as.character(x))
  x[is.na(x)] <- ""
  if (!any(nzchar(x))) return(NULL)
  n <- table(factor(x, levels = unique(x)))
  n <- stats::setNames(as.integer(n), names(n))
  last <- names(n) %in% c(sframe_place_unknown, "")
  known <- n[!last]
  known <- known[order(-known, names(known))]
  tail <- n[last]
  c(known, tail[order(names(tail) == "")])
}

# The quality result's `places`: the counts as a table, or NULL.
sframe_response_places <- function(data) {
  if (!is.data.frame(data) || !sframe_place_column %in% names(data)) return(NULL)
  tally <- sframe_place_tally(data[[sframe_place_column]])
  if (is.null(tally)) return(NULL)
  data.frame(place = names(tally), n = unname(tally), stringsAsFactors = FALSE)
}

# A place in words. `names` gives the researcher's own name for each marker,
# which SurveyStudio has and a report does not.
sframe_place_words <- function(marker, names = NULL) {
  vapply(marker, function(m) {
    if (!nzchar(m)) return("a link with no marker")
    if (identical(m, sframe_place_unknown)) return("a link with an unknown marker")
    own <- if (m %in% names(names)) names[[m]] else ""
    if (nzchar(own)) sprintf("%s (%s)", own, m) else m
  }, character(1), USE.NAMES = FALSE)
}

# "40 from class-a and 2 from a link with no marker", or "all from class-a".
sframe_place_split <- function(tally, names = NULL) {
  if (is.null(tally) || !length(tally)) return("")
  words <- sframe_place_words(names(tally), names)
  if (length(tally) == 1L) return(paste("all from", words))
  sframe_and_list(paste(tally, "from", words))
}

# The lines the print method and SurveyStudio's Quality screen show.
sframe_place_lines <- function(places, names = NULL) {
  if (is.null(places)) return(character(0))
  known <- nzchar(places$place) & places$place != sframe_place_unknown
  small <- places$place[known & places$n < sframe_place_small]
  words <- sframe_place_words(places$place, names)
  c("Responses by place, from the marker in the link each respondent opened:",
    sprintf("%s: %s", sub("^a link", "A link", words),
            vapply(places$n, sframe_count_noun, character(1), noun = "response")),
    "A forwarded link keeps its marker, so a count says which link was opened.",
    if (length(small))
      sprintf("%s gave fewer than %d responses, so the marker can help identify who answered. Take the column %s out of any data you share.",
              sframe_and_list(sframe_place_words(small, names)), sframe_place_small, sframe_place_column))
}

# The report's sentence, over every response received.
sframe_report_place_sentence <- function(qr) {
  p <- if (inherits(qr, "sframe_quality_report")) qr$places
  if (is.null(p)) return(NULL)
  n <- sum(p$n)
  from <- sframe_place_words(p$place)
  first <- paste(if (nrow(p) > 1L) sframe_count_noun(p$n[1], "response")
                 else if (n == 1L) "the 1 response" else sprintf("all %d responses", n),
                 "came from", from[1])
  paste0("By the link each respondent opened, ",
         sframe_and_list(c(first, paste(p$n, "from", from)[-1])),
         ". A forwarded link keeps its marker.")
}
