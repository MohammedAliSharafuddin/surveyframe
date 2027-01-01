# R/plan_dating.R
# Dating the plan. The questionnaire's content fingerprint is written into a
# 2-line plan note, the note's SHA-256 goes to an RFC 3161 time stamp
# service at the user's request, and the service's reply, the receipt, is
# saved beside the .sframe file. A receipt shows that this plan existed by
# the time it gives. It does not show that no other plan was dated. Reading
# a receipt needs a small DER reader, since openssl has none for RFC 3161.

# FreeTSA states that any project may use it, commercial use included, at
# 1 request a second. Read at https://freetsa.org/freetsa.html, 2026-12-25.
SFRAME_TS_SERVICES <- c(freetsa = "https://freetsa.org/tsr")

# The roots a receipt may chain to: the public ones openssl carries, and the
# root of each service named above, kept in inst/extdata/plan_date_roots.
sframe_ts_roots <- function() {
  own <- list.files(system.file("extdata", "plan_date_roots", package = "surveyframe"),
                    pattern = "[.]pem$", full.names = TRUE)
  c(openssl::ca_bundle(), lapply(own, openssl::read_cert))
}

SFRAME_PLAN_DATE_LIMIT <- "A receipt shows that this plan existed by the date given. It does not show that no other plan was dated."

# The note's bytes, from the fingerprint alone, so anyone can write it again.
sframe_plan_note_bytes <- function(fingerprint) {
  if (!is.character(fingerprint) || length(fingerprint) != 1L || !grepl("^[0-9a-f]{64}$", fingerprint)) {
    rlang::abort("A plan fingerprint is 64 lower-case hexadecimal characters.", class = "sframe_error")
  }
  charToRaw(paste0("surveyframe plan note, version 1\nplan fingerprint (SHA-256): ", fingerprint, "\n"))
}

sframe_plan_note_imprint <- function(fingerprint) {
  as.raw(openssl::sha256(sframe_plan_note_bytes(fingerprint)))
}

# An RFC 3161 request: version 1, the SHA-256 imprint, a nonce and a request
# for the service's certificate.
sframe_ts_request <- function(imprint, nonce = openssl::rand_bytes(8)) {
  nonce[1] <- as.raw(bitwOr(bitwAnd(as.integer(nonce[1]), 0x7f), 0x01))
  body <- c(as.raw(c(0x02, 0x01, 0x01, 0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
                     0x65, 0x03, 0x04, 0x02, 0x01, 0x05, 0x00, 0x04, 0x20)), imprint,
            as.raw(c(0x02, length(nonce))), nonce, as.raw(c(0x01, 0x01, 0xff)))
  structure(c(as.raw(c(0x30, length(body))), body), nonce = nonce)
}

# A small DER reader: the tag and the positions of each element.
sframe_der_node <- function(x, i, end) {
  if (i + 1L > end) stop("the receipt ends early")
  tag <- as.integer(x[i])
  if (bitwAnd(tag, 0x1f) == 0x1f) stop("the receipt uses a tag this reader does not know")
  l <- as.integer(x[i + 1L]); h <- 2L
  if (l == 0x80) stop("the receipt is not in DER form")
  if (l > 0x80) {
    k <- l - 0x80L
    if (k > 3L || i + 1L + k > end) stop("the receipt has a length it cannot hold")
    l <- sum(as.integer(x[(i + 2L):(i + 1L + k)]) * 256^((k - 1L):0)); h <- 2L + k
  }
  if (i + h + l - 1L > end) stop("the receipt ends early")
  list(tag = tag, start = i, body = i + h, end = as.integer(i + h + l - 1L))
}
sframe_der_kids <- function(x, n) {
  out <- list(); i <- n$body
  while (i <= n$end) { k <- sframe_der_node(x, i, n$end); out[[length(out) + 1L]] <- k; i <- k$end + 1L }
  out
}
sframe_der_val <- function(x, n) if (n$end >= n$body) x[n$body:n$end] else raw(0)
sframe_der_all <- function(x, n) x[n$start:n$end]
sframe_der_oid <- function(x, n) {
  b <- as.integer(sframe_der_val(x, n)); v <- 0; arcs <- numeric(0)
  for (q in b) { v <- v * 128 + bitwAnd(q, 0x7f); if (q < 128) { arcs <- c(arcs, v); v <- 0 } }
  if (!length(arcs)) return("")
  f <- min(floor(arcs[1] / 40), 2)
  paste(c(f, arcs[1] - 40 * f, arcs[-1]), collapse = ".")
}
sframe_ts_hash_oids <- c("2.16.840.1.101.3.4.2.1" = "sha256", "2.16.840.1.101.3.4.2.2" = "sha384",
                         "2.16.840.1.101.3.4.2.3" = "sha512")
