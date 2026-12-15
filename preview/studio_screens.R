# preview/studio_screens.R
#
# Screenshots of SurveyStudio from the installed build at 3 window sizes:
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
  list(name = "1366x768", w = 1366, h = 768, dpr = 1, touch = FALSE),
  list(name = "390x844-touch", w = 390, h = 844, dpr = 1, touch = TRUE),
  list(name = "360x740-touch", w = 360, h = 740, dpr = 2, touch = TRUE)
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
        js(b, sprintf(paste0("var t = $('.studio-tab[data-stage=\"%s\"]:visible').first();",
                             " if (!t.length) t = $('[data-tab=\"%s\"]').first(); t.click(); true"), sc, sc))
        wait(b, sprintf("$('#screen-%s').hasClass('active')", sc), n = 40)
        Sys.sleep(if (sc == "design") 6 else 3)
      }
      try(shoot(b, sprintf("%s_%s.png", s$name, sc)))
      if (sc == "export" && s$w < 600) {
        cat("EXPORT-LAYOUT", s$name, js(b, paste0(
          "JSON.stringify($('#screen-export .screen-head, #screen-export .screen-head-actions,",
          " #screen-export .screen-head-actions > *, #screen-export .screen-head-actions .btn').toArray().map(function(e) {",
          " var c = getComputedStyle(e), r = e.getBoundingClientRect();",
          " return [e.tagName, e.id, e.className, c.display, c.width, c.maxWidth, c.alignSelf, Math.round(r.left), Math.round(r.width)]; }))")), "\n")
      }
    }
    b$close()
  }
}

run(NULL, "start")
run("two_group", c("design", "plan", "host", "collect", "responses", "quality", "dashboard", "export"))

# The images as base64 text in the log, phone and tablet sizes first.
files <- list.files(out, pattern = "[.]png$", full.names = TRUE)
files <- files[order(!grepl("^(360|390)", basename(files)))]
for (f in files) {
  cat("SHOT-BEGIN", basename(f), "\n")
  b64 <- jsonlite::base64_enc(readBin(f, "raw", file.info(f)$size))
  for (i in seq(1, nchar(b64), by = 8000)) cat(substr(b64, i, i + 7999), "\n", sep = "")
  cat("SHOT-END", basename(f), "\n")
}
