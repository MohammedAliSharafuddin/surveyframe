# tests/testthat/test-pls-syntax-formative.R
# sframe_syntax_pls() writes a formative construct with mode B weights and
# every other construct with seminr's default mode A, so fitting the
# generated syntax estimates the model the instrument declares.

formative_model <- function() {
  sframe_model_spec(
    id = "cr", type = "pls_sem", engine = "seminr",
    constructs = list(
      sframe_construct("QUAL", items = paste0("qual_", 1:8), mode = "formative"),
      sframe_construct("COMP", items = paste0("comp_", 1:3), mode = "reflective"),
      sframe_construct("LIKE", items = paste0("like_", 1:3), mode = "composite"),
      sframe_construct("CUSA", items = "cusa", mode = "single_item")
    ),
    paths = list(sframe_path("QUAL", "COMP"), sframe_path("QUAL", "LIKE"),
                 sframe_path("COMP", "CUSA"), sframe_path("LIKE", "CUSA"))
  )
}

test_that("a formative construct is written with mode B weights, and no other", {
  code <- sframe_syntax_pls(formative_model())
  lines <- strsplit(code, "\n", fixed = TRUE)[[1]]
  qual <- grep('composite("QUAL"', lines, fixed = TRUE, value = TRUE)
  expect_length(qual, 1)
  expect_match(qual, "weights = mode_B", fixed = TRUE)
  for (id in c("COMP", "LIKE", "CUSA")) {
    line <- grep(sprintf('composite("%s"', id), lines, fixed = TRUE, value = TRUE)
    expect_length(line, 1)
    expect_false(grepl("mode_B", line, fixed = TRUE), info = id)
  }
})

test_that("the generated syntax fits the same model as seminr built by hand", {
  skip_if_not_installed("seminr")
  data <- seminr::corp_rep_data
  code <- sframe_syntax_pls(formative_model())
  exprs <- parse(text = code)
  env <- new.env(parent = globalenv())
  assign("data", data, envir = env)
  for (e in exprs) {
    txt <- paste(deparse(e), collapse = " ")
    if (grepl("bootstrap_model|boot_model|boot_summary|predict_pls|model_summary", txt)) next
    suppressMessages(eval(e, envir = env))
  }
  generated <- get("pls_model", envir = env)

  mm <- seminr::constructs(
    seminr::composite("QUAL", seminr::multi_items("qual_", 1:8), weights = seminr::mode_B),
    seminr::composite("COMP", seminr::multi_items("comp_", 1:3)),
    seminr::composite("LIKE", seminr::multi_items("like_", 1:3)),
    seminr::composite("CUSA", seminr::single_item("cusa"))
  )
  sm <- seminr::relationships(
    seminr::paths(from = "QUAL", to = c("COMP", "LIKE")),
    seminr::paths(from = c("COMP", "LIKE"), to = "CUSA")
  )
  by_hand <- suppressMessages(seminr::estimate_pls(data, mm, sm))
  # seminr orders constructs as the syntax lists the paths, so compare by name.
  lv <- colnames(by_hand$path_coef)
  mv <- rownames(by_hand$outer_weights)
  expect_equal(generated$path_coef[lv, lv], by_hand$path_coef, tolerance = 1e-10)
  expect_equal(generated$outer_weights[mv, lv], by_hand$outer_weights, tolerance = 1e-10)
})

test_that("the analysis plan and the report give the same syntax as sframe_syntax_pls()", {
  m <- formative_model()
  items <- c(paste0("qual_", 1:8), paste0("comp_", 1:3), paste0("like_", 1:3), "cusa")
  ins <- sframe_instrument("Formative", components = lapply(items, function(i) sframe_item(i, i, type = "numeric")),
                           models = list(m))
  sframe_plan(ins) <- list(list(id = "B1", research_question = "q", family = "measurement",
                                method = "seminr_syntax", roles = list(model = "cr")))
  data <- as.data.frame(matrix(1, 2, length(items), dimnames = list(NULL, items)))
  plan <- suppressWarnings(run_analysis_plan(data, ins, scored = FALSE))
  expect_identical(plan$B1$syntax, sframe_syntax_pls(m))
  expect_match(plan$B1$syntax, 'composite("QUAL", multi_items("qual_", 1:8), weights = mode_B)', fixed = TRUE)
  # The built-in report prints the model section from the same function.
  section <- surveyframe:::.render_report_model_section(ins)
  expect_match(section, "weights = mode_B", fixed = TRUE)
  expect_identical(lengths(regmatches(section, gregexpr("mode_B", section, fixed = TRUE))), 1L)
})

test_that("SurveyBuilder's model syntax writes mode B for a formative construct only", {
  skip_if_not_installed("V8")
  ctx <- builder_context()
  ctx$eval(paste0(
    "var __m = {id:'cr', type:'pls_sem', measurement:{constructs:[",
    "{id:'QUAL', mode:'formative', items:['q1','q2','q3']},",
    "{id:'COMP', mode:'reflective', items:['c1','c2','c3']}]},",
    "structural:{paths:[{from:'QUAL', to:'COMP'}]}};",
    "currentModel = function(){ return __m; };",
    "var __out = {value:''}; var __get = document.getElementById;",
    "document.getElementById = function(id){ return id === 'modelSyntaxOut' ? __out : __get.call(document, id); };",
    "exportModelSyntax();"))
  out <- ctx$get("__out.value")
  expect_match(out, 'composite("QUAL", c("q1", "q2", "q3"), weights = mode_B)', fixed = TRUE)
  expect_match(out, 'composite("COMP", c("c1", "c2", "c3"))', fixed = TRUE)
})