sframe_cert_tbs <- function(ct) {
  d <- as.raw(unclass(ct))
  t <- sframe_der_kids(d, sframe_der_kids(d, sframe_der_node(d, 1L, length(d)))[[1]])
  list(d = d, t = if (t[[1]]$tag == 0xa0) t[-1] else t)
}

# Whether a certificate chained to a known root on a past date. openssl
# judges a chain by today's date only, so a receipt would stop passing once
# its service's certificate expired. Each link is checked here: the issuer's
# name, its signature, that it may issue certificates, and that both
# certificates were valid on the date.
sframe_ts_sig_hashes <- c("1.2.840.113549.1.1.11" = "sha256", "1.2.840.113549.1.1.12" = "sha384",
                          "1.2.840.113549.1.1.13" = "sha512", "1.2.840.10045.4.3.2" = "sha256",
                          "1.2.840.10045.4.3.3" = "sha384", "1.2.840.10045.4.3.4" = "sha512")
# The dates and the public key are read from the certificate itself. Listing a
# certificate through openssl also works out its names, and that call has
# crashed R on macOS.
sframe_cert_validity <- function(ct) {
  b <- sframe_cert_tbs(ct)
  s <- vapply(sframe_der_kids(b$d, b$t[[4]]), function(n) {
    v <- rawToChar(sframe_der_val(b$d, n))
    # A UTCTime has a 2-digit year: 50 and later are 1950 to 1999.
    if (n$tag == 0x17) paste0(if (substr(v, 1, 2) >= "50") "19" else "20", v) else v
  }, character(1))
  as.POSIXct(ifelse(grepl("^[0-9]{14}Z$", s), s, NA), format = "%Y%m%d%H%M%SZ", tz = "UTC")
}
sframe_cert_pubkey <- function(ct) {
  b <- sframe_cert_tbs(ct)
  openssl::read_pubkey(sframe_der_all(b$d, b$t[[6]]), der = TRUE)
}
# The subject as openssl writes it, last part first, with the characters that
# separate parts escaped.
sframe_cert_name_oids <- c("2.5.4.3" = "CN", "2.5.4.5" = "serialNumber", "2.5.4.6" = "C", "2.5.4.7" = "L",
                           "2.5.4.8" = "ST", "2.5.4.10" = "O", "2.5.4.11" = "OU", "2.5.4.97" = "organizationIdentifier",
                           "1.2.840.113549.1.9.1" = "emailAddress")
sframe_cert_subject <- function(ct) {
  b <- sframe_cert_tbs(ct)
  part <- vapply(sframe_der_kids(b$d, b$t[[5]]), function(s) {
    paste(vapply(sframe_der_kids(b$d, s), function(a) {
      k <- sframe_der_kids(b$d, a)
      oid <- sframe_der_oid(b$d, k[[1]])
      v <- sframe_der_val(b$d, k[[2]])
      v <- if (k[[2]]$tag == 0x1e) iconv(list(v), "UTF-16BE", "UTF-8") else rawToChar(v)
      if (k[[2]]$tag == 0x14) v <- iconv(v, "latin1", "UTF-8")
      Encoding(v) <- "UTF-8"
      paste0(if (oid %in% names(sframe_cert_name_oids)) sframe_cert_name_oids[[oid]] else oid, "=",
             gsub("([,+\"\\\\<>;])", "\\\\\\1", v))
    }, character(1)), collapse = "+")
  }, character(1))
  paste(rev(part), collapse = ",")
}
sframe_cert_valid_at <- function(ct, at) {
  v <- sframe_cert_validity(ct)
  length(v) == 2L && !anyNA(v) && !is.na(at) && at >= v[1] && at <= v[2]
}
sframe_cert_issues <- function(ct) {
  b <- sframe_cert_tbs(ct)
  ext <- Filter(function(n) n$tag == 0xa3, b$t)
  if (!length(ext)) return(FALSE)
  for (e in sframe_der_kids(b$d, sframe_der_kids(b$d, ext[[1]])[[1]])) {
    k <- sframe_der_kids(b$d, e)
    if (sframe_der_oid(b$d, k[[1]]) != "2.5.29.19") next
    v <- sframe_der_val(b$d, k[[length(k)]])
    ca <- sframe_der_kids(v, sframe_der_node(v, 1L, length(v)))
    return(length(ca) > 0L && ca[[1]]$tag == 0x01 && identical(sframe_der_val(v, ca[[1]]), as.raw(0xff)))
  }
  FALSE
}
sframe_cert_signed_by <- function(ct, issuer) {
  b <- sframe_cert_tbs(ct); i <- sframe_cert_tbs(issuer)
  if (!identical(sframe_der_all(b$d, b$t[[3]]), sframe_der_all(i$d, i$t[[5]]))) return(FALSE)
  top <- sframe_der_kids(b$d, sframe_der_node(b$d, 1L, length(b$d)))
  h <- unname(sframe_ts_sig_hashes[sframe_der_oid(b$d, sframe_der_kids(b$d, top[[2]])[[1]])])
  if (is.na(h)) return(FALSE)
  # The first byte of a bit string counts its unused bits.
  isTRUE(tryCatch(openssl::signature_verify(sframe_der_all(b$d, top[[1]]), sframe_der_val(b$d, top[[3]])[-1],
                                            hash = getExportedValue("openssl", h),
                                            pubkey = sframe_cert_pubkey(issuer)), error = function(e) FALSE))
}
sframe_ts_chained_at <- function(ct, others, roots, at, depth = 5L) {
  if (depth < 1L || !sframe_cert_valid_at(ct, at)) return(FALSE)
  for (r in roots) if (sframe_cert_valid_at(r, at) && sframe_cert_signed_by(ct, r)) return(TRUE)
  for (i in seq_along(others)) {
    if (sframe_cert_issues(others[[i]]) && sframe_cert_signed_by(ct, others[[i]]) &&
        sframe_ts_chained_at(others[[i]], others[-i], roots, at, depth - 1L)) return(TRUE)
  }
  FALSE
}

