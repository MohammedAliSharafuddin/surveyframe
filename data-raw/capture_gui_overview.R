# data-raw/capture_gui_overview.R
# The 3 SurveyStudio screenshots of the GUI overview vignette
# (vignettes/surveybuilder-gui-overview.Rmd), on the input_types demo, which
# has 120 responses:
#   vignettes/figures/gui-studio-responses.png  the Responses screen
#   vignettes/figures/gui-studio-analysis.png   RQ 1's result card on Analyse
#   vignettes/figures/gui-dashboard.png         the Explore screen, Overview
# and the 5 screenshots of Run a study in SurveyStudio, copied from the paired
# template's set (pkgdown/assets/templates/paired, made by
# data-raw/capture_study_screenshots.R) to vignettes/figures/two-ways-*.png.
#
# Run from the repository root:  Rscript data-raw/capture_gui_overview.R
pkg_root <- normalizePath(".")
devtools::load_all(pkg_root, quiet = TRUE)
stopifnot(requireNamespace("chromote", quietly = TRUE),
          requireNamespace("callr", quietly = TRUE))

VIEW_W <- 1280L
VIEW_H <- 800L
OUT_W <- 1000L
fig_dir <- file.path(pkg_root, "vignettes", "figures")

shrink <- function(path) {
  system2("convert", c(shQuote(path), "-resize", paste0(OUT_W, "x"),
                       "-colors", "256", "-strip", shQuote(path)),
          stdout = FALSE, stderr = FALSE)
  if (nzchar(Sys.which("optipng"))) {
    system2("optipng", c("-quiet", "-o2", shQuote(path)), stdout = FALSE, stderr = FALSE)
  }
  cat(sprintf("  %-28s %4d KB\n", basename(path), round(file.size(path) / 1024)))
}
js <- function(b, code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
shiny_idle <- paste0("!!(window.Shiny && Shiny.shinyapp && Shiny.shinyapp.isConnected()) && ",
                     "!document.documentElement.classList.contains('shiny-busy')")
wait_stable <- function(b, secs = 240) {
  calm <- 0
  for (i in seq_len(secs * 2)) {
    calm <- if (isTRUE(tryCatch(js(b, shiny_idle), error = function(e) FALSE))) calm + 1 else 0
    if (calm >= 6) return(invisible(TRUE))
    Sys.sleep(0.5)
  }
  stop("SurveyStudio never settled.")
}

shoot <- function(screen, file, prepare = NULL, ready = NULL) {
  port <- httpuv::randomPort()
  proc <- callr::r_bg(function(root, port, screen) {
    devtools::load_all(root, quiet = TRUE)
    launch_studio(demo = "input_types", port = port, launch.browser = FALSE)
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
    # Opened from the sidebar, as a user does: a screen named at launch
    # leaves the Analyse results undrawn.
    js(b, sprintf("(function(){var a=document.querySelector('.studio-nav a[data-tab=\"%s\"]');if(a)a.click();return !!a;})()", screen))
    Sys.sleep(1)
    wait_stable(b)
    if (!is.null(ready)) {
      for (i in 1:120) {
        if (isTRUE(tryCatch(js(b, ready), error = function(e) FALSE))) break
        Sys.sleep(0.5)
      }
      wait_stable(b)
    }
    Sys.sleep(2)
    if (!is.null(prepare)) {
      js(b, prepare)
      Sys.sleep(2)
      wait_stable(b)
    }
    out <- file.path(fig_dir, file)
    b$screenshot(filename = out, cliprect = c(0, 0, VIEW_W, VIEW_H))
    shrink(out)
  }, finally = {
    if (!is.null(b)) try(b$close(), silent = TRUE)
    proc$kill_tree()
  })
}

shoot("responses", "gui-studio-responses.png")
# Analyse: RQ 1's result card under the screen title.
shoot("analysis", "gui-studio-analysis.png",
      ready = "!!document.querySelector('#analysis img, [id^=analysis] img, .result-canvas-block img')",
      prepare = paste0(
        "(function(){var hs=[].slice.call(document.querySelectorAll('.card-title'));",
        "var t=hs.find(function(e){return e.textContent.trim()==='RQ 1'&&e.offsetParent;});",
        "var c=t&&t.closest('.card');if(!c)return false;",
        # Every card above RQ 1 (the Declared plan) is hidden for the picture,
        # so the result card sits under the screen title.
        "var p=c.previousElementSibling;while(p){p.style.display='none';p=p.previousElementSibling;}",
        "var q=c.parentElement;while(q&&q!==document.body){var s=q.previousElementSibling;",
        "while(s){if(!s.querySelector('.screen-title')&&!s.classList.contains('screen-title')&&s.querySelector('.card-title'))s.style.display='none';s=s.previousElementSibling;}q=q.parentElement;}",
        "window.scrollTo(0,0);document.querySelectorAll('*').forEach(function(e){if(e.scrollTop)e.scrollTop=0;});return true;})()"))
shoot("dashboard", "gui-dashboard.png")

# Run a study in SurveyStudio: the paired template's 5 stages.
src <- file.path(pkg_root, "pkgdown", "assets", "templates", "paired")
for (stage in c("design", "collect", "check", "analyse", "report")) {
  out <- file.path(fig_dir, sprintf("two-ways-%s.png", stage))
  file.copy(file.path(src, sprintf("%s.png", stage)), out, overwrite = TRUE)
  cat(sprintf("  %-28s %4d KB\n", basename(out), round(file.size(out) / 1024)))
}
