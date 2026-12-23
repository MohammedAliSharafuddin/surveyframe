# data-raw/build_integration_contract.R
#
# Writes inst/integration_contract.json: the functions another program
# (Studio, Ethos, the MCP server, a plugin) may call, each with its
# arguments in order, their defaults as written and the class it returns.
# tests/testthat/test-integration-contract.R compares the file with the
# live functions, so a renamed, removed or reordered argument fails the
# suite. Regenerate only for a change that is meant, and say it in NEWS.md.
# Run from the package root: Rscript data-raw/build_integration_contract.R
suppressMessages(pkgload::load_all(".", quiet = TRUE))

returns <- c(
  sframe_instrument = "sframe", read_sframe = "sframe", write_sframe = "character (the path, invisibly)",
  validate_sframe = "sframe_validation", amend_sframe = "sframe",
  read_responses = "data.frame", run_analysis_plan = "sframe_analysis_results",
  render_report = "character (the path, invisibly)",
  sframe_registration_answers = "data.frame",
  sframe_method_registry = "data.frame", sframe_bundle = "sframe_bundle",
  verify_bundle = "sframe_bundle_check", sframe_number_check = "sframe_number_check",
  sframe_ai_entry = "sframe_ai_entry", sframe_ai_log = "sframe_ai_log",
  sframe_author_declaration = "character", sframe_review = "sframe_review",
  sframe_pilot = "sframe_pilot", sframe_check_record = "logical")

fns <- lapply(names(returns), function(f) {
  fm <- formals(get(f, envir = asNamespace("surveyframe")))
  list(name = f,
       arguments = lapply(names(fm), function(a) list(
         name = a,
         default = if (identical(fm[[a]], quote(expr = ))) NULL else paste(deparse(fm[[a]]), collapse = " "))),
       returns = unname(returns[[f]]))
})
contract <- list(
  contract = "surveyframe integration contract",
  contract_version = 1L,
  surveyframe = as.character(utils::packageVersion("surveyframe")),
  note = paste("From 0.6 these functions keep their names, their arguments in this order and their",
               "return classes. A new argument may be added at the end with a default. Anything else",
               "is a breaking change and moves the major version."),
  functions = fns)
writeLines(jsonlite::toJSON(contract, auto_unbox = TRUE, pretty = TRUE, null = "null"),
           file.path("inst", "integration_contract.json"))