SFRAME_TS_CHECKS <- c(
  granted   = "The reply is well formed and granted",
  imprint   = "The dated value is this plan's note",
  nonce     = "The random number sent comes back",
  digest    = "The content digest matches",
  signature = "The signature matches the certificate named",
  purpose   = "The certificate is for time stamping only",
  trusted   = "The certificate chains to a known root",
  validity  = "The date falls inside the certificate's validity")

# Checks a receipt against an imprint. Each check has its own field, so the
# caller can name the first that failed. A check that could not be reached
# because an earlier one failed is FALSE. The nonce is NA when none is given.
sframe_ts_check <- function(x, imprint, nonce = NULL, roots = NULL) {
  roots <- roots %||% getOption("surveyframe.plan_date_roots") %||% sframe_ts_roots()
  ok <- stats::setNames(rep(FALSE, length(SFRAME_TS_CHECKS)), names(SFRAME_TS_CHECKS))
  if (is.null(nonce)) ok[["nonce"]] <- NA
  res <- list(time = as.POSIXct(NA, tz = "UTC"), service = NA_character_, checks = ok,
              imprint = raw(0), error = NULL)
  read <- tryCatch({
    top <- sframe_der_kids(x, sframe_der_node(x, 1L, length(x)))
    status <- as.integer(sframe_der_val(x, sframe_der_kids(x, top[[1]])[[1]]))
    if (!length(status) || !status[1] %in% 0:1 || length(top) < 2L) stop("the service refused the request")
    ci <- sframe_der_kids(x, top[[2]])
    if (sframe_der_oid(x, ci[[1]]) != "1.2.840.113549.1.7.2") stop("the reply holds no signed data")
    sd <- sframe_der_kids(x, sframe_der_kids(x, ci[[2]])[[1]])
    eci <- sframe_der_kids(x, sd[[3]])
    if (sframe_der_oid(x, eci[[1]]) != "1.2.840.113549.1.9.16.1.4") stop("the reply holds no time stamp")
    tst <- sframe_der_val(x, sframe_der_kids(x, eci[[2]])[[1]])
    ti <- sframe_der_kids(tst, sframe_der_node(tst, 1L, length(tst)))
    if (length(ti) < 5L || ti[[5]]$tag != 0x18) stop("the receipt holds no time")
    list(top = top, sd = sd, tst = tst, ti = ti)
  }, error = function(e) e)
  if (inherits(read, "error")) { res$error <- conditionMessage(read); return(res) }
  ok[["granted"]] <- TRUE
  sd <- read$sd; tst <- read$tst; ti <- read$ti
  mi <- sframe_der_kids(tst, ti[[3]])
  res$imprint <- sframe_der_val(tst, mi[[2]])
  ok[["imprint"]] <- identical(sframe_der_oid(tst, sframe_der_kids(tst, mi[[1]])[[1]]), "2.16.840.1.101.3.4.2.1") &&
    identical(res$imprint, as.raw(imprint))
  res$time <- as.POSIXct(sub("[.][0-9]+", "", rawToChar(sframe_der_val(tst, ti[[5]]))),
                         format = "%Y%m%d%H%M%SZ", tz = "UTC")
  if (!is.null(nonce)) {
    strip0 <- function(v) { while (length(v) > 1L && v[1] == as.raw(0)) v <- v[-1]; v }
    non <- Filter(function(n) n$tag == 0x02, if (length(ti) > 5L) ti[6:length(ti)] else list())
    ok[["nonce"]] <- length(non) == 1L && identical(strip0(sframe_der_val(tst, non[[1]])), strip0(nonce))
  }
  more <- tryCatch({
    tags <- vapply(sd, function(n) n$tag, 0L)
    certs <- if (any(tags == 0xa0)) lapply(sframe_der_kids(x, sd[[which(tags == 0xa0)[1]]]),
      function(n) openssl::read_cert(sframe_der_all(x, n), der = TRUE)) else list()
    si <- sframe_der_kids(x, sframe_der_kids(x, sd[[length(sd)]])[[1]])
    sid <- sframe_der_kids(x, si[[2]])
    dig <- unname(sframe_ts_hash_oids[sframe_der_oid(x, sframe_der_kids(x, si[[3]])[[1]])])
    sa <- si[[4]]
    md <- NULL
    if (sa$tag == 0xa0) for (a in sframe_der_kids(x, sa)) {
      p <- sframe_der_kids(x, a)
      if (sframe_der_oid(x, p[[1]]) == "1.2.840.113549.1.9.4") md <- sframe_der_val(x, sframe_der_kids(x, p[[2]])[[1]])
    }
    list(certs = certs, si = si, sid = sid, dig = dig, sa = sa, md = md)
  }, error = function(e) NULL)
  if (is.null(more)) { res$checks <- ok; return(res) }
  hash_fn <- if (!is.na(more$dig)) getExportedValue("openssl", more$dig) else NULL
  ok[["digest"]] <- !is.null(hash_fn) && !is.null(more$md) && identical(more$md, as.raw(hash_fn(tst)))
  signer <- Filter(function(ct) {
    b <- tryCatch(sframe_cert_tbs(ct), error = function(e) NULL)
    !is.null(b) && identical(sframe_der_val(b$d, b$t[[1]]), sframe_der_val(x, more$sid[[2]])) &&
      identical(sframe_der_all(b$d, b$t[[3]]), sframe_der_all(x, more$sid[[1]]))
  }, more$certs)
  if (length(signer) == 1L) {
    res$service <- sframe_cert_subject(signer[[1]])
    signed <- sframe_der_all(x, more$sa); signed[1] <- as.raw(0x31)
    ok[["signature"]] <- !is.null(hash_fn) && isTRUE(tryCatch(openssl::signature_verify(signed,
      sframe_der_val(x, more$si[[6]]), hash = hash_fn, pubkey = sframe_cert_pubkey(signer[[1]])),
      error = function(e) FALSE))
    # Only a certificate issued for time stamping alone, with that use marked
    # critical, may date a plan. Without this, a receipt signed again with an
    # ordinary web certificate that chains to a public root passes the rest.
    ok[["purpose"]] <- isTRUE(tryCatch({
      b <- sframe_cert_tbs(signer[[1]])
      exts <- sframe_der_kids(b$d, sframe_der_kids(b$d, Filter(function(n) n$tag == 0xa3, b$t)[[1]])[[1]])
      eku <- Filter(function(e) sframe_der_oid(b$d, sframe_der_kids(b$d, e)[[1]]) == "2.5.29.37", exts)
      k <- sframe_der_kids(b$d, eku[[1]])
      v <- sframe_der_val(b$d, k[[length(k)]])
      uses <- vapply(sframe_der_kids(v, sframe_der_node(v, 1L, length(v))), function(n) sframe_der_oid(v, n), "")
      length(eku) == 1L && length(k) == 3L && identical(sframe_der_val(b$d, k[[2]]), as.raw(0xff)) &&
        identical(uses, "1.3.6.1.5.5.7.3.8")
    }, error = function(e) FALSE))
    others <- more$certs[!vapply(more$certs, identical, logical(1), signer[[1]])]
    ok[["trusted"]] <- isTRUE(tryCatch(openssl::cert_verify(c(signer, others), roots),
                                       error = function(e) FALSE)) ||
      isTRUE(tryCatch(sframe_ts_chained_at(signer[[1]], others, roots, res$time), error = function(e) FALSE))
    val <- sframe_cert_validity(signer[[1]])
    ok[["validity"]] <- length(val) == 2L && !anyNA(val) && !is.na(res$time) &&
      res$time >= val[1] && res$time <= val[2]
  }
  res$checks <- ok
  res
}

