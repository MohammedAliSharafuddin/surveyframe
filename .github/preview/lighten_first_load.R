# .github/preview/lighten_first_load.R
# Cuts the first load of the browser Studio preview. Run on the exported
# site, after the step that names this preview's store and caches.
#   1. Only Studio's start-up packages load at start. Every other bundled
#      package is marked not cached in metadata.rds, and the wrapper app
#      downloads it the first time something asks for it (lazy_mount.R).
#   2. index.html opens on a start page that gives the download size and
#      waits for Start, with a progress bar in MB (start_page.html).
#   3. The service worker keeps engine and package files in a cache keyed by
#      file name and content hash, so a republish downloads only what
#      changed (sw_files_head.js, sw_files.js).
#   4. sfweb-first.json lists the start-up files, and the build fails when
#      they come to more than 40 MB to download.
# Usage: Rscript lighten_first_load.R <site> <version>
args <- commandArgs(trailingOnly = TRUE)
site <- normalizePath(args[1], mustWork = TRUE)
version <- args[2]
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])))
limit_mb <- 40
# For tests, SF_LIGHTEN_PARTS can name a subset of "packages", "start" and "worker".
parts <- strsplit(Sys.getenv("SF_LIGHTEN_PARTS", "packages,start,worker"), ",")[[1]]
start_roots <- c("surveyframe", "shinyStorePlus", "zip")
labels <- c(psych = "reliability and factor analysis", GPArotation = "omega and factor rotation",
            ggplot2 = "charts", tidytext = "text analysis", topicmodels = "topic models",
            stm = "structural topic models", logistf = "Firth logistic regression",
            naniar = "the missing data test", MASS = "ordinal regression",
            nnet = "multinomial regression", mice = "multiple imputation",
            mitml = "multiple imputation", glmnet = "penalised regression",
            igraph = "co-occurrence networks", quanteda = "the document-feature matrix",
            lavaan = "structural equation models", seminr = "PLS structural equation models")

once <- function(x, pattern, what) {
  i <- which(x == pattern)
  if (length(i) != 1) stop(what, " not found once.", call. = FALSE)
  i
}

# 1. Packages: what Studio needs to start, and what each other package needs.
meta_path <- file.path(site, "shinylive", "webr", "packages", "metadata.rds")
meta <- readRDS(meta_path)
pkgs <- vapply(meta, `[[`, "", "name")
tgz <- file.path(site, "shinylive", "webr", vapply(meta, function(m) as.character(m$path), ""))
if (!all(file.exists(tgz))) stop("Package files missing: ", paste(tgz[!file.exists(tgz)], collapse = ", "))
names(tgz) <- pkgs
needs <- lapply(pkgs, function(p) {
  d <- tempfile()
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE))
  utils::untar(tgz[[p]], files = file.path(p, "DESCRIPTION"), exdir = d, tar = "internal")
  x <- read.dcf(file.path(d, p, "DESCRIPTION"))
  f <- intersect(c("Depends", "Imports", "LinkingTo"), colnames(x))
  v <- unlist(strsplit(gsub("\n", " ", x[1, f]), ","))
  v <- trimws(sub("\\(.*$", "", v))
  intersect(v[nzchar(v)], pkgs)
})
names(needs) <- pkgs
closure <- function(s) {
  out <- character()
  while (length(s)) {
    p <- s[1]
    s <- s[-1]
    if (p %in% out) next
    out <- c(out, p)
    s <- c(s, needs[[p]])
  }
  out
}
start <- closure(intersect(start_roots, pkgs))
if (!all(start_roots %in% start)) stop("Start-up packages missing from the build: ",
                                       paste(setdiff(start_roots, start), collapse = ", "))
later <- setdiff(pkgs, start)
cat(sprintf("Start-up packages (%d, %.1f MB): %s\n", length(start), sum(file.size(tgz[start])) / 1e6,
            paste(start, collapse = ", ")))
