# data-raw/capture_osf_walkthrough.R
# The SurveyStudio screenshots of the Register on OSF walkthrough, on the
# first_survey demo: the Design screen, the Study tab with 3 preregistration
# fields typed in, RQ 3's hypotheses in the plan dialog, and the
# Registration answers card on the Report screen. Every value is entered
# through the interface. Written to vignettes/articles/learn/figures/osf-*.png,
# site only (vignettes/articles is in .Rbuildignore).
#
# Run from the repository root:  Rscript data-raw/capture_osf_walkthrough.R

pkg_root <- normalizePath(".")
devtools::load_all(pkg_root, quiet = TRUE)
stopifnot(requireNamespace("chromote", quietly = TRUE),
          requireNamespace("callr", quietly = TRUE))

VIEW_W <- 1280L
VIEW_H <- 800L
OUT_W <- 1000L
out_dir <- file.path(pkg_root, "vignettes", "articles", "learn", "figures")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# The 3 fields the walkthrough types, also used by the article's R code.
typed <- c(
  existing_data = "No responses have been collected. The survey opens after this registration.",
  data_collection = "Every registered attendee receives the link by email the day after the event. The survey closes 14 days later.",
  exclusion_rules = "Responses that do not answer both attendee type and age are left out of RQ 3.")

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
# Code run inside the SurveyBuilder iframe.
fr <- function(b, code) {
  js(b, sprintf("(function(){var w=document.getElementById('design_frame').contentWindow;%s})()", code))
}
shot <- function(b, name, rect = c(0, 0, VIEW_W, VIEW_H)) {
  out <- file.path(out_dir, name)
  b$screenshot(filename = out, cliprect = rect)
  shrink(out)
}
# The bounding box of an element in the iframe, in page coordinates.
frame_box <- function(b, sel, pad = 12) {
  r <- fr(b, sprintf(paste0(
    "var f=document.getElementById('design_frame').getBoundingClientRect();",
    "var e=w.document.querySelector(%s);if(!e)return null;var r=e.getBoundingClientRect();",
    "return [f.left+r.left,f.top+r.top,r.width,r.height];"),
    jsonlite::toJSON(sel, auto_unbox = TRUE)))
  if (is.null(r)) stop("Not found in the builder: ", sel)
  r <- unlist(r)
  c(max(0, r[1] - pad), max(0, r[2] - pad), r[3] + 2 * pad, min(VIEW_H, r[4] + 2 * pad))
}

port <- httpuv::randomPort()
proc <- callr::r_bg(function(root, port) {
  devtools::load_all(root, quiet = TRUE)
  launch_studio(demo = "first_survey", screen = "design", port = port, launch.browser = FALSE)
}, args = list(root = pkg_root, port = port))
on.exit(proc$kill_tree(), add = TRUE)
b <- chromote::ChromoteSession$new(width = VIEW_W, height = VIEW_H)
url <- sprintf("http://127.0.0.1:%d", port)
for (i in 1:150) {
  up <- tryCatch({ b$Page$navigate(url); TRUE }, error = function(e) FALSE)
  if (up && isTRUE(tryCatch(js(b, "!!window.Shiny"), error = function(e) FALSE))) break
  Sys.sleep(0.4)
}
wait_stable(b)
for (i in 1:60) {
  if (isTRUE(tryCatch(fr(b, "return !!(w.S&&w.S.items&&w.S.items.length);"), error = function(e) FALSE))) break
  Sys.sleep(0.5)
}
Sys.sleep(2)

# 1 The demo open on the Design screen.
shot(b, "osf-1-design.png")

# 2 Survey settings, Study tab: the 3 fields typed in, as a person types,
# with an input event each, and the dialog scrolled to them.
fr(b, "w.openSettings('study');return true;")
Sys.sleep(1)
for (f in names(typed)) {
  fr(b, sprintf(paste0("var e=w.document.getElementById('s-pr-%s');e.focus();e.value=%s;",
                       "e.dispatchEvent(new w.Event('input',{bubbles:true}));return true;"),
                f, jsonlite::toJSON(typed[[f]], auto_unbox = TRUE)))
}
fr(b, "w.document.getElementById('s-prereg-h').scrollIntoView({block:'start'});return true;")
Sys.sleep(1)
shot(b, "osf-2-study.png", frame_box(b, "#m-settings .modal, #m-settings .mbox, #m-settings > div"))
fr(b, "w.saveSettings();return true;")
Sys.sleep(1)

# 3 RQ 3's plan dialog, scrolled to its hypotheses.
fr(b, "w.openRQModal('RQ3');return true;")
Sys.sleep(1)
fr(b, "var h=w.document.getElementById('rq-hyp-field');if(h)h.scrollIntoView({block:'center'});return true;")
Sys.sleep(1)
shot(b, "osf-3-hypotheses.png", frame_box(b, "#m-rq .modal, #m-rq .mbox, #m-rq > div"))
fr(b, "w.closeModal('m-rq');return true;")

# 4 The Report screen's Reproduce and register tab, with OSF chosen.
js(b, "(function(){var a=document.querySelector('.studio-nav a[data-tab=\"export\"]');if(a)a.click();return !!a;})()")
Sys.sleep(1)
wait_stable(b)
# With the demo's responses loaded, the plan has its own button.
stopifnot(isTRUE(js(b, "!!document.getElementById('download_plan_btn')")))
js(b, "(function(){var t=document.getElementById('rtab-reproduce');if(t)t.click();return !!t;})()")
Sys.sleep(1)
wait_stable(b)
# The card's top, with the registry chooser and its buttons. The clip is in
# page coordinates, so the card is measured with the window's scroll added.
# The card runs on with the list of what the plan leaves to add, which is cut
# after 560 px.
box <- unlist(js(b, paste0(
  "(function(){var c=document.getElementById('reg_registry').closest('.card');",
  "var r=c.getBoundingClientRect();",
  "return [r.left,r.top+window.scrollY,r.width,Math.min(r.height,560)];})()")))
shot(b, "osf-4-answers.png", c(box[1] - 12, max(0, box[2] - 12), box[3] + 24, box[4] + 24))
try(b$close(), silent = TRUE)
cat("Written to", out_dir, "\n")