#' Write a plan note for dating
#'
#' The plan note is a 2-line text file built from the questionnaire's content
#' fingerprint alone, so anyone can write it again from the `.sframe` file. Any
#' time stamp service can date it, as can an OSF registration or an e-mail to a
#' supervisor. [sframe_date_plan()] dates it with an RFC 3161 service and
#' [sframe_check_plan_date()] checks the receipt.
#'
#' Date the questionnaire as the last step before collection, after Host has
#' added the web app address, since that address is part of the fingerprint.
#'
#' @param instrument An `sframe` object.
#' @param path Character or NULL. Where to write the note. NULL writes nothing.
#' @return The note's text, invisibly when `path` is given.
#' @examples
#' ins <- sframe_demo("two_group")$instrument
#' cat(sframe_plan_note(ins))
#' @family Plan functions
#' @export
sframe_plan_note <- function(instrument, path = NULL) {
  sframe_check_instrument(instrument)
  bytes <- sframe_plan_note_bytes(sframe_content_hash(instrument))
  if (is.null(path)) return(rawToChar(bytes))
  writeBin(bytes, path)
  invisible(rawToChar(bytes))
}

sframe_plan_date_service_url <- function(service) {
  service <- service %||% "freetsa"
  if (!is.character(service) || length(service) != 1L || is.na(service)) {
    rlang::abort("`service` is \"freetsa\" or the address of another RFC 3161 service.",
                 class = "sframe_error")
  }
  if (tolower(service) %in% names(SFRAME_TS_SERVICES)) return(SFRAME_TS_SERVICES[[tolower(service)]])
  if (!grepl("^https?://", service)) {
    rlang::abort(paste0("`service` is \"freetsa\" or the address of another RFC 3161 service, not \"",
                        service, "\"."), class = "sframe_error")
  }
  service
}

