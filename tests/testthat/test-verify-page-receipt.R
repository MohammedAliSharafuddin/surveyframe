# tests/testthat/test-verify-page-receipt.R
#
# The website's verify page checks a dated receipt in the browser. Its check
# runs here through node on the receipts R is tested with, and has to give
# R's verdict on each. The page is not part of the built package.

test_that("the verify page gives R's verdict on every receipt", {
  skip_on_cran()
  page <- test_path("..", "..", "pkgdown", "extra", "verify", "index.html")
  skip_if_not(file.exists(page), "the website source is not here")
  node <- Sys.which("node")
  skip_if(!nzchar(node), "node not found")
  dir <- normalizePath(test_path("fixtures", "plan_date"))
  js <- regmatches(paste(readLines(page, encoding = "UTF-8"), collapse = "\n"),
                   gregexpr("(?s)<script>\n'use strict';.*?</script>", paste(readLines(page, encoding = "UTF-8"), collapse = "\n"), perl = TRUE))[[1]]
  expect_length(js, 1L)
  js <- sub("(?s)// -- Wiring.*$", "", sub("^<script>", "", js), perl = TRUE)

  ins <- read_sframe(file.path(dir, "plan.sframe"))
  new <- ins
  new$items[[1]]$label <- paste0(new$items[[1]]$label, " (reworded)")
  amended <- tempfile(fileext = ".sframe")
  script <- tempfile(fileext = ".js")
  on.exit(unlink(c(amended, script)), add = TRUE)
  write_sframe(suppressMessages(amend_sframe(ins, new, reason_code = "instrument_revision",
                                             reason_text = "Clearer wording",
                                             deviation_report = "Wording of question 1 only.")), amended)
  writeLines(c("const fs=require('fs');globalThis.window=globalThis;", js, "
(async function(){
  const dir=process.argv[2],read=function(f){return new Uint8Array(fs.readFileSync(f));};
  const pem=fs.readFileSync(dir+'/root.pem','utf8').replace(/-----[^-]+-----|\\s/g,'');
  const test=[Uint8Array.from(Buffer.from(pem,'base64'))],own=receiptRoots();
  async function fps(f){const p=JSON.parse(fs.readFileSync(f,'utf8'));
    return [await contentHash(p)].concat((p.amendments||[]).map(function(a){return a.previous_hash;}));}
  const plan=await fps(dir+'/plan.sframe'),am=await fps(process.argv[3]);
  async function say(name,bytes,f,roots){const r=await checkReceipt(bytes,f,roots);
    console.log([name,r.status,isNaN(r.time)?'':new Date(r.time).toISOString().slice(0,19),r.service,r.matched].join('|'));}
  for(const n of ['rsa','ec','other_plan','forged','expired','refused'])await say(n,read(dir+'/'+n+'.tsr'),plan,test);
  await say('freetsa',read(dir+'/freetsa.tsr'),plan,own);
  await say('unknown_root',read(dir+'/rsa.tsr'),plan,own);
  await say('amended',read(dir+'/rsa.tsr'),am,test);
  const free=read(dir+'/freetsa.tsr');let wrong=0,tried=0;
  for(let i=0;i<free.length;i+=97){const y=free.slice();y[i]^=1;tried++;
    const r=await checkReceipt(y,plan,own);if(r.status==='dated'&&r.time!==(await checkReceipt(free,plan,own)).time)wrong++;}
  const z=free.slice(),at=Buffer.from(free).indexOf('20261224');z[at+7]^=1;
  await say('date_changed',z,plan,own);
  await say('cut',free.slice(0,900),plan,own);
  console.log(['bytes',wrong,tried>40].join('|'));
})().catch(function(e){console.log('ERROR|'+e.stack);process.exit(1);});"), script, useBytes = TRUE)
  out <- system2(node, shQuote(c(script, dir, amended)), stdout = TRUE, stderr = TRUE)
  got <- strsplit(out, "|", fixed = TRUE)
  names(got) <- vapply(got, `[`, "", 1L)
  expect_false("ERROR" %in% names(got), info = paste(out, collapse = "\n"))
  verdict <- function(n) got[[n]][2]

  old <- options(surveyframe.plan_date_roots = list(openssl::read_cert(file.path(dir, "root.pem"))))
  on.exit(options(old), add = TRUE)
  for (n in c("rsa", "ec", "other_plan", "forged", "expired", "refused")) {
    r <- sframe_check_plan_date(ins, file.path(dir, paste0(n, ".tsr")))
    expect_identical(verdict(n), r$status, info = n)
    if (r$status == "dated") {
      expect_identical(got[[n]][3], format(r$dated_at, "%Y-%m-%dT%H:%M:%S", tz = "UTC"), info = n)
      expect_identical(got[[n]][4], r$service, info = n)
    }
  }
  expect_identical(got$freetsa[2:5], c("dated", "2026-12-24T19:10:42", "Free TSA", "0"))
  expect_identical(verdict("unknown_root"), "unrecognised")
  expect_identical(got$amended[c(2, 5)], c("dated", "1"))
  expect_identical(verdict("date_changed"), "invalid")
  expect_identical(verdict("cut"), "invalid")
  expect_identical(got$bytes[2:3], c("0", "true"))
})

test_that("the verify page carries the same FreeTSA root as the package", {
  skip_on_cran()
  page <- test_path("..", "..", "pkgdown", "extra", "verify", "index.html")
  skip_if_not(file.exists(page), "the website source is not here")
  x <- readLines(page, encoding = "UTF-8")
  i <- grep("^var SFRAME_RECEIPT_ROOTS=", x)
  der <- openssl::base64_decode(gsub("[ ',]", "", x[i + 2L]))
  root <- openssl::read_cert(system.file("extdata", "plan_date_roots", "freetsa.pem", package = "surveyframe"))
  expect_identical(der, as.raw(unclass(root)))
})