cat(sprintf("Downloaded when first needed (%d, %.1f MB)\n", length(later), sum(file.size(tgz[later])) / 1e6))
# The start-up packages go without their help pages, vignettes and examples,
# which Studio never opens: 2.8 MB less on the first visit.
for (p in start) {
  d <- tempfile()
  dir.create(d)
  utils::untar(tgz[[p]], exdir = d, tar = "internal")
  unlink(file.path(d, p, c("help", "doc", "examples")), recursive = TRUE)
  before <- file.size(tgz[[p]])
  old_wd <- setwd(d)
  utils::tar(tgz[[p]], files = p, compression = "gzip", tar = "internal")
  setwd(old_wd)
  unlink(d, recursive = TRUE)
  cat(sprintf("  %s: %.2f MB to %.2f MB\n", p, before / 1e6, file.size(tgz[[p]]) / 1e6))
}
if ("packages" %in% parts) for (i in seq_along(meta)) if (pkgs[i] %in% later) meta[[i]]$cached <- FALSE
saveRDS(meta, meta_path)

lazy <- list(packages = stats::setNames(lapply(later, function(p) list(
  path = as.character(meta[[match(p, pkgs)]]$path),
  mb = round(file.size(tgz[[p]]) / 1e6, 2),
  deps = I(setdiff(closure(p), c(p, start))),
  label = if (p %in% names(labels)) labels[[p]] else paste("the", p, "package")
)), later))

# 2. The wrapper app: no install of the later packages at start, and the
#    code that downloads them when first needed.
if ("packages" %in% parts) {
app_path <- file.path(site, "app.json")
app <- jsonlite::fromJSON(app_path, simplifyVector = FALSE)
k <- which(vapply(app, function(f) identical(f$name, "app.R"), logical(1)))
if (length(k) != 1) stop("app.R not found once in app.json.")
x <- strsplit(app[[k]]$content, "\n", fixed = TRUE)[[1]]
i <- once(x, "if (FALSE) {", "The wrapper's list of bundled packages")
j <- i + which(x[(i + 1):length(x)] == "}")[1]
lib_lines <- grepl("^\\s*library\\(", x[(i + 1):(j - 1)])
x[(i + 1):(j - 1)][lib_lines] <- sub("library\\(", "# Downloaded when first needed: library(", x[(i + 1):(j - 1)][lib_lines])
z <- once(x, "library(zip)", "The wrapper's library(zip) line")
x <- append(x, readLines(file.path(here, "lazy_mount.R")), after = z)
app[[k]]$content <- paste(x, collapse = "\n")
app[[length(app) + 1]] <- list(name = "sfweb_lazy.json", content = as.character(jsonlite::toJSON(lazy, auto_unbox = TRUE)),
                               type = "text")
writeLines(jsonlite::toJSON(app, auto_unbox = TRUE), app_path, useBytes = TRUE)
}

# 3. Content hashes of every engine and package file.
files <- list.files(file.path(site, "shinylive"), recursive = TRUE, all.files = FALSE)
rel <- file.path("shinylive", files)
hash <- substr(unname(tools::md5sum(file.path(site, rel))), 1, 16)
writeLines(jsonlite::toJSON(list(version = version, files = as.list(stats::setNames(hash, rel))),
                            auto_unbox = TRUE), file.path(site, "sfweb-files.json"))