#' Date the plan with a time stamp service
#'
#' Sends the SHA-256 of the questionnaire's plan note, and a random number, to
#' an RFC 3161 time stamp service, checks the reply and saves it unchanged as
#' the receipt. Nothing else leaves the computer: no title, name, path or R
#' version. It runs only when called, with 1 try and a 15 second limit.
#'
#' The default service is FreeTSA, <https://freetsa.org>, an independent
#' project that any software may use at up to 1 request a second. It has no
#' outside audit and promises no uptime. For stronger evidence, also register
#' the plan with OSF or Zenodo.
#'
#' Save a copy of the dated `.sframe` file beside the receipt, since an
#' amended file no longer holds the original wording. An amended file still
#' points to its receipt through its amendment log. [sframe_add_receipt()]
#' keeps the receipt inside the questionnaire, so the 2 travel together.
#'
#' @param instrument An `sframe` object, as it will be collected with.
#' @param path Character. Where to save the receipt, usually `<study>.tsr`
#'   beside `<study>.sframe`.
#' @param service Character or NULL. `"freetsa"` (the default), or the
#'   address of another RFC 3161 service whose terms allow your use.
#' @param overwrite Logical. Whether to replace an existing receipt.
#' @return The checked receipt, as [sframe_check_plan_date()] returns it,
#'   invisibly. The time stamp service not answering is an error of class
#'   `sframe_service_error`, and leaves no file.
#' @examples
#' \dontrun{
#' ins <- read_sframe("study.sframe")
#' sframe_date_plan(ins, "study.tsr")
#' }
#' @family Plan functions
#' @export
sframe_date_plan <- function(instrument, path, service = NULL, overwrite = FALSE) {
  sframe_check_instrument(instrument)
  if (!is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)) {
    rlang::abort("`path` is the file to save the receipt in, such as \"study.tsr\".", class = "sframe_error")
  }
  if (file.exists(path) && !isTRUE(overwrite)) {
    rlang::abort(paste0("\"", path, "\" already exists. Set `overwrite = TRUE` to replace it."), class = "sframe_error")
  }
  url <- sframe_plan_date_service_url(service)
  if (!requireNamespace("curl", quietly = TRUE)) {
    rlang::abort(paste("Dating the plan needs the curl package. Install it with install.packages(\"curl\"),",
                       "or save the plan note with sframe_plan_note() and date it another way."),
                 class = "sframe_error")
  }
  imprint <- sframe_plan_note_imprint(sframe_content_hash(instrument))
  q <- sframe_ts_request(imprint)
  h <- curl::new_handle(post = TRUE, postfields = as.vector(q), timeout = 15, connecttimeout = 15)
  curl::handle_setheaders(h, "Content-Type" = "application/timestamp-query")
  res <- tryCatch(curl::curl_fetch_memory(url, handle = h), error = function(e) e)
  failed <- inherits(res, "error") || !identical(as.integer(res$status_code), 200L)
  if (!failed) {
    checked <- sframe_ts_check(res$content, imprint, attr(q, "nonce"))
    failed <- !isTRUE(checked$checks[["granted"]])
  }
  if (failed) {
    rlang::abort(paste("The time stamp service did not answer, so the plan is not dated. Nothing was changed.",
                       "Try again, choose another service, or save the plan note and date it another way."),
                 class = c("sframe_service_error", "sframe_error"), service = url)
  }
  bad <- names(checked$checks)[!checked$checks %in% TRUE & !is.na(checked$checks)]
  bad <- setdiff(bad, "trusted")
  if (length(bad)) {
    rlang::abort(paste0("The service's reply did not pass the check \"", SFRAME_TS_CHECKS[[bad[1]]],
                        "\", so it was not saved and the plan is not dated."),
                 class = c("sframe_service_error", "sframe_error"), service = url)
  }
  writeBin(res$content, path)
  out <- sframe_check_plan_date(instrument, path)
  out$checks[["nonce"]] <- checked$checks[["nonce"]]
  out$nonce_checked <- TRUE
  invisible(out)
}

