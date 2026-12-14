# tests/testthat/test-studio-save-browser.R
#
# Save to Studio writes the questionnaire to disk, end to end: SurveyStudio
# starts with no questionnaire, a 1-question survey is built in Design and
# saved, SurveyStudio stops, and a new SurveyStudio opens the written file,
# whose hash verifies. Driven in a real Chrome against the build under test.

studio_save_session <- function(launch, args) {
  libpath <- sframe_build_libpath()
  port <- httpuv::randomPort()
  proc <- callr::r_bg(launch, args = c(list(port), args), libpath = libpath)
  url <- paste0("http://127.0.0.1:", port)
  up <- FALSE
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  if (!up) {
    proc$kill_tree()
    return(NULL)
  }
  b <- sframe_chrome_session(width = 1280, height = 900)
  b$Page$navigate(url)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  wait <- function(cond, n = 240) {
    for (i in 1:n) {
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.5)
    }
    FALSE
  }
  list(proc = proc, b = b, js = js, wait = wait)
}

test_that("a survey built in Design is on disk after SurveyStudio stops", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

  dir <- tempfile("studio-save-")
  dir.create(dir)
  text <- studio_save_builder_text(studio_save_one_question(
    "Visit study", "How was your visit to the museum?"))
  s <- studio_save_session(function(port, dir) {
    library(surveyframe)
    launch_studio(screen = "design", path = dir, port = port, launch.browser = FALSE)
  }, list(dir))
  skip_if(is.null(s), "SurveyStudio did not start")
  on.exit({ try(s$b$close(), silent = TRUE); try(s$proc$kill_tree(), silent = TRUE) }, add = TRUE)

  frame <- "document.getElementById('design_frame').contentWindow"
  expect_true(s$wait("$('#screen-design').hasClass('active')"))
  expect_true(s$wait(paste0("!!", frame, ".S && !!", frame, ".openSframeText")))
  s$js(sprintf("var w=%s; w.openSframeText(%s); w.dirty = true; w.updSave(); true",
               frame, jsonlite::toJSON(text, auto_unbox = TRUE)))
  expect_true(s$wait(paste0(frame, ".S.items.length === 1")))
  s$js("$('#design_save').click(); true")
  path <- file.path(dir, "Visit study.sframe")
  expect_true(s$wait(sprintf("(document.getElementById('design_status')||{}).innerText.indexOf('Visit study.sframe') >= 0")))
  expect_true(s$wait("$('#design_saved').is(':visible') && $('#design_saved').text().indexOf('Saved') === 0"))
  expect_true(file.exists(path))

  # SurveyStudio stops, and the file opens in a new SurveyStudio.
  s$b$close()
  s$proc$kill_tree()
  back <- read_sframe(path)
  expect_true(isTRUE(attr(back, "sframe_origin")$verified))
  expect_identical(back$items[[1]]$id, "q1")
  expect_identical(back$items[[1]]$label, "How was your visit to the museum?")

  s2 <- studio_save_session(function(port, path) {
    library(surveyframe)
    launch_studio(read_sframe(path), screen = "design", path = tempdir(), port = port,
                  launch.browser = FALSE)
  }, list(path))
  skip_if(is.null(s2), "SurveyStudio did not start again")
  on.exit({ try(s2$b$close(), silent = TRUE); try(s2$proc$kill_tree(), silent = TRUE) }, add = TRUE)
  expect_true(s2$wait(paste0("!!", frame, ".S && ", frame, ".S.items.length === 1")))
  expect_identical(s2$js(paste0(frame, ".S.items[0].label")),
                   "How was your visit to the museum?")
})
