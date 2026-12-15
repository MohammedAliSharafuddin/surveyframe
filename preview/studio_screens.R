# preview/studio_screens.R
#
# Screenshots of SurveyStudio from the installed build at 7 window sizes:
# the first screen, then the two_group demo on Dashboard, Design, Quality
# and Export.

library(surveyframe)
out <- "studio-screens"
dir.create(out, showWarnings = FALSE)

start_app <- function(demo) {
  port <- httpuv::randomPort()
  proc <- callr::r_bg(function(port, demo) {
    library(surveyframe)
    launch_studio(demo = demo, path = tempdir(), port = port, launch.browser = FALSE)
  }, args = list(port, demo))
  url <- paste0("http://127.0.0.1:", port)
  for (i in 1:240) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  list(proc = proc, url = url)
}

sizes <- list(
  list(name = "1920x1080", w = 1920, h = 1080, dpr = 1, touch = FALSE),
  list(name = "1366x768", w = 1366, h = 768, dpr = 1, touch = FALSE),
  list(name = "1280x720-dpr2", w = 1280, h = 720, dpr = 2, touch = FALSE),
  list(name = "1024x768-touch", w = 1024, h = 768, dpr = 1, touch = TRUE),
  list(name = "820x1180-touch", w = 820, h = 1180, dpr = 1, touch = TRUE),
  list(name = "768x1024-touch", w = 768, h = 1024, dpr = 1, touch = TRUE),
  list(name = "390x844-touch", w = 390, h = 844, dpr = 1, touch = TRUE)
)

shoot <- function(b, file) {
  shot <- b$Page$captureScreenshot(format = "png")
  writeBin(jsonlite::base64_dec(shot$data), file.path(out, file))
  cat("wrote", file, "\n")
}

js <- function(b, code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
wait <- function(b, cond, n = 120) {
  for (i in 1:n) {
    if (isTRUE(tryCatch(js(b, cond), error = function(e) FALSE))) return(TRUE)
    Sys.sleep(0.5)
  }
  FALSE
}

run <- function(demo, screens) {
  app <- start_app(demo)
  on.exit(app$proc$kill(), add = TRUE)
  for (s in sizes) {
    b <- chromote::ChromoteSession$new(width = s$w, height = s$h)
    b$Emulation$setDeviceMetricsOverride(width = s$w, height = s$h,
      deviceScaleFactor = s$dpr, mobile = s$touch)
    b$Emulation$setTouchEmulationEnabled(enabled = s$touch, maxTouchPoints = if (s$touch) 5L else 1L)
    loaded <- b$Page$loadEventFired(wait_ = FALSE)
    b$Page$navigate(app$url, wait_ = FALSE)
    b$wait_for(loaded)
    wait(b, "window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected()")
    Sys.sleep(4)
    for (sc in screens) {
      if (!identical(sc, "start")) {
        js(b, sprintf("$('[data-tab=\"%s\"]').first().click(); true", sc))
        wait(b, sprintf("$('#screen-%s').hasClass('active')", sc), n = 40)
        Sys.sleep(if (sc == "design") 6 else 3)
      }
      try(shoot(b, sprintf("%s_%s.png", s$name, sc)))
    }
    b$close()
  }
}

run(NULL, "start")
run("two_group", c("dashboard", "design", "collect", "quality", "analysis", "export"))

# The images as base64 text in the log, phone and tablet sizes first.
files <- list.files(out, pattern = "[.]png$", full.names = TRUE)
files <- files[order(!grepl("^(390|768|820)", basename(files)))]
for (f in files) {
  cat("SHOT-BEGIN", basename(f), "\n")
  b64 <- jsonlite::base64_enc(readBin(f, "raw", file.info(f)$size))
  for (i in seq(1, nchar(b64), by = 8000)) cat(substr(b64, i, i + 7999), "\n", sep = "")
  cat("SHOT-END", basename(f), "\n")
}