# 4. The start-up files: the R engine and Studio's start-up packages.
gz_size <- function(f) {
  if (grepl("\\.(gz|tgz|png|woff2)$", f)) return(file.size(f))
  length(memCompress(readBin(f, "raw", file.size(f)), type = "gzip"))
}
first_rel <- readLines(file.path(here, "first_files.txt"))
first_rel <- first_rel[nzchar(first_rel) & !startsWith(first_rel, "#")]
# The script chunks shinylive.js imports, followed from file to file. Their
# names carry a hash that changes with each shinylive release.
chunks <- character(0)
todo <- "shinylive.js"
while (length(todo)) {
  f <- file.path(site, "shinylive", todo[1])
  todo <- todo[-1]
  if (!file.exists(f)) next
  found <- unique(regmatches(readLines(f, warn = FALSE), gregexpr("\\./chunk-[A-Za-z0-9_-]+\\.js", readLines(f, warn = FALSE))))
  found <- sub("^\\./", "", unique(unlist(found)))
  new_chunks <- setdiff(found, chunks)
  chunks <- c(chunks, new_chunks)
  todo <- c(todo, new_chunks)
}
first_rel <- unique(c(file.path("shinylive", chunks), first_rel))
first_rel <- c(first_rel, file.path("shinylive", "webr", vapply(meta[match(start, pkgs)], function(m) as.character(m$path), "")))
miss <- first_rel[!file.exists(file.path(site, first_rel))]
if (length(miss)) stop("Start-up files missing from the build: ", paste(miss, collapse = ", "))
first <- lapply(first_rel, function(r) list(path = r, h = hash[match(r, rel)],
                                             raw = file.size(file.path(site, r)), gz = gz_size(file.path(site, r))))
total <- sum(vapply(first, `[[`, 0, "gz"))
writeLines(jsonlite::toJSON(list(cache = paste0("sffiles-sfpreview-", version, "-"), bytes = total, files = first),
                            auto_unbox = TRUE), file.path(site, "sfweb-first.json"))
cat(sprintf("Start-up download: %d files, %.1f MB compressed (%.1f MB as stored)\n", length(first),
            total / 1e6, sum(vapply(first, `[[`, 0, "raw")) / 1e6))
if (total > limit_mb * 1e6) stop(sprintf("The start-up download is %.1f MB, above the %d MB limit.", total / 1e6, limit_mb))

# 5. The start page.
if ("start" %in% parts) {
idx_path <- file.path(site, "index.html")
idx <- readLines(idx_path)
a <- once(idx, '      src="./shinylive/load-shinylive-sw.js"', "The worker loader script")
if (idx[a - 1] != "    <script" || idx[a + 1] != '      type="module"' || idx[a + 2] != "    ></script>") {
  stop("The worker loader script tag has changed shape.")
}
idx <- idx[-((a - 1):(a + 2))]
r <- once(idx, '      import { runExportedApp } from "./shinylive/shinylive.js";', "The app start script")
if (idx[r - 1] != '    <script type="module">' || idx[r + 5] != "    </script>") stop("The app start script has changed shape.")
idx <- idx[-((r - 1):(r + 5))]
root <- grep('id="root"></div>', idx, fixed = TRUE)
if (length(root) != 1) stop("The app root was not found once.")
idx <- append(idx, readLines(file.path(here, "start_page.html")), after = root)
writeLines(idx, idx_path)
}

# 6. The service worker.
if ("worker" %in% parts) {
sw_path <- file.path(site, "shinylive-sw.js")
sw <- readLines(sw_path)
v <- grep("^var version = sfFamily \\+ ", sw)
if (length(v) != 1) stop("The worker's version line was not found once.")
sw <- append(sw, readLines(file.path(here, "sw_files_head.js"))[-1], after = v)
u <- once(sw, "  const url = new URL(request.url);", "The worker's fetch handler")
sw <- append(sw, readLines(file.path(here, "sw_files.js"))[-1], after = u)
p <- grep("^var sfPrecache = \\[", sw)
if (length(p) == 1) {
  # shinylive.js now loads once the worker is in charge, into the file cache.
  sw[p] <- sub(',"./shinylive/shinylive.js"', "", sub("\\[", '["sfweb-files.json","sfweb-first.json",', sw[p]), fixed = TRUE)
}
writeLines(sw, sw_path)
}
cat("Start page, packages on demand and the file cache are in place.\n")
