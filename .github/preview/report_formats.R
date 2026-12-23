# .github/preview/report_formats.R
# Opens a demo in a published SurveyStudio preview and exports its report in
# every format the browser offers: HTML and Word as downloads, and PDF as the
# print view the browser prints from. Each file is saved to <out>, and a
# report that does not arrive, or arrives as something else, is a finding.
#
#   Rscript report_formats.R <preview_url> [demo] [out]
#
# Exits with status 1 when any format fails.

suppressPackageStartupMessages(library(chromote))
`%||%` <- function(a, b) if (is.null(a)) b else a
args <- commandArgs(trailingOnly = TRUE)
base <- args[1]
demo <- if (length(args) > 1) args[2] else "two_group"
out <- if (length(args) > 2) args[3] else "out-reports"
dir.create(out, recursive = TRUE, showWarnings = FALSE)

b <- ChromoteSession$new(width = 1280, height = 800)
js <- function(expr, timeout = 120, await = FALSE) {
  r <- b$Runtime$evaluate(expr, awaitPromise = await, returnByValue = TRUE, timeout_ = timeout)
  if (!is.null(r$exceptionDetails)) stop("JS: ", r$exceptionDetails$exception$description %||% r$exceptionDetails$text)
  r$result$value
}
PRE <- "var F=document.querySelector('iframe');var d=F.contentDocument,w=F.contentWindow;"
run <- function(body, ...) js(sprintf("(function(){%s;%s})()", PRE, body), ...)
wait_for <- function(pred, timeout = 60) {
  t0 <- Sys.time()
  repeat {
    if (isTRUE(tryCatch(pred(), error = function(e) FALSE))) return(TRUE)
    if (difftime(Sys.time(), t0, units = "secs") > timeout) return(FALSE)
    Sys.sleep(0.5)
  }
}
idle <- function() wait_for(function() isFALSE(run("return d.documentElement.classList.contains('shiny-busy')")), 300)

findings <- character()
b$Page$navigate(paste0(base, "?demo=", demo), wait_ = FALSE)
if (!wait_for(function() isTRUE(run("return !!d.querySelector('a[data-tab]')&&!!w.Shiny&&w.Shiny.shinyapp.isConnected()")), 600)) {
  stop("Studio did not start at ", base)
}
Sys.sleep(5); idle()
run("var m=[...d.querySelectorAll('button,a')].find(x=>x.textContent.trim()==='Menu'&&x.offsetParent!==null);if(m)m.click();return 1")
run("d.querySelector('.studio-nav a[data-tab=\"export\"]').click();return 1")
Sys.sleep(2); idle()

pick <- function(fmt) {
  run(sprintf("var r=d.querySelector('input[name=\"rpt_format\"][value=\"%s\"]');if(!r)throw new Error('no format %s');r.click();return 1", fmt, fmt))
  Sys.sleep(2); idle()
}
# A download: fetched from its link inside the app, as the browser would.
fetch_report <- function() {
  js("(async function(){var w=document.querySelector('iframe').contentWindow;var a=w.document.getElementById('download_report_btn');
    if(!a||!a.href||a.href.endsWith('#'))return {status:0};var r=await w.fetch(a.href);var buf=new Uint8Array(await r.arrayBuffer());
    var head=String.fromCharCode.apply(null,buf.slice(0,2));var text=new TextDecoder().decode(buf.slice(0,200000));
    return {status:r.status,size:buf.length,head:head,text:text}})()", timeout = 600, await = TRUE)
}

for (fmt in c("html", "docx")) {
  if (!isTRUE(tryCatch({ pick(fmt); TRUE }, error = function(e) FALSE))) { findings <- c(findings, paste(fmt, "is not offered")); next }
  r <- tryCatch(fetch_report(), error = function(e) list(status = -1, size = 0, head = "", text = conditionMessage(e)))
  ok <- identical(as.integer(r$status), 200L) && isTRUE(r$size > 1000) &&
    if (fmt == "docx") identical(r$head, "PK") else grepl("<html", r$text, ignore.case = TRUE)
  cat(sprintf("%-5s status %s, %s bytes: %s\n", fmt, r$status, r$size, if (ok) "OK" else "FAILED"))
  if (!ok) findings <- c(findings, sprintf("%s report: status %s, %s bytes", fmt, r$status, r$size))
  if (fmt == "html" && ok) writeLines(r$text, file.path(out, paste0(demo, "_report.html")), useBytes = TRUE)
}

has_pdf <- isTRUE(tryCatch({ pick("pdf"); TRUE }, error = function(e) FALSE))
has_btn <- has_pdf && wait_for(function() isTRUE(run("return !!d.getElementById('rpt_print_report')")), 30)
if (!has_btn) {
  findings <- c(findings, "pdf: no print button")
} else {
  run("w.sfPrintUrl=null;d.getElementById('rpt_print_report').click();return 1")
  got <- wait_for(function() isTRUE(run("return !!w.sfPrintUrl")), 300)
  if (!got) {
    findings <- c(findings, "pdf: the print view was not built")
  } else {
    pv <- js("(async function(){var w=document.querySelector('iframe').contentWindow;var r=await w.fetch(w.sfPrintUrl);var t=await r.text();return {size:t.length,text:t}})()", await = TRUE)
    ok <- isTRUE(pv$size > 1000) && grepl("<html", pv$text, ignore.case = TRUE)
    cat(sprintf("pdf   print view %s characters: %s\n", pv$size, if (ok) "OK" else "FAILED"))
    if (!ok) findings <- c(findings, "pdf: the print view is empty")
    writeLines(pv$text, file.path(out, paste0(demo, "_print_view.html")), useBytes = TRUE)
  }
}
writeLines(if (length(findings)) findings else "none", file.path(out, "findings.txt"))
b$close()
if (length(findings)) { cat("Findings:\n", paste0("  ", findings, "\n")); quit(status = 1) }
cat("Every report format arrived.\n")
