# .github/preview/bundle_more.R
# Names in the wrapper app the packages that the browser build lacked:
# glmnet, mitml and Rcpp, which mice needs before logistf loads (Firth
# logistic regression), tidytext with the packages it needs (sentiment),
# and lavaan and seminr, which the 0.5 model blocks fit with.
# topicmodels and stm are named too, and kept only where the webR package
# repository has a binary of them and everything they import. A package
# that is left out is listed, and the method says it needs R on a computer.
args <- commandArgs(trailingOnly = TRUE)
app <- args[1]
want <- c("glmnet", "mitml", "Rcpp", "tidytext", "janeaustenr", "tokenizers", "SnowballC",
          "topicmodels", "stm", "lavaan", "seminr")
contrib <- "https://repo.r-wasm.org/bin/emscripten/contrib/4.6"
av <- utils::available.packages(contriburl = contrib)
deps <- tools::package_dependencies(want, db = av, which = c("Depends", "Imports", "LinkingTo"), recursive = TRUE)
base <- rownames(utils::installed.packages(priority = "base"))
ok <- vapply(want, function(p) p %in% rownames(av) && all(setdiff(deps[[p]], base) %in% rownames(av)), logical(1))
cat("Available in the webR repository:", paste(want[ok], collapse = ", "), "\n")
cat("Not available, left out:", if (any(!ok)) paste(want[!ok], collapse = ", ") else "none", "\n")
keep <- want[ok]
if (length(keep)) {
  x <- readLines(app)
  i <- which(x == "if (FALSE) {")
  if (length(i) != 1) stop("The wrapper's list of bundled packages was not found once.")
  writeLines(append(x, paste0("  library(", keep, ")"), after = i), app)
  utils::install.packages(setdiff(keep, rownames(utils::installed.packages())), quiet = TRUE)
}
