# .github/preview/red_missing_package.R
# The every-demo walk counts a result that says an R package is missing
# from the browser build as an error. It knew 1 wording, "Package 'x'
# needed". surveyframe's own model functions say 'The package "x" is
# required', and the 0.6 preview showed that on 4 model blocks with no
# finding. This adds the second wording to the walk script named.
#   Rscript red_missing_package.R build/walkthrough/every_demo.R
f <- commandArgs(trailingOnly = TRUE)[1]
x <- readLines(f)
old <- "s.innerText.match(/Package '[^']+' needed[^\\\\n]{0,80}/g)"
# The check sits inside an R string in double quotes, so each quote mark
# in the new pattern is written with a backslash before it.
new <- 's.innerText.match(/(Package \'[^\']+\' needed|The package \\"[^\\"]+\\" is required)[^\\\\n]{0,80}/g)'
i <- grep(old, x, fixed = TRUE)
if (length(i) != 1) stop("The walk's missing-package check was not found once in ", f)
x[i] <- sub(old, new, x[i], fixed = TRUE)
writeLines(x, f)
cat("The walk now also counts 'The package \"x\" is required' as an error.\n")
