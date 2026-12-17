# tests/testthat/test-report-quarto-no-package.R
#
# With Quarto on the PATH but no copy of surveyframe its R session could
# load (a devtools::load_all() session, say), render_report() said it was
# rendering with Quarto, then quietly wrote the short built-in page, whose
# banner told the reader to install Quarto. Word and PDF stopped with
# Quarto's raw error. render_report() now says plainly that Quarto is
# installed and could not load the package. The probe of Quarto's R is
# mocked, so these tests do not depend on what is installed here.

# A stand-in for Quarto: it answers --version and fails every render with
# `log` on its output.
fake_failing_quarto <- function(log) {
  dir <- tempfile("fake-quarto-")
  dir.create(dir)
  path <- file.path(dir, "quarto")
  writeLines(c(
    "#!/bin/sh",
    "if [ \"$1\" = \"--version\" ]; then echo 9.9.9; exit 0; fi",
    sprintf("echo \"%s\" 1>&2", log),
    "exit 1"
  ), path)
  Sys.chmod(path, "755")
  path
}

no_package_log <- "Error in library(surveyframe) : there is no package called 'surveyframe'"

# The stand-in is a shell script, so it runs on Unix only. These tests pass
# options(surveyframe.use_quarto = TRUE), so they belong to the slow tier
# (test-quarto-build-under-test.R), though nothing here starts the real Quarto.
render_with_fake_quarto <- function(format, log, loads, ...) {
  skip_on_os("windows")
  skip_if_not_slow()
  q <- fake_failing_quarto(log)
  local_mocked_bindings(
    sframe_quarto_find = function(...) list(path = q, version = "9.9.9", source = "PATH"),
    sframe_quarto_r_loads_surveyframe = function(...) loads,
    sframe_latex_engine = function() "",
    .package = "surveyframe"
  )
  old <- options(surveyframe.use_quarto = TRUE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("likert_scale")
  out <- tempfile(fileext = paste0(".", format))
  res <- render_report(d$instrument, data = d$responses, output_file = out,
                       format = format, include_analysis = FALSE, open = FALSE, ...)
  list(res = res, out = out)
}

test_that("an HTML report says Quarto could not load surveyframe", {
  skip_on_os("windows")
  w <- NULL
  r <- withCallingHandlers(
    suppressMessages(render_with_fake_quarto("html", no_package_log, loads = FALSE)),
    sframe_quarto_no_package = function(c) {
      w <<- c
      invokeRestart("muffleWarning")
    })
  expect_s3_class(w, "warning")
  expect_match(conditionMessage(w), "Quarto is installed", fixed = TRUE)
  expect_match(conditionMessage(w), "could not load the surveyframe package", fixed = TRUE)
  expect_match(conditionMessage(w), "devtools::load_all()", fixed = TRUE)
  expect_true(file.exists(r$out))
  doc <- paste(readLines(r$out, warn = FALSE), collapse = "\n")
  expect_match(doc, "Quarto is installed", fixed = TRUE)
  expect_match(doc, "could not load the surveyframe package", fixed = TRUE)
  expect_false(grepl("Install Quarto", doc, fixed = TRUE))
  expect_identical(attr(r$res, "engine"), "html")
})

test_that("the probe alone is enough when Quarto's log says nothing of the package", {
  skip_on_os("windows")
  expect_warning(
    suppressMessages(render_with_fake_quarto("html", "ERROR: something else", loads = FALSE)),
    class = "sframe_quarto_no_package")
})

test_that("Word and PDF stop with a plain message, not Quarto's raw error", {
  skip_on_os("windows")
  for (fmt in c("docx", "pdf")) {
    err <- tryCatch(suppressMessages(render_with_fake_quarto(fmt, no_package_log, loads = FALSE)),
                    error = function(e) e)
    expect_s3_class(err, "sframe_quarto_no_package")
    expect_s3_class(err, "sframe_quarto_failed")
    msg <- conditionMessage(err)
    expect_match(msg, "Quarto is installed", fixed = TRUE)
    expect_match(msg, "could not load the surveyframe package", fixed = TRUE)
    expect_match(msg, if (fmt == "docx") "Word report" else "PDF report", fixed = TRUE)
    expect_false(grepl("there is no package called", msg, fixed = TRUE))
  }
})

test_that("a Quarto failure for another reason keeps its own error", {
  skip_on_os("windows")
  err <- tryCatch(suppressMessages(render_with_fake_quarto("docx", "ERROR: something else", loads = TRUE)),
                  error = function(e) e)
  expect_s3_class(err, "sframe_quarto_failed")
  expect_false(inherits(err, "sframe_quarto_no_package"))
  expect_match(conditionMessage(err), "something else", fixed = TRUE)
})

test_that("with no Quarto the built-in page still asks for Quarto", {
  local_mocked_bindings(
    sframe_quarto_r_loads_surveyframe = function(...) stop("not probed without Quarto"),
    .package = "surveyframe")
  old <- options(surveyframe.use_quarto = FALSE)
  on.exit(options(old), add = TRUE)
  d <- sframe_demo("likert_scale")
  out <- tempfile(fileext = ".html")
  expect_no_warning(suppressMessages(
    render_report(d$instrument, data = d$responses, output_file = out,
                  include_analysis = FALSE, open = FALSE)))
  doc <- paste(readLines(out, warn = FALSE), collapse = "\n")
  expect_match(doc, "Install Quarto for the full formatted report", fixed = TRUE)
})

test_that("the probe asks the R that Quarto runs", {
  skip_on_os("windows")
  fake_r <- function(status) {
    path <- tempfile("Rscript-")
    writeLines(c("#!/bin/sh", sprintf("exit %d", status)), path)
    Sys.chmod(path, "755")
    path
  }
  old <- Sys.getenv("QUARTO_R", unset = NA)
  on.exit(if (is.na(old)) Sys.unsetenv("QUARTO_R") else Sys.setenv(QUARTO_R = old), add = TRUE)
  Sys.setenv(QUARTO_R = fake_r(1L))
  expect_false(surveyframe:::sframe_quarto_r_loads_surveyframe())
  Sys.setenv(QUARTO_R = fake_r(0L))
  expect_true(surveyframe:::sframe_quarto_r_loads_surveyframe())
  # QUARTO_R may name the folder that holds Rscript.
  dir <- tempfile("rbin-")
  dir.create(dir)
  file.copy(fake_r(1L), file.path(dir, "Rscript"))
  Sys.chmod(file.path(dir, "Rscript"), "755")
  Sys.setenv(QUARTO_R = dir)
  expect_false(surveyframe:::sframe_quarto_r_loads_surveyframe())
})