# The fingerprints a receipt for this questionnaire may name: the current
# one, then the one each amendment started from, oldest first. Returns the
# fingerprint and how many amendments were made after it.
sframe_plan_date_candidates <- function(instrument) {
  am <- instrument$amendments %||% list()
  prev <- vapply(am, function(a) as.character(a$previous_hash %||% "")[1], character(1))
  data.frame(fingerprint = c(sframe_content_hash(instrument), prev),
             after = c(0L, length(prev) - seq_along(prev) + 1L),
             stringsAsFactors = FALSE)
}

#' Check a plan's dated receipt
#'
#' Checks a receipt from an RFC 3161 time stamp service against the
#' questionnaire, offline, and compares its date with the first response time
#' the responses record. A receipt dated before an amendment still matches
#' through the amendment log, and the amendments made after the date are
#' counted.
#'
#' The checks, in order: the reply is well formed and granted, it dates this
#' plan's note, its content digest and signature match, the signing
#' certificate is for time stamping only, it chains to a root in
#' `openssl::ca_bundle()` or to FreeTSA's own root, which surveyframe carries,
#' and the date falls inside the certificate's validity. The certificates are
#' judged by the receipt's date, so a receipt still passes after they expire.
#' A receipt that passes every check but the root is reported as
#' dated by a service surveyframe does not recognise, and its timing is not
#' confirmed.
#'
#' The first response is the earliest `sframe_received_at` when every
#' response carries one, and the earliest `submitted_at` otherwise, which is
#' the respondent's own clock. All times are UTC.
#'
#' @param instrument An `sframe` object.
#' @param receipt Character path to a `.tsr` file, or a raw vector. Leave it
#'   `NULL` to check the receipt kept in the questionnaire with
#'   [sframe_add_receipt()]. When it holds more than 1, the check takes the
#'   one that passes, has the fewest amendments after it and is the earliest.
#'   A receipt given here wins over any in the questionnaire.
#' @param responses A data frame of responses, or NULL.
#' @return An object of class `sframe_plan_date`: a list with `status`
#'   (`"dated"`, `"unrecognised"`, `"other_plan"` or `"invalid"`),
#'   `dated_at`, `service`, `checks` (a named logical vector), `failed` (the
#'   first check that failed, or NA), `fingerprint`, `amendments_after`,
#'   `first_response`, `first_response_source`, `came_first` and `sentence`,
#'   the line a report prints.
#' @examples
#' ins <- read_sframe(system.file("extdata", "demos", "two_group.sframe",
#'                                package = "surveyframe"))
#' # A receipt from a time stamp service is read the same way:
#' # sframe_check_plan_date(ins, "two_group.tsr")
#' @family Plan functions
#' @export
sframe_check_plan_date <- function(instrument, receipt = NULL, responses = NULL) {
  sframe_check_instrument(instrument)
  x <- if (is.null(receipt)) sframe_plan_receipt_held(instrument) else sframe_receipt_bytes(receipt)
  if (is.null(x)) {
    rlang::abort(paste("This questionnaire holds no dated receipt. Give `receipt`, the path to a .tsr file or",
                       "its bytes, or keep 1 in the questionnaire with sframe_add_receipt()."),
                 class = "sframe_error")
  }
  cand <- sframe_plan_date_candidates(instrument)
  checked <- NULL; matched <- NA_integer_
  for (i in seq_len(nrow(cand))) {
    if (!grepl("^[0-9a-f]{64}$", cand$fingerprint[i])) next
    r <- sframe_ts_check(x, sframe_plan_note_imprint(cand$fingerprint[i]))
    if (is.null(checked)) checked <- r
    if (isTRUE(r$checks[["imprint"]])) { checked <- r; matched <- i; break }
  }
  ok <- checked$checks
  hard <- c("granted", "imprint", "digest", "signature", "purpose", "validity")
  status <- if (!isTRUE(ok[["granted"]])) "invalid"
    else if (!isTRUE(ok[["imprint"]])) "other_plan"
    else if (!all(ok[hard])) "invalid"
    else if (!isTRUE(ok[["trusted"]])) "unrecognised"
    else "dated"
  # The check a reader is told about: the first that failed among those that
  # make a receipt wrong, else the root.
  first_fail <- c(hard[!ok[hard] %in% TRUE], if (!isTRUE(ok[["trusted"]])) "trusted")[1]
  first <- sframe_plan_date_first_response(responses)
  out <- structure(list(
    status = status, dated_at = checked$time, service = sframe_plan_date_service_name(checked$service),
    checks = ok, failed = if (is.na(first_fail)) NA_character_ else SFRAME_TS_CHECKS[[first_fail]],
    error = checked$error,
    fingerprint = if (is.na(matched)) NA_character_ else cand$fingerprint[matched],
    amendments_after = if (is.na(matched)) NA_integer_ else cand$after[matched],
    first_response = first$time, first_response_source = first$source,
    started_before = first$started_before_n(checked$time),
    came_first = if (status == "dated" && !is.na(first$time)) checked$time < first$time else NA,
    nonce_checked = FALSE), class = "sframe_plan_date")
  out$fingerprints <- sframe_plan_date_fingerprints(
    responses, if (is.na(out$fingerprint)) sframe_content_hash(instrument) else out$fingerprint)
  out$sentence <- sframe_plan_date_sentence(out)
  out
}

