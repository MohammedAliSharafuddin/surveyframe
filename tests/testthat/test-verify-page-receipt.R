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

test_that("the verify page reads a receipt and a registration inside the file as R does", {
  skip_on_cran()
  page <- test_path("..", "..", "pkgdown", "extra", "verify", "index.html")
  skip_if_not(file.exists(page), "the website source is not here")
  node <- Sys.which("node")
  skip_if(!nzchar(node), "node not found")
  dir <- normalizePath(test_path("fixtures", "plan_date"))
  js <- regmatches(paste(readLines(page, encoding = "UTF-8"), collapse = "\n"),
                   gregexpr("(?s)<script>\n'use strict';.*?</script>", paste(readLines(page, encoding = "UTF-8"), collapse = "\n"), perl = TRUE))[[1]]
  js <- sub("(?s)// -- Wiring.*$", "", sub("^<script>", "", js), perl = TRUE)

  plan <- read_sframe(file.path(dir, "plan.sframe"))
  entry <- function(name, fp = surveyframe:::sframe_content_hash(plan)) {
    f <- file.path(dir, paste0(name, ".tsr"))
    list(type = "receipt", fingerprint = fp, date = "2026-12-24T00:00:00Z",
         receipt = openssl::base64_encode(readBin(f, "raw", file.size(f))))
  }
  amend <- function(x) {
    new <- x
    new$items[[1]]$label <- paste0(new$items[[1]]$label, " (reworded)")
    suppressMessages(amend_sframe(x, new, "instrument_revision", "Clearer wording",
                                  deviation_report = "Wording of question 1 only."))
  }
  free <- sframe_add_receipt(plan, file.path(dir, "freetsa.tsr"))
  both <- sframe_add_registration(free, "osf", id = "10.17605/OSF.IO/ABCDE", date = "2026-12-24")
  # Receipts sframe_add_receipt() refuses, put in a file by hand.
  forced <- function(name) { x <- plan; x$plan_records <- list(entry(name)); x }
  address <- sframe_add_registration(plan, "other", url = "https://registry.example/plans/12", date = "2026-12-24")
  files <- list(free = free, both = both, amended = amend(both), rsa = forced("rsa"), forged = forced("forged"),
                expired = forced("expired"), refused = forced("refused"), other_plan = forced("other_plan"),
                address = address, none = plan)
  paths <- vapply(files, function(x) { f <- tempfile(fileext = ".sframe"); write_sframe(x, f); f }, "")
  script <- tempfile(fileext = ".js")
  on.exit(unlink(c(paths, script)), add = TRUE)
  writeLines(c("const fs=require('fs');globalThis.window=globalThis;const els={};",
    "globalThis.document={getElementById:function(i){return els[i]||(els[i]={style:{},innerHTML:'',focus:function(){}});}};", js, "
(async function(){
  const pem=fs.readFileSync(process.argv[2]+'/root.pem','utf8').replace(/-----[^-]+-----|\\s/g,'');
  const test=Uint8Array.from(Buffer.from(pem,'base64'));
  const out=[];
  for(const f of process.argv.slice(3)){
    const text=fs.readFileSync(f,'utf8'),p=JSON.parse(text);
    const fps=[await contentHash(p)].concat((p.amendments||[]).map(function(a){return a.previous_hash;}));
    const held=await heldRecords(p,fps,receiptRoots().concat([test])),best=bestReceipt(held);
    await verify(text,null);
    out.push({held:held.map(function(h){return{type:h.type,status:h.status,after:h.after,link:h.link||'',
      time:h.type==='receipt'&&!isNaN(h.time)?new Date(h.time).toISOString().slice(0,19)+'Z':'',fp:h.fingerprint};}),
      best:best?best.status:'',page:els.result.innerHTML});
  }
  console.log(JSON.stringify(out));
})().catch(function(e){console.log('ERROR|'+e.stack);process.exit(1);});"), script, useBytes = TRUE)
  raw <- system2(node, shQuote(c(script, dir, paths)), stdout = TRUE, stderr = TRUE)
  expect_false(any(startsWith(raw, "ERROR")), info = paste(raw, collapse = "\n"))
  got <- jsonlite::parse_json(paste(raw, collapse = "\n"))
  names(got) <- names(files)

  old <- options(surveyframe.plan_date_roots = c(surveyframe:::sframe_ts_roots(),
                                                 list(openssl::read_cert(file.path(dir, "root.pem")))))
  on.exit(options(old), add = TRUE)
  for (n in names(files)) {
    r <- sframe_plan_records(files[[n]])
    expect_length(got[[n]]$held, nrow(r))
    for (i in seq_len(nrow(r))) {
      h <- got[[n]]$held[[i]]
      expect_identical(h$type, r$type[i], info = n)
      expect_identical(h$status, r$status[i], info = n)
      expect_identical(h$after %||% NA_integer_, r$amendments_after[i], info = n)
      if (r$status[i] %in% c("dated", "stated")) expect_identical(h$fp, r$fingerprint[i], info = n)
      if (r$type[i] == "receipt" && r$status[i] == "dated") expect_identical(h$time, r$date[i], info = n)
      if (r$type[i] == "registration") expect_identical(h$link, r$link[i], info = n)
    }
    if (any(r$type == "receipt")) {
      expect_identical(got[[n]]$best, sframe_check_plan_date(files[[n]])$status, info = n)
    }
  }
  expect_match(got$both$page, "Plan dated 24 December 2026, 19:10 UTC, by Free TSA", fixed = TRUE)
  expect_match(got$both$page, "Stated by the researcher, and not checked here.", fixed = TRUE)
  expect_match(got$both$page, 'href="https://doi.org/10.17605/OSF.IO/ABCDE"', fixed = TRUE)
  expect_match(got$amended$page, "1 amendment was made after it.", fixed = TRUE)
  expect_false(grepl("plan-records", got$none$page, fixed = TRUE))
  expect_match(got$none$page, "Add the dated receipt", fixed = TRUE)
})

test_that("the verify page lists the reviews inside the file without a name or a comment", {
  skip_on_cran()
  page <- test_path("..", "..", "pkgdown", "extra", "verify", "index.html")
  skip_if_not(file.exists(page), "the website source is not here")
  node <- Sys.which("node")
  skip_if(!nzchar(node), "node not found")
  html <- paste(readLines(page, encoding = "UTF-8"), collapse = "\n")
  js <- regmatches(html, gregexpr("(?s)<script>\n'use strict';.*?</script>", html, perl = TRUE))[[1]]
  js <- sub("(?s)// -- Wiring.*$", "", sub("^<script>", "", js), perl = TRUE)
  plan <- read_sframe(test_path("fixtures", "plan_date", "plan.sframe"))
  held <- sframe_add_record(plan, sframe_review(plan, "Invented Reviewer", "accept with changes", "2027-01-12",
                                                comments = "An invented comment."))
  held <- sframe_add_record(held, sframe_pilot(plan, 12, 11 / 12, "2027-01-20"))
  new <- held
  new$items[[1]]$label <- "Reworded"
  amended <- suppressMessages(amend_sframe(held, new, "instrument_revision", "Clearer wording",
                                           deviation_report = "Wording of question 1 only."))
  unnamed <- sframe_add_record(plan, sframe_review(plan, NULL, "accept", "2027-01-12"))
  files <- list(held = held, amended = amended, unnamed = unnamed, none = plan)
  paths <- vapply(files, function(x) { f <- tempfile(fileext = ".sframe"); write_sframe(x, f); f }, "")
  script <- tempfile(fileext = ".js")
  on.exit(unlink(c(paths, script)), add = TRUE)
  writeLines(c("const fs=require('fs');globalThis.window=globalThis;const els={};",
    "globalThis.document={getElementById:function(i){return els[i]||(els[i]={style:{},innerHTML:'',focus:function(){}});}};", js, "
(async function(){
  const out=[];
  for(const f of process.argv.slice(2)){await verify(fs.readFileSync(f,'utf8'),null);out.push(els.result.innerHTML);}
  console.log(JSON.stringify(out));
})().catch(function(e){console.log('ERROR|'+e.stack);process.exit(1);});"), script, useBytes = TRUE)
  raw <- system2(node, shQuote(c(script, paths)), stdout = TRUE, stderr = TRUE)
  expect_false(any(startsWith(raw, "ERROR")), info = paste(raw, collapse = "\n"))
  got <- stats::setNames(jsonlite::parse_json(paste(raw, collapse = "\n")), names(files))
  for (n in c("held", "amended")) {
    expect_match(got[[n]], "Content unchanged", fixed = TRUE)
    expect_match(got[[n]], "Reviews and pilots in this file (2)", fixed = TRUE)
    expect_match(got[[n]], "Accept with changes", fixed = TRUE)
    expect_match(got[[n]], "12 took part, 92% finished", fixed = TRUE)
    expect_match(got[[n]], "The file names a reviewer.", fixed = TRUE)
    expect_false(grepl("Invented Reviewer", got[[n]], fixed = TRUE))
    expect_false(grepl("An invented comment", got[[n]], fixed = TRUE))
  }
  expect_match(got$held, "It names this version.", fixed = TRUE)
  expect_match(got$amended, "1 amendment was made after it.", fixed = TRUE)
  expect_false(grepl("The file names a reviewer", got$unnamed, fixed = TRUE))
  expect_false(grepl("review-records", got$none, fixed = TRUE))
})
