# .github/preview/check_restore_toast.R
# Runs the wrapper's restore handler, the observeEvent() on
# input$sfweb_state, on 2 stored states: one holding a questionnaire and one
# holding none. The toast saying saved work is open again may show only for
# the first, since the head row says No questionnaire open for the second.
args <- commandArgs(trailingOnly = TRUE)
exprs <- parse(args[1], keep.source = FALSE)
find_call <- function(x, test) {
  if (!is.call(x)) return(NULL)
  if (test(x)) return(x)
  for (a in as.list(x)[-1]) { r <- find_call(a, test); if (!is.null(r)) return(r) }
  NULL
}
is_restore <- function(x) identical(x[[1]], as.name("observeEvent")) &&
  identical(deparse(x[[2]]), "input$sfweb_state")
handler <- NULL
for (e in exprs) { handler <- find_call(e, is_restore); if (!is.null(handler)) break }
if (is.null(handler)) stop("The restore handler on input$sfweb_state was not found.")
helpers <- new.env()
for (e in exprs) {
  if (is.call(e) && identical(e[[1]], as.name("<-")) &&
      is.name(e[[2]]) && as.character(e[[2]]) %in% c("sfweb_pack", "sfweb_unpack")) eval(e, helpers)
}
toasts <- function(state) {
  shown <- character(0)
  e <- new.env(parent = helpers)
  e$last_written <- ""; e$restored <- FALSE; e$user_saved <- FALSE
  e$input <- list(sfweb_state = helpers$sfweb_pack(state))
  e$apply_state <- function(state) invisible(NULL)
  e$session <- list(sendCustomMessage = function(...) invisible(NULL))
  e$showNotification <- function(ui, ...) shown <<- c(shown, as.character(ui))
  f <- eval(call("function", as.pairlist(alist()), handler[[3]]), e)
  f()
  shown
}
none <- toasts(list(builder = NULL, instrument = NULL, responses = NULL))
some <- toasts(list(builder = list(items = list()), instrument = list(meta = list(title = "T")),
                    responses = NULL))
if (any(grepl("saved work", none))) stop("The restore toast shows with no questionnaire open.")
if (!any(grepl("saved work", some))) stop("The restore toast no longer shows for restored work.")
cat("Restore toast check passed.\n")
