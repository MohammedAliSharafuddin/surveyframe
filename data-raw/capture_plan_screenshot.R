# data-raw/capture_plan_screenshot.R
# The Plan stage of Run a study in SurveyStudio: the paired template's first
# research question open in SurveyStudio's Plan dialog, written to
# pkgdown/assets/templates/paired/plan.png and copied to
# vignettes/figures/two-ways-plan.png.
#
# Run from the repository root:  Rscript data-raw/capture_plan_screenshot.R
pkg_root <- normalizePath(".")
devtools::load_all(pkg_root, quiet = TRUE)
stopifnot(requireNamespace("chromote", quietly = TRUE),
          requireNamespace("callr", quietly = TRUE))

VIEW_W <- 1280L
VIEW_H <- 800L
js <- function(b, code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
shiny_idle <- paste0("!!(window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected()) && ",
                     "!document.documentElement.classList.contains('shiny-busy')")
wait_for <- function(b, code, secs = 120) {
  for (i in seq_len(secs * 2)) {
    if (isTRUE(tryCatch(js(b, code), error = function(e) FALSE))) return(invisible(TRUE))
    Sys.sleep(0.5)
  }
  stop("Timed out waiting for: ", code)
}
wait_stable <- function(b, secs = 240) {
  calm <- 0
  for (i in seq_len(secs * 2)) {
    calm <- if (isTRUE(tryCatch(js(b, shiny_idle), error = function(e) FALSE))) calm + 1 else 0
    if (calm >= 6) return(invisible(TRUE))
    Sys.sleep(0.5)
  }
  stop("SurveyStudio never settled.")
}

port <- httpuv::randomPort()
proc <- callr::r_bg(function(root, port) {
  devtools::load_all(root, quiet = TRUE)
  launch_studio(demo = "paired", port = port, launch.browser = FALSE)
}, args = list(root = pkg_root, port = port))
b <- NULL
tryCatch({
  b <- chromote::ChromoteSession$new(width = VIEW_W, height = VIEW_H)
  url <- sprintf("http://127.0.0.1:%d", port)
  for (i in 1:150) {
    up <- tryCatch({ b$Page$navigate(url); TRUE }, error = function(e) FALSE)
    if (up && isTRUE(tryCatch(js(b, "!!window.Shiny"), error = function(e) FALSE))) break
    Sys.sleep(0.4)
  }
  wait_stable(b)
  # Plan from the sidebar, as a user opens it.
  js(b, "$('.studio-nav a[data-nav=\"plan\"]').click(); true")
  frame <- "document.getElementById('design_frame').contentWindow"
  wait_for(b, paste0("(function(){var w=", frame, ";return !!(w&&w.S&&w.S.analysis_plan&&w.S.analysis_plan.length&&w.openRQModal);})()"))
  Sys.sleep(2)
  js(b, paste0("(function(){var w=", frame, ";w.openRQModal(w.S.analysis_plan[0].id);return true;})()"))
  Sys.sleep(2)
  wait_stable(b)
  out <- file.path(pkg_root, "pkgdown", "assets", "templates", "paired", "plan.png")
  b$screenshot(filename = out, cliprect = c(0, 0, VIEW_W, VIEW_H))
  system2("convert", c(shQuote(out), "-resize", "1000x", "-colors", "256", "-strip", shQuote(out)),
          stdout = FALSE, stderr = FALSE)
  file.copy(out, file.path(pkg_root, "vignettes", "figures", "two-ways-plan.png"), overwrite = TRUE)
  cat(sprintf("  plan.png %d KB\n", round(file.size(out) / 1024)))
}, finally = {
  if (!is.null(b)) try(b$close(), silent = TRUE)
  proc$kill_tree()
})
