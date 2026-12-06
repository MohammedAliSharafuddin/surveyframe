# data-raw/capture_readme_images.R
# The README's and the home page's 2 images, generated from the package as it
# is today, never hand-captured:
#   .github/readme/studio.png          SurveyStudio's Design screen on the
#                                      first_survey demo, a question open and
#                                      the survey as a phone shows it
#   .github/readme/plan-document.png   page 1 of the two_group demo's
#   pkgdown/assets/home/plan-document.png  pre-analysis plan (the same file)
# Neither path is in the tarball (.github and pkgdown are in .Rbuildignore).
#
# Run from the repository root:  Rscript data-raw/capture_readme_images.R
pkg_root <- normalizePath(".")
devtools::load_all(pkg_root, quiet = TRUE)
stopifnot(requireNamespace("chromote", quietly = TRUE),
          requireNamespace("callr", quietly = TRUE))

js <- function(b, code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
shrink <- function(path, width) {
  system2("convert", c(shQuote(path), "-resize", paste0(width, "x"),
                       "-colors", "256", "-strip", shQuote(path)),
          stdout = FALSE, stderr = FALSE)
  if (nzchar(Sys.which("optipng"))) {
    system2("optipng", c("-quiet", "-o2", shQuote(path)), stdout = FALSE, stderr = FALSE)
  }
  cat(sprintf("  %-40s %4d KB\n", path, round(file.size(path) / 1024)))
}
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

# 1. SurveyStudio's Design screen, the first question open.
port <- httpuv::randomPort()
proc <- callr::r_bg(function(root, port) {
  devtools::load_all(root, quiet = TRUE)
  launch_studio(demo = "first_survey", screen = "design", port = port, launch.browser = FALSE)
}, args = list(root = pkg_root, port = port))
tryCatch({
  b <- chromote::ChromoteSession$new(width = 1440L, height = 960L)
  url <- sprintf("http://127.0.0.1:%d", port)
  for (i in 1:150) {
    up <- tryCatch({ b$Page$navigate(url); TRUE }, error = function(e) FALSE)
    if (up && isTRUE(tryCatch(js(b, "!!window.Shiny"), error = function(e) FALSE))) break
    Sys.sleep(0.4)
  }
  wait_stable(b)
  for (i in 1:60) {
    ready <- js(b, paste0("(function(){var f=document.getElementById('design_frame');",
                          "var w=f&&f.contentWindow;return !!(w&&w.S&&w.S.items&&w.S.items.length&&w.selItem);})()"))
    if (isTRUE(ready)) break
    Sys.sleep(0.5)
  }
  js(b, paste0("(function(){var w=document.getElementById('design_frame').contentWindow;",
               "var it=w.S.items.find(function(x){return x.id==='attendee_type';})||w.S.items[0];",
               "w.selItem(it.id);if(w.centreWidth)w.centreWidth('mobile');return it.id;})()"))
  Sys.sleep(2)
  wait_stable(b)
  out <- file.path(pkg_root, ".github", "readme", "studio.png")
  b$screenshot(filename = out, cliprect = c(0, 0, 1440, 960))
  shrink(out, 1425L)
}, finally = {
  try(b$close(), silent = TRUE)
  proc$kill_tree()
})

# 2. Page 1 of the two_group demo's pre-analysis plan, from render_report()
# with no data, through Quarto when it is installed.
plan <- tempfile(fileext = ".html")
suppressMessages(render_report(sframe_demo("two_group")$instrument, output_file = plan, open = FALSE))
b <- chromote::ChromoteSession$new(width = 885L, height = 1100L)
b$Page$navigate(paste0("file://", normalizePath(plan)))
Sys.sleep(3)
out <- file.path(pkg_root, ".github", "readme", "plan-document.png")
b$screenshot(filename = out, cliprect = c(0, 0, 885, 1100))
shrink(out, 885L)
# Padded to the Plan dialog image's 1000 x 1172, so the 2 pictures side by
# side in the README and on the home page are the same height and their
# captions start on the same line.
system2("convert", c(shQuote(out), "-resize", "x1172", "-gravity", "center",
                     "-background", "white", "-extent", "1000x1172", shQuote(out)),
        stdout = FALSE, stderr = FALSE)
try(b$close(), silent = TRUE)
file.copy(out, file.path(pkg_root, "pkgdown", "assets", "home", "plan-document.png"), overwrite = TRUE)
unlink(plan)
