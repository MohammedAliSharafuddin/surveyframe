# tests/testthat/fixtures/make_plan_date_fixtures.R
# Writes the receipts the plan dating tests read, from a test time stamp
# service made with OpenSSL. Nothing here contacts a real service. The keys
# are made in a temporary folder and deleted, so only certificates and
# receipts reach the repository. The certificates last 100 years, so the
# tests do not start failing when they expire. Run from the package root:
#
#   Rscript tests/testthat/fixtures/make_plan_date_fixtures.R

pkgload::load_all(quiet = TRUE)
out <- "tests/testthat/fixtures/plan_date"
dir.create(out, showWarnings = FALSE, recursive = TRUE)
work <- tempfile("tsa"); dir.create(work)
on.exit(unlink(work, recursive = TRUE), add = TRUE)
ossl <- function(...) {
  st <- system2("openssl", shQuote(c(...)), stdout = FALSE, stderr = FALSE)
  if (!identical(st, 0L)) stop("openssl ", paste(c(...), collapse = " "), " failed")
}
w <- function(...) file.path(work, ...)
days <- "36500"

# The dated plan: the two_group demo, written once so its fingerprint stays.
plan <- sframe_demo("two_group")$instrument
write_sframe(plan, file.path(out, "plan.sframe"), overwrite = TRUE)
plan <- read_sframe(file.path(out, "plan.sframe"))
fp <- sframe_content_hash(plan)

# A root, an intermediate, 2 time stamp certificates (RSA and EC), an
# ordinary web certificate and an expired time stamp certificate.
writeLines(c("basicConstraints=critical,CA:TRUE"), w("ca.ext"))
writeLines(c("extendedKeyUsage=critical,timeStamping"), w("tsa.ext"))
writeLines(c("extendedKeyUsage=serverAuth"), w("web.ext"))
ossl("req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", w("ca.key"), "-out", w("ca.pem"),
     "-days", days, "-subj", "/CN=surveyframe test root")
ossl("req", "-newkey", "rsa:2048", "-nodes", "-keyout", w("int.key"), "-out", w("int.csr"),
     "-subj", "/CN=surveyframe test intermediate")
ossl("x509", "-req", "-in", w("int.csr"), "-CA", w("ca.pem"), "-CAkey", w("ca.key"), "-CAcreateserial",
     "-out", w("int.pem"), "-days", days, "-extfile", w("ca.ext"))
leaf <- function(name, key, ext) {
  ossl("req", "-newkey", key, if (identical(key, "ec")) c("-pkeyopt", "ec_paramgen_curve:P-384"), "-nodes", "-keyout", w(paste0(name, ".key")), "-out", w(paste0(name, ".csr")),
       "-subj", paste0("/CN=surveyframe test ", name))
  ossl("x509", "-req", "-in", w(paste0(name, ".csr")), "-CA", w("int.pem"), "-CAkey", w("int.key"),
       "-CAcreateserial", "-out", w(paste0(name, ".pem")), "-days", days, "-extfile", w(ext))
}
leaf("rsa", "rsa:2048", "tsa.ext")
leaf("ec", "ec", "tsa.ext")
leaf("web", "rsa:2048", "web.ext")
# The expired certificate, valid only in 2020, made with openssl ca so its
# dates can be set.
dir.create(w("ca")); file.create(w("ca", "index.txt")); writeLines("1000", w("ca", "serial"))
writeLines(c("[ca]", "default_ca=d", "[d]", paste0("dir=", w("ca")), "database=$dir/index.txt",
             "serial=$dir/serial", "new_certs_dir=$dir", paste0("certificate=", w("int.pem")),
             paste0("private_key=", w("int.key")), "default_md=sha256", "policy=p", "copy_extensions=none",
             "[p]", "commonName=supplied", "[x]", "extendedKeyUsage=critical,timeStamping"), w("ca.cnf"))
ossl("req", "-newkey", "rsa:2048", "-nodes", "-keyout", w("old.key"), "-out", w("old.csr"),
     "-subj", "/CN=surveyframe test expired")
ossl("ca", "-batch", "-config", w("ca.cnf"), "-extensions", "x", "-in", w("old.csr"), "-out", w("old.pem"),
     "-startdate", "20200101000000Z", "-enddate", "20201231000000Z", "-notext")

writeLines("01", w("tsserial"))
tsa_cnf <- function(name, digest) {
  writeLines(c("[tsa]", "default_tsa=t", "[t]", paste0("serial=", w("tsserial")), "crypto_device=builtin",
               paste0("signer_cert=", w(paste0(name, ".pem"))), paste0("certs=", w("int.pem")),
               paste0("signer_key=", w(paste0(name, ".key"))), paste0("signer_digest=", digest),
               "default_policy=1.2.3.4.1", "digests=sha256", "ess_cert_id_chain=no"), w(paste0(name, ".cnf")))
}
stamp <- function(name, digest, fingerprint, file, nonce = as.raw(c(0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88))) {
  tsa_cnf(name, digest)
  q <- surveyframe:::sframe_ts_request(surveyframe:::sframe_plan_note_imprint(fingerprint), nonce)
  writeBin(as.vector(q), w("q.tsq"))
  ossl("ts", "-reply", "-config", w(paste0(name, ".cnf")), "-queryfile", w("q.tsq"), "-out", file.path(out, file))
}
stamp("rsa", "sha256", fp, "rsa.tsr")
stamp("ec", "sha512", fp, "ec.tsr")
stamp("rsa", "sha256", paste(rep("cd", 32), collapse = ""), "other_plan.tsr")
stamp("old", "sha256", fp, "expired.tsr")

# The forgery: the RSA receipt's dated content signed again with the web
# certificate, which chains to the same root.
ossl("ts", "-reply", "-in", file.path(out, "rsa.tsr"), "-token_out", "-out", w("tok.der"))
ossl("cms", "-verify", "-inform", "DER", "-in", w("tok.der"), "-noverify", "-out", w("tst.der"), "-binary")
ossl("cms", "-sign", "-binary", "-nodetach", "-in", w("tst.der"), "-econtent_type", "1.2.840.113549.1.9.16.1.4",
     "-signer", w("web.pem"), "-inkey", w("web.key"), "-certfile", w("int.pem"), "-outform", "DER",
     "-out", w("ftok.der"), "-md", "sha256", "-nosmimecap")
tok <- readBin(w("ftok.der"), "raw", file.size(w("ftok.der")))
body <- c(as.raw(c(0x30, 0x03, 0x02, 0x01, 0x00)), tok)
writeBin(c(as.raw(c(0x30, 0x82, length(body) %/% 256, length(body) %% 256)), body), file.path(out, "forged.tsr"))

# A refusal: status 2, rejection, with no time stamp.
writeBin(as.raw(c(0x30, 0x05, 0x30, 0x03, 0x02, 0x01, 0x02)), file.path(out, "refused.tsr"))
file.copy(w("ca.pem"), file.path(out, "root.pem"), overwrite = TRUE)
writeLines(c("The nonce sent with every receipt here is 1122334455667788.",
             paste("Plan fingerprint:", fp)), file.path(out, "README.txt"))
cat("Wrote", length(list.files(out)), "files to", out, "\n")
