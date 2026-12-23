# R/method_registry.R

# The packages a method needs beyond surveyframe's imports. Each is in
# Suggests, and the method stops with a plain message when it is missing.
# Read from the runners' own sframe_require_*() calls.
.sframe_method_packages <- list(
  regression_logistic_ordinal = "MASS",
  regression_logistic_multinomial = "nnet",
  firth_logistic = "logistf",
  reliability_omega = c("psych", "GPArotation"),
  efa_readiness = "psych",
  efa_solution = "psych",
  pca = "psych",
  efa = "psych",
  cfa_fit = "lavaan",
  sem_fit = "lavaan",
  invariance = "lavaan",
  pls_sem_fit = "seminr",
  tidy_sentiment = "tidytext",
  topic_model_lda = c("tidytext", "topicmodels"),
  stm_topics = c("tidytext", "stm"),
  quanteda_dfm = "quanteda",
  co_occurrence_network = "igraph"
)

# Methods that write lavaan or seminr syntax from a saved model and read no
# responses. pls_sem is an alias of seminr_syntax that the dispatch accepts.
.sframe_syntax_only_methods <- c("cfa_lavaan_syntax", "sem_lavaan_syntax", "seminr_syntax")
.sframe_method_aliases <- c(pls_sem = "seminr_syntax")

sframe_method_registry_raw <- function() {
  path <- system.file("extdata", "method_registry.json", package = "surveyframe")
  if (!nzchar(path)) rlang::abort("The method registry file is missing from this installation.",
                                  class = "sframe_error")
  jsonlite::fromJSON(path, simplifyVector = FALSE)$methods
}

#' The analysis plan's methods, as 1 table
#'
#' Lists every method an analysis plan can declare: its id, the family it
#' belongs to, its label, the roles a plan fills for it, whether it needs
#' response data, the optional packages it needs and the references it cites.
#' SurveyBuilder, SurveyStudio and [run_analysis_plan()] read the same list,
#' and a test holds the 3 equal, so a tool that builds a plan from this table
#' declares methods the package runs.
#'
#' @param family Optional character vector of families to keep, such as
#'   `"measurement"` or `"model"`.
#' @return A data frame with 1 row per method and the columns `id`, `family`,
#'   `label`, `roles` (each role as `id (min to max)`), `needs_data`,
#'   `packages`, `output` and `references`. The full role definitions, with
#'   the measurement levels each role takes, are in the attribute
#'   `"roles"`, a list named by method id.
#' @export
#' @family Plan functions
#' @examples
#' reg <- sframe_method_registry()
#' nrow(reg)
#' reg[reg$family == "model", c("id", "label", "packages")]
sframe_method_registry <- function(family = NULL) {
  raw <- sframe_method_registry_raw()
  ids <- vapply(raw, function(m) m$id, character(1))
  role_text <- vapply(raw, function(m) {
    if (!length(m$roles)) return("")
    paste(vapply(m$roles, function(r) {
      hi <- if (r$max >= 99) "any number" else r$max
      sprintf("%s (%s to %s)", r$id, r$min, hi)
    }, character(1)), collapse = ", ")
  }, character(1))
  pk <- vapply(ids, function(id) paste(.sframe_method_packages[[id]] %||% character(0), collapse = ", "),
               character(1), USE.NAMES = FALSE)
  out <- data.frame(
    id = ids,
    family = vapply(raw, function(m) m$family, character(1)),
    label = vapply(raw, function(m) m$label, character(1)),
    roles = role_text,
    needs_data = !ids %in% .sframe_syntax_only_methods,
    packages = pk,
    output = vapply(raw, function(m) m$output %||% "", character(1)),
    references = vapply(raw, function(m) paste(unlist(m$references), collapse = ", "), character(1)),
    stringsAsFactors = FALSE
  )
  roles <- stats::setNames(lapply(raw, function(m) m$roles), ids)
  if (!is.null(family)) {
    keep <- out$family %in% family
    out <- out[keep, , drop = FALSE]
    roles <- roles[keep]
  }
  rownames(out) <- NULL
  attr(out, "roles") <- roles
  out
}
