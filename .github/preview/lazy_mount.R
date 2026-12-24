# .github/preview/lazy_mount.R
# surveyframe preview: the browser starts with the packages Studio needs to
# open. Any other bundled package is downloaded from this site the first
# time something asks for it, with the packages it needs, and a progress
# message gives the size. sfweb_lazy.json lists each package's file, size
# and the packages it needs.
sfweb_fetch <- local({
  info <- jsonlite::fromJSON("sfweb_lazy.json", simplifyVector = FALSE)
  lib <- "/shinylive/webr/packages"
  if (!lib %in% .libPaths()) .libPaths(c(.libPaths(), lib))
  busy <- FALSE
  function(pkg) {
    if (busy || !is.character(pkg) || length(pkg) != 1L || is.null(info$packages[[pkg]])) {
      return(invisible(FALSE))
    }
    need <- unique(c(unlist(info$packages[[pkg]]$deps), pkg))
    need <- need[!dir.exists(file.path(lib, need))]
    if (!length(need)) return(invisible(TRUE))
    mb <- sum(vapply(need, function(p) as.numeric(info$packages[[p]]$mb), numeric(1)))
    busy <<- TRUE
    on.exit(busy <<- FALSE)
    base <- get0(".base_url", envir = globalenv(), inherits = FALSE)
    get_all <- function() {
      for (p in need) {
        tmp <- tempfile(fileext = ".tgz")
        utils::download.file(paste0(base, info$packages[[p]]$path), tmp, quiet = TRUE, mode = "wb")
        utils::untar(tmp, exdir = lib, tar = "internal")
        unlink(tmp)
      }
    }
    label <- info$packages[[pkg]]$label %||% pkg
    msg <- sprintf("Downloading the tools for %s, %.1f MB. This happens once.", label, mb)
    ok <- tryCatch({
      if (!is.null(shiny::getDefaultReactiveDomain())) {
        shiny::withProgress(message = msg, value = 0.5, get_all())
      } else {
        get_all()
      }
      TRUE
    }, error = function(e) {
      if (!is.null(shiny::getDefaultReactiveDomain())) {
        shiny::showNotification(sprintf(
          "The tools for %s could not be downloaded. Check the connection and try again.", label),
          type = "warning", duration = 10)
      }
      FALSE
    })
    invisible(ok)
  }
})
# requireNamespace() and library() both go through loadNamespace().
suppressMessages(trace("loadNamespace", tracer = bquote(.(sfweb_fetch)(package)), print = FALSE, where = baseenv()))
# rlang::check_installed() looks for the folder before it loads anything.
options("rlang:::is_installed_hook" = function(pkg, ver, cmp) {
  vapply(seq_along(pkg), function(i) {
    sfweb_fetch(pkg[[i]])
    if (!nzchar(system.file(package = pkg[[i]])) || !requireNamespace(pkg[[i]], quietly = TRUE)) {
      return(FALSE)
    }
    is.na(ver[[i]]) || isTRUE(do.call(cmp[[i]], list(utils::packageVersion(pkg[[i]]), ver[[i]])))
  }, logical(1))
})
