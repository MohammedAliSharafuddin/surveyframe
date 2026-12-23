# tests/testthat/test-method-registry.R
#
# sframe_method_registry() is the 1 list of plan methods a tool reads. It is
# generated from SurveyBuilder's ANALYSIS_REGISTRY, and these tests hold it
# equal to the builder, to SurveyStudio's registry, to the plan's dispatch
# and to the method chooser, so a method added to 1 of them and not the
# others fails here.

reg_builder <- function() {
  html <- readLines(system.file("builder", "survey_builder.html", package = "surveyframe"),
                    warn = FALSE, encoding = "UTF-8")
  start <- grep("^var ANALYSIS_REGISTRY=\\{", html)
  end <- start
  while (!startsWith(html[end], "};")) end <- end + 1
  ctx <- V8::v8()
  ctx$eval(paste(html[start:end], collapse = "\n"))
  ctx$get("ANALYSIS_REGISTRY", simplifyVector = FALSE)
}

reg_studio <- function() {
  ex <- parse(system.file("shiny", "app.R", package = "surveyframe"), keep.source = FALSE)
  pick <- function(name) Filter(function(e) is.call(e) && identical(e[[1]], as.name("<-")) &&
                                  identical(e[[2]], as.name(name)), as.list(ex))
  env <- new.env(parent = asNamespace("surveyframe"))
  for (n in c("analysis_role", "analysis_registry")) for (e in pick(n)) eval(e, env)
  env$analysis_registry
}

test_that("the registry lists every method the plan runs, and no other", {
  r <- sframe_method_registry()
  expect_s3_class(r, "data.frame")
  expect_false(anyDuplicated(r$id) > 0)
  dispatch <- surveyframe:::sframe_dispatch_methods()
  aliases <- surveyframe:::.sframe_method_aliases
  expect_setequal(r$id, setdiff(dispatch, names(aliases)))
  expect_true(all(aliases %in% r$id))
})

test_that("the registry file is what the generator writes from SurveyBuilder", {
  skip_if_not_installed("V8")
  b <- reg_builder()
  raw <- surveyframe:::sframe_method_registry_raw()
  expect_identical(vapply(raw, `[[`, "", "id"), names(b))
  for (m in raw) {
    bm <- b[[m$id]]
    expect_identical(m$family, bm$family, info = m$id)
    expect_identical(m$label, bm$label, info = m$id)
    expect_identical(vapply(m$roles, `[[`, "", "id"), vapply(bm$roles, `[[`, "", "id"), info = m$id)
    expect_identical(vapply(m$roles, function(x) as.integer(x$min), 1L),
                     vapply(bm$roles, function(x) as.integer(x$min), 1L), info = m$id)
    expect_identical(lapply(m$roles, function(x) as.character(unlist(x$levels))),
                     lapply(bm$roles, function(x) as.character(unlist(x$levels))), info = m$id)
  }
})

test_that("SurveyStudio's registry names the same methods, families and roles", {
  st <- reg_studio()
  r <- sframe_method_registry()
  roles <- attr(r, "roles")
  expect_setequal(names(st), r$id)
  for (id in r$id) {
    expect_identical(st[[id]]$family, r$family[r$id == id], info = id)
    expect_identical(st[[id]]$label, r$label[r$id == id], info = id)
    expect_identical(vapply(st[[id]]$roles, `[[`, "", "id"), vapply(roles[[id]], `[[`, "", "id"), info = id)
    expect_identical(vapply(st[[id]]$roles, function(x) as.integer(x$min), 1L),
                     vapply(roles[[id]], function(x) as.integer(x$min), 1L), info = id)
  }
})

test_that("every method the chooser leads to is in the registry", {
  tree <- jsonlite::fromJSON(system.file("extdata", "method_tree.json", package = "surveyframe"),
                             simplifyVector = FALSE)
  ids <- character(0)
  walk <- function(node) {
    if (identical(node$k, "run")) ids <<- c(ids, node$id)
    for (ch in node$c %||% list()) walk(ch)
  }
  for (ch in tree$charts) walk(ch$root)
  expect_true(all(unique(ids) %in% sframe_method_registry()$id),
              info = paste(setdiff(ids, sframe_method_registry()$id), collapse = ", "))
})

test_that("every package a method needs is in Suggests, and syntax methods need no data", {
  r <- sframe_method_registry()
  desc <- read.dcf(system.file("DESCRIPTION", package = "surveyframe"), fields = "Suggests")[1, 1]
  suggests <- trimws(sub("\\(.*$", "", strsplit(gsub("\n", " ", desc), ",")[[1]]))
  pk <- unique(unlist(strsplit(r$packages[nzchar(r$packages)], ", ")))
  expect_true(all(pk %in% suggests), info = paste(setdiff(pk, suggests), collapse = ", "))
  expect_true(all(names(surveyframe:::.sframe_method_packages) %in% r$id))
  expect_identical(sort(r$id[!r$needs_data]), sort(c("cfa_lavaan_syntax", "sem_lavaan_syntax", "seminr_syntax")))
  m <- sframe_method_registry(family = "model")
  expect_true(all(m$family == "model"))
  expect_identical(names(attr(m, "roles")), m$id)
})
