# .github/preview/press_start.R
# The preview opens on a start page that waits for Start. Each walk script
# opens the site with b$Page$navigate(), so a few lines are added after each
# such call: press Start when the start page shows it, or go on when the page
# has started by itself because nothing is left to download.
# Usage: Rscript press_start.R <file.R> ...
add <- c(
  "for (sf_i in 1:120) {",
  "  sf_s <- tryCatch(b$Runtime$evaluate(paste0(\"(function(){var s=document.documentElement.dataset.sfStart||'';\",",
  "    \"if(s==='waiting'){document.getElementById('sf-start-go').click();return 'started';}return s;})()\"),",
  "    returnByValue = TRUE)$result$value, error = function(e) \"\")",
  "  if (identical(sf_s, \"started\")) break",
  "  Sys.sleep(0.5)",
  "}")
for (f in commandArgs(trailingOnly = TRUE)) {
  x <- readLines(f)
  at <- grep("b$Page$navigate(", x, fixed = TRUE)
  if (!length(at)) stop("No page open found in ", f)
  for (i in rev(at)) {
    pad <- sub("^(\\s*).*$", "\\1", x[i])
    x <- append(x, paste0(pad, add), after = i)
  }
  writeLines(x, f)
  cat("Start press added after", length(at), "page opens in", f, "\n")
}
