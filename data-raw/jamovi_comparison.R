# data-raw/jamovi_comparison.R
# 10 analyses run by surveyframe and by jmv, jamovi's own R engine, on the
# same demo data, side by side. Every difference is either fixed in
# surveyframe or explained in the `note` column. Writes a CSV and a Markdown
# table to the directory given (default: a temporary one).
#
#   Rscript data-raw/jamovi_comparison.R <out_dir>

suppressMessages({
  devtools::load_all(quiet = TRUE)
  library(jmv)
})
args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args)) args[[1]] else tempfile("jamovi-")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

res <- function(nm) {
  d <- sframe_demo(nm)
  list(r = suppressWarnings(run_analysis_plan(d$responses, d$instrument)),
       data = as.data.frame(d$responses))
}
num <- function(x) suppressWarnings(as.numeric(unlist(x))[1])
rows <- list()
add <- function(analysis, statistic, sf, jm, note = "") {
  sf <- num(sf); jm <- num(jm)
  rows[[length(rows) + 1L]] <<- data.frame(
    analysis = analysis, statistic = statistic,
    surveyframe = signif(sf, 6), jamovi = signif(jm, 6),
    match = isTRUE(abs(sf - jm) < 1e-3 * max(1, abs(jm))),
    note = note, stringsAsFactors = FALSE)
}
col <- function(df, pattern) df[[grep(pattern, names(df), fixed = TRUE)[1]]]

# 1-2. Independent samples: Welch's t test and Mann-Whitney U (two_group).
tg <- res("two_group"); d <- tg$data; d$format <- factor(d$format)
j <- ttestIS(d, vars = "sessions_attended", group = "format", students = FALSE,
             welchs = TRUE, mann = TRUE, effectSize = TRUE)$ttest$asDF
t1 <- tg$r$RQ1
add("Welch's t test", "t", t1$t, col(j, "stat[welc]"))
add("Welch's t test", "df", t1$df, col(j, "df[welc]"))
add("Welch's t test", "p", t1$p, col(j, "p[welc]"))
add("Welch's t test", "Cohen's d", t1$d, col(j, "es[welc]"))
mw <- tg$r$RQ2
add("Mann-Whitney U", "U", mw$U, col(j, "stat[mann]"),
    "Same test, other convention: surveyframe reports R's W for the first group (625.5); jamovi the smaller U (n1 n2 - W = 274.5). The p values agree.")
add("Mann-Whitney U", "p", mw$p, col(j, "p[mann]"))
add("Mann-Whitney U", "effect size", abs(mw$r), abs(num(col(j, "es[mann]"))),
    "surveyframe reports r = z / sqrt(N); jamovi the rank-biserial correlation. Different effect sizes.")

# 3-4. Paired: t test and Wilcoxon signed-rank (paired).
pr <- res("paired"); d <- pr$data
j <- ttestPS(d, pairs = list(list(i1 = "confidence_before", i2 = "confidence_after")),
             students = TRUE, wilcoxon = TRUE, effectSize = TRUE)$ttest$asDF
pt <- pr$r$RQ1
add("Paired t test", "t", pt$t, col(j, "stat[stud]"))
add("Paired t test", "df", pt$df, col(j, "df[stud]"))
add("Paired t test", "p", pt$p, col(j, "p[stud]"))
add("Paired t test", "Cohen's d_z", pt$d_z, col(j, "es[stud]"))
wp <- pr$r$RQ2
add("Wilcoxon signed-rank", "W (V)", wp$V, col(j, "stat[wilc]"))
add("Wilcoxon signed-rank", "p", wp$p, col(j, "p[wilc]"))

# 5-6. 3 groups: one-way ANOVA and Kruskal-Wallis (multi_group).
mg <- res("multi_group"); d <- mg$data; d$attendee_role <- factor(d$attendee_role)
a1 <- mg$r$RQ1
jf <- anovaOneW(d, deps = "sessions_attended", group = "attendee_role", fishers = TRUE, welchs = TRUE)$anova$asDF
add("One-way ANOVA", "F (as reported)", a1$F_stat,
    if (isTRUE(a1$welch)) col(jf, "F[welch]") else col(jf, "F[fisher]"),
    "surveyframe reports Welch's F when Brown-Forsythe finds unequal variances, else Fisher's F, as planned.")
