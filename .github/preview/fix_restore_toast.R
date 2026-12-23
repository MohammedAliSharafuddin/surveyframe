# .github/preview/fix_restore_toast.R
# The wrapper said saved work was open again after a reload even when the
# stored state held no questionnaire, while the head row said No
# questionnaire open. The toast now shows only when the restored state
# holds one. The same change waits as a patch for the surveyframe-studio
# repository, and this step can go once that repository carries it.
args <- commandArgs(trailingOnly = TRUE)
app <- args[1]
x <- readLines(app)
old <- "    showNotification(\"Your saved work from your last visit is open again.\","
i <- which(x == old)
if (length(i) != 1) {
  if (any(grepl("if (!is.null(state$instrument)) showNotification(", x, fixed = TRUE))) {
    cat("The wrapper already carries the restore toast fix.\n")
    quit(save = "no")
  }
  stop("The restore toast was not found once in the wrapper.")
}
x[i] <- "    if (!is.null(state$instrument)) showNotification(\"Your saved work from your last visit is open again.\","
writeLines(x, app)
cat("Restore toast shows only for a restored questionnaire.\n")
