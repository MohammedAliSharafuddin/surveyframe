# data-raw/capture_learn_by_example.R
# The 12 respondent screenshots of the Learn by example vignette
# (vignettes/learn-by-example.Rmd), each the demo's survey page as
# export_survey() writes it, at 760 px wide and the page's full height, into
# vignettes/figures/. Standard surveys are shown after the welcome page's
# Start, and presentation-welcome.png shows the welcome page itself.
#
# Run from the repository root:  Rscript data-raw/capture_learn_by_example.R
pkg_root <- normalizePath(".")
devtools::load_all(pkg_root, quiet = TRUE)
stopifnot(requireNamespace("chromote", quietly = TRUE))
fig_dir <- file.path(pkg_root, "vignettes", "figures")
js <- function(b, code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
shoot <- function(demo, file, branded = FALSE, start = TRUE) {
  d <- sframe_demo(demo, branded = branded)
  html <- tempfile(fileext = ".html")
  suppressMessages(export_survey(d$instrument, html))
  b <- chromote::ChromoteSession$new(width = 760L, height = 760L)
  on.exit(try(b$close(), silent = TRUE))
  b$Page$navigate(paste0("file://", html)); Sys.sleep(2)
  if (start) js(b, "(function(){var c=document.querySelector('input[type=checkbox][id*=consent],#consent,.consent input');if(c&&!c.checked)c.click();var s=[].slice.call(document.querySelectorAll('button')).find(function(x){return /start/i.test(x.textContent)&&x.offsetParent;});if(s)s.click();return !!s;})()")
  Sys.sleep(1)
  h <- js(b, "Math.min(3000, document.documentElement.scrollHeight)")
  b$Emulation$setDeviceMetricsOverride(width = 760L, height = as.integer(max(760, h)), deviceScaleFactor = 1, mobile = FALSE)
  Sys.sleep(1)
  b$screenshot(filename = file.path(fig_dir, file), cliprect = c(0, 0, 760, max(760, h)))
}
shrink <- function(path) {
  system2("convert", c(shQuote(path), "-colors", "256", "-strip", shQuote(path)),
          stdout = FALSE, stderr = FALSE)
  if (nzchar(Sys.which("optipng"))) {
    system2("optipng", c("-quiet", "-o2", shQuote(path)), stdout = FALSE, stderr = FALSE)
  }
  cat(sprintf("  %-44s %4d KB\n", basename(path), round(file.size(path) / 1024)))
}
shots <- list(
  list("first_survey", "survey-first-survey.png"), list("two_group", "survey-two-group.png"),
  list("paired", "survey-paired.png"), list("multi_group", "survey-multi-group.png"),
  list("likert_scale", "survey-likert-scale.png"), list("matrix_likert", "survey-matrix-likert.png"),
  list("branching", "survey-branching.png"),
  list("first_survey", "presentation-plain.png"),
  list("branded_survey", "presentation-welcome.png", start = FALSE),
  list("branded_survey", "presentation-branded.png"),
  list("conversational_survey", "presentation-conversational.png"),
  list("conversational_branching", "presentation-conversational-branching.png"))
for (s in shots) {
  shoot(s[[1]], s[[2]], start = s$start %||% TRUE)
  shrink(file.path(fig_dir, s[[2]]))
}
