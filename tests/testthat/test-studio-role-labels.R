# tests/testthat/test-studio-role-labels.R
#
# Studio's role pickers listed a variable as "pu - Perceived Usefulness",
# with a dash and the id first. A variable now reads by its label, with the
# id in brackets, as the plan and the registration print it.

role_label_env <- function() {
  app <- system.file("shiny", "app.R", package = "surveyframe")
  skip_if(!nzchar(app) || !file.exists(app), "studio app not available")
  txt <- readLines(app, warn = FALSE)
  from <- grep("^studio_level_meta <- function", txt)[1]
  to   <- grep("^studio_flatten_roles <- function", txt)[1]
  skip_if(is.na(from) || is.na(to), "studio helpers not found")
  env <- new.env()
  eval(parse(text = paste(txt[from:(to - 1)], collapse = "\n")), envir = env)
  env
}

test_that("a role picker shows the label first and the id in brackets", {
  env <- role_label_env()
  catalog <- list(
    list(id = "pu", label = "Perceived Usefulness", level = "interval"),
    list(id = "age", label = "age", level = "interval"),
    list(id = "x1", label = "", level = "interval"))
  choices <- env$studio_role_choices(list(id = "dv", levels = "interval"), catalog, list())
  expect_identical(names(choices), c("Perceived Usefulness (pu)", "age", "x1"))
  expect_identical(unname(choices), c("pu", "age", "x1"))
  expect_false(any(grepl(" - ", names(choices), fixed = TRUE)))
})