# How many responses carry the plan's fingerprint, a different one, or none,
# with the line a report prints. NULL without responses.
sframe_plan_date_fingerprints <- function(responses, fingerprint) {
  if (!is.data.frame(responses) || !nrow(responses)) return(NULL)
  n <- nrow(responses)
  fp <- if ("sframe_plan_fingerprint" %in% names(responses)) as.character(responses$sframe_plan_fingerprint) else rep(NA_character_, n)
  fp[!is.na(fp) & !nzchar(trimws(fp))] <- NA_character_
  carried <- sum(!is.na(fp)); same <- sum(fp %in% fingerprint); other <- carried - same
  line <- if (carried == 0L) {
    "Responses do not record which version of the plan they were collected with."
  } else if (other > 0L) {
    sprintf("%d of %d %s a different fingerprint, so %s collected with another version.",
            other, n, if (n == 1L) "response carries" else "responses carry",
            if (other == 1L) "it was" else "they were")
  } else if (same == n) {
    if (n == 1L) "The 1 response carries this plan's fingerprint." else sprintf("All %d responses carry this plan's fingerprint.", n)
  } else {
    sprintf("%d of %d responses carry this plan's fingerprint, and the rest record none.", same, n)
  }
  list(n = n, same = same, other = other, none = n - carried, sentence = line)
}

# The service's name for a reader: the organisation in the certificate's
# subject, else its common name.
sframe_plan_date_service_name <- function(subject) {
  if (is.null(subject) || is.na(subject)) return(NA_character_)
  pick <- function(key) {
    m <- regmatches(subject, regexec(paste0("(^|,)\\s*", key, "\\s*=\\s*([^,]+)"), subject))[[1]]
    if (length(m) >= 3L) trimws(m[3]) else NA_character_
  }
  o <- pick("O")
  if (!is.na(o)) return(sub(",? (Inc|Ltd|Limited|LLC)\\.?$", "", o))
  cn <- pick("CN")
  if (!is.na(cn)) cn else subject
}

