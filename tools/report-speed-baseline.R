# tools/report-speed-baseline.R
#
# Records every number the bundled demos report, so a change to a bootstrap
# or rank routine can be checked against the numbers before it. Run from the
# package root with the source to record:
#
#   Rscript tools/report-speed-baseline.R [--out=<file>] [--timing=<csv>]
#
# Without --out it writes tests/testthat/fixtures/report-speed-baseline.rds.
# With --timing it also times each demo's whole plan and each research
# question, 5 runs each, and writes the medians to that csv file.

args <- commandArgs(trailingOnly = TRUE)
out <- sub("^--out=", "", grep("^--out=", args, value = TRUE))
if (!length(out)) out <- "tests/testthat/fixtures/report-speed-baseline.rds"
timing <- sub("^--timing=", "", grep("^--timing=", args, value = TRUE))
pkgload::load_all(".", quiet = TRUE)
ns <- asNamespace("surveyframe")

source("tests/testthat/helper-report-speed.R")

demos <- as.data.frame(sframe_list_demos())$name
baseline <- list()
for (name in demos) {
  set.seed(20261219)
  demo <- suppressMessages(suppressWarnings(sframe_demo(name, preview = FALSE)))
  res <- suppressMessages(suppressWarnings(
    run_analysis_plan(demo$responses, demo$instrument)))
  baseline[[name]] <- sframe_speed_numbers(res)
  message(name, ": ", length(baseline[[name]]), " numbers")
}
attr(baseline, "r_version") <- as.character(getRversion())
attr(baseline, "platform") <- R.version$platform
attr(baseline, "surveyframe") <- as.character(utils::packageVersion("surveyframe"))
saveRDS(baseline, out, version = 2)

if (length(timing)) {
  one_block <- get("sframe_run_one_block", envir = ns)
  block_times <- list()
  wrapped <- function(block, ...) {
    t0 <- proc.time()[["elapsed"]]
    on.exit(block_times[[length(block_times) + 1]] <<-
              data.frame(block = as.character(block$id)[1],
                         seconds = proc.time()[["elapsed"]] - t0))
    one_block(block, ...)
  }
  unlockBinding("sframe_run_one_block", ns)
  assign("sframe_run_one_block", wrapped, envir = ns)
  rows <- list()
  for (name in demos) {
    demo <- suppressMessages(suppressWarnings(sframe_demo(name, preview = FALSE)))
    whole <- numeric(0)
    per_block <- list()
    for (run in 1:5) {
      block_times <- list()
      whole[run] <- system.time(suppressMessages(suppressWarnings(
        run_analysis_plan(demo$responses, demo$instrument))))[["elapsed"]]
      per_block[[run]] <- do.call(rbind, block_times)
    }
    pb <- do.call(rbind, per_block)
    med <- tapply(pb$seconds, pb$block, stats::median)
    rows[[name]] <- rbind(
      data.frame(demo = name, block = "(whole plan)", seconds = stats::median(whole)),
      data.frame(demo = name, block = names(med), seconds = as.numeric(med)))
    message(name, ": ", round(stats::median(whole), 2), " s")
  }
  assign("sframe_run_one_block", one_block, envir = ns)
  utils::write.csv(do.call(rbind, rows), timing, row.names = FALSE)
}