add("One-way ANOVA", "p (as reported)", a1$p, if (isTRUE(a1$welch)) col(jf, "p[welch]") else col(jf, "p[fisher]"))
kw <- mg$r$RQ2
jk <- anovaNP(d, deps = "sessions_attended", group = "attendee_role")$table$asDF
add("Kruskal-Wallis", "H", kw$H, col(jk, "chiSq"))
add("Kruskal-Wallis", "p", kw$p, col(jk, "p"))

# 7. Chi-squared test of independence (categorical).
ct <- res("categorical"); d <- ct$data
jc <- contTables(rows = "format", cols = "preferred_session_type", data = d, chiSq = TRUE)$chiSq$asDF
cs <- ct$r$RQ2
add("Chi-squared", "chi-squared", cs$chi_sq %||% cs$statistic, col(jc, "value[chiSq]"))
add("Chi-squared", "p", cs$p, col(jc, "p[chiSq]"))

# 8-9. Correlations: Pearson and Spearman (correlation_regression).
cr <- res("correlation_regression"); d <- cr$data
jm <- corrMatrix(d, vars = c("sessions_attended", "overall_value"), pearson = TRUE,
                 spearman = TRUE)$matrix$asDF
cell <- function(stat) {
  v <- unlist(jm[jm$`.name[r]` == "overall_value" | grepl("overall", jm[[1]]), grep(paste0("sessions_attended\\[", stat, "\\]"), names(jm))])
  v[!is.na(suppressWarnings(as.numeric(v)))][1]
}
add("Pearson correlation", "r", cr$r$RQ1$r, cell("r"))
add("Spearman correlation", "rho", cr$r$RQ2$r, cell("rho"))

# 10. Linear regression (correlation_regression).
rl <- cr$r$RQ5
jl <- linReg(d, dep = "overall_value", covs = c("sessions_attended", "networking_minutes"),
             blocks = list(list("sessions_attended", "networking_minutes")),
             r2Adj = TRUE, modelTest = TRUE)$modelFit$asDF
add("Linear regression", "R-squared", rl$r2, col(jl, "r2"))
add("Linear regression", "F", rl$F, col(jl, "f"))

# Reliability, as an 11th: Cronbach's alpha (likert_scale).
ls <- res("likert_scale"); d <- ls$data
ins <- sframe_demo("likert_scale")$instrument
sc <- ins$scales[[1]]
reversed <- vapply(ins$items, function(i) isTRUE(i$reverse) && i$id %in% sc$items, logical(1))
reversed <- vapply(ins$items[reversed], function(i) i$id, character(1))
# jmv reads its arguments by name, so the values go in through do.call().
ja <- do.call(reliability, list(data = d, vars = sc$items, revItems = reversed,
                                alphaScale = TRUE))$scale$asDF
add("Cronbach's alpha", "alpha", ls$r$RQ2[[1]]$alpha, col(ja, "alpha"))

out <- do.call(rbind, rows)
utils::write.csv(out, file.path(out_dir, "jamovi_comparison.csv"), row.names = FALSE)
md <- c("| Analysis | Statistic | surveyframe | jamovi (jmv) | Same | Note |",
        "|---|---|---|---|---|---|",
        sprintf("| %s | %s | %s | %s | %s | %s |", out$analysis, out$statistic,
                format(out$surveyframe), format(out$jamovi), ifelse(out$match, "yes", "no"), out$note))
writeLines(md, file.path(out_dir, "jamovi_comparison.md"))
print(out[, c("analysis", "statistic", "surveyframe", "jamovi", "match")], row.names = FALSE)
cat("\nWritten to", out_dir, "\n")