# The first response time and where it comes from.
sframe_plan_date_first_response <- function(responses) {
  none <- list(time = as.POSIXct(NA, tz = "UTC"), source = NA_character_,
               started_before_n = function(t) NA_integer_)
  if (!is.data.frame(responses) || !nrow(responses)) return(none)
  as_utc <- function(v) {
    v <- as.character(v)
    t <- as.POSIXct(sub("Z$", "", sub("T", " ", v)), tz = "UTC", format = "%Y-%m-%d %H:%M:%OS")
    miss <- is.na(t) & !is.na(v) & nzchar(v)
    if (any(miss)) t[miss] <- as.POSIXct(v[miss], tz = "UTC", optional = TRUE)
    t
  }
  src <- NA_character_; times <- NULL
  if ("sframe_received_at" %in% names(responses)) {
    t <- as_utc(responses$sframe_received_at)
    if (length(t) && !anyNA(t)) { times <- t; src <- "received" }
  }
  if (is.null(times) && "submitted_at" %in% names(responses)) {
    t <- as_utc(responses$submitted_at)
    if (any(!is.na(t))) { times <- t; src <- "submitted" }
  }
  if (is.null(times)) return(none)
  started <- if ("started_at" %in% names(responses)) as_utc(responses$started_at) else NULL
  list(time = min(times, na.rm = TRUE), source = src,
       started_before_n = function(d) {
         if (is.null(started) || is.na(d)) return(NA_integer_)
         sum(!is.na(started) & started < d & !is.na(times) & times >= d)
       })
}

sframe_plan_date_when <- function(t, time = TRUE) {
  if (is.na(t)) return("an unknown date")
  d <- paste(as.integer(format(t, "%d", tz = "UTC")), format(t, "%B %Y", tz = "UTC"))
  if (time) paste0(d, ", ", format(t, "%H:%M", tz = "UTC"), " UTC") else d
}

# The report's sentence for a checked receipt.
sframe_plan_date_sentence <- function(x) {
  if (is.null(x)) return("Timing not shown. This plan has no dated receipt.")
  when <- sframe_plan_date_when(x$dated_at)
  by <- if (!is.na(x$service)) paste0(", by ", x$service) else ""
  amend <- if (!is.na(x$amendments_after) && x$amendments_after > 0L) {
    sprintf(" The questionnaire has %d %s made after that date. %s listed under Amendments.",
            x$amendments_after, if (x$amendments_after == 1L) "amendment" else "amendments",
            if (x$amendments_after == 1L) "It is" else "They are")
  } else ""
  switch(x$status,
    other_plan = "Timing not shown. The receipt is for a different version of the plan, and no amendment links the two.",
    invalid = sprintf("Timing not shown. The receipt did not pass the check \"%s\".", x$failed),
    unrecognised = paste0("The plan carries a receipt dated ", sframe_plan_date_when(x$dated_at, FALSE),
                          " from a service that surveyframe does not recognise. Timing is not confirmed.", amend),
    dated = {
      head <- paste0("The plan was dated ", when, by, ".")
      if (is.na(x$first_response)) {
        paste0(head, " The responses carry no times, so the order is not shown.", amend)
      } else {
        own <- identical(x$first_response_source, "submitted")
        resp <- sframe_plan_date_when(x$first_response, FALSE)
        if (isTRUE(x$came_first)) {
          paste0(head, " The first response was ", if (own) "submitted " else "received ", resp,
                 if (own) ", by the respondent's own clock" else "",
                 if (own) ". The plan came first by that record." else ". The plan came first.", amend)
        } else {
          paste0(head, " The first response is recorded on ", resp, ", before that date.", amend)
        }
      }
    })
}

#' @export
print.sframe_plan_date <- function(x, ...) {
  cat("Plan date receipt\n")
  cat(" ", x$sentence, "\n\n")
  for (n in names(x$checks)) {
    v <- x$checks[[n]]
    cat(sprintf("  %-52s %s\n", SFRAME_TS_CHECKS[[n]], if (is.na(v)) "not checked" else if (v) "passes" else "fails"))
  }
  if (!is.null(x$fingerprints)) cat("\n ", x$fingerprints$sentence, "\n")
  if (!is.null(x$error)) cat("\n  ", x$error, "\n", sep = "")
  cat("\n ", SFRAME_PLAN_DATE_LIMIT, "\n")
  invisible(x)
}
