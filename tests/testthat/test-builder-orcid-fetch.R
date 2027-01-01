# tests/testthat/test-builder-orcid-fetch.R
#
# SurveyBuilder's author rows, run under V8 (helper-v8-builder.R). New in
# 0.4.4: a Fetch button reads an author's public ORCID record and fills the
# name and current employer, and each author can tick CRediT roles. ORCID is
# never reached here: fetch is a stub that answers with the public record of
# ORCID's test iD, 0000-0002-1825-0097 (Josiah Carberry, Brown University).

orcid_stub <- "
var __fetched = [];
var fetch = function(url){
  __fetched.push(url);
  var body = /\\/person$/.test(url)
    ? { name: { 'given-names': { value: 'Josiah' }, 'family-name': { value: 'Carberry' } } }
    : { 'affiliation-group': [
        { summaries: [ { 'employment-summary': { 'end-date': { year: { value: '2001' } },
            organization: { name: 'Old College' } } } ] },
        { summaries: [ { 'employment-summary': { 'end-date': null,
            organization: { name: 'Brown University' } } } ] } ] };
  return Promise.resolve({ ok: true, status: 200, json: function(){ return Promise.resolve(body); } });
};
"

orcid_context <- function() {
  ctx <- builder_context()
  ctx$eval(orcid_stub)
  ins <- sframe_demo("first_survey", preview = FALSE)$instrument
  ins$meta$version <- "1.0.1"
  builder_open(ctx, ins, new_instrument = TRUE)
  ctx$call("openSettings", "meta")
  ctx
}

# Runs orcidFetch(i) and lets its promises settle before the next eval.
fetch_row <- function(ctx, i = 0) {
  ctx$eval(sprintf("var __done = null; orcidFetch(%d).then(function(v){ __done = v; });", i))
  ctx$get("__done")
}

test_that("Fetch fills the name and current employer from the ORCID record", {
  ctx <- orcid_context()
  ctx$eval("authRows = [{name: '', orcid: '0000-0002-1825-0097', affiliation: '', roles: []}];")
  expect_true(fetch_row(ctx))
  expect_identical(ctx$get("authRows[0].name"), "Josiah Carberry")
  expect_identical(ctx$get("authRows[0].affiliation"), "Brown University")
  expect_identical(ctx$get("__fetched"),
                   c("https://pub.orcid.org/v3.0/0000-0002-1825-0097/person",
                     "https://pub.orcid.org/v3.0/0000-0002-1825-0097/employments"))
  expect_match(builder_toasts(ctx)$msg, "Filled from ORCID: Josiah Carberry, Brown University",
               fixed = TRUE, all = FALSE)
})

test_that("Fetch keeps what the user typed", {
  ctx <- orcid_context()
  ctx$eval("authRows = [{name: 'J. Carberry', orcid: '0000-0002-1825-0097', affiliation: 'Brown', roles: []}];")
  fetch_row(ctx)
  expect_identical(ctx$get("authRows[0].name"), "J. Carberry")
  expect_identical(ctx$get("authRows[0].affiliation"), "Brown")
})

test_that("a wrong iD is named as it is typed, and ORCID is not asked", {
  ctx <- orcid_context()
  ctx$eval("authRows = [{name: '', orcid: '', affiliation: '', roles: []}];")
  expect_identical(ctx$call("authOrcidMsg", "0000-0002-18"), "")
  expect_match(ctx$call("authOrcidMsg", "0000-0002-1825-0098"), "not valid", fixed = TRUE)
  expect_identical(ctx$call("authOrcidMsg", "https://orcid.org/0000-0002-1825-0097"), "")
  ctx$eval("authRows[0].orcid = '0000-0002-1825-0098';")
  expect_false(fetch_row(ctx))
  expect_length(ctx$get("__fetched"), 0)
})

test_that("pasting a valid iD into a row with no name fetches once", {
  ctx <- orcid_context()
  ctx$eval("authRows = [{name: '', orcid: '', affiliation: '', roles: []}];")
  ctx$call("authOrcidInput", 0, "0000-0002-1825-0097")
  ctx$call("authOrcidInput", 0, "0000-0002-1825-0097")
  expect_length(ctx$get("__fetched"), 2)
  expect_identical(ctx$get("authRows[0].name"), "Josiah Carberry")
})

test_that("ticked roles survive Save settings, saving and reopening", {
  ctx <- orcid_context()
  ctx$eval("authRows = [{name: 'Josiah Carberry', orcid: '0000-0002-1825-0097', affiliation: 'Brown University', roles: []},
                        {name: 'Second Author', orcid: '', affiliation: '', roles: []}];")
  ctx$call("authRole", 0, "methodology", TRUE)
  ctx$call("authRole", 0, "conceptualization", TRUE)
  ctx$call("authRole", 0, "investigation", TRUE)
  ctx$call("authRole", 0, "investigation", FALSE)
  ctx$call("saveSettings")
  back <- read_sframe(builder_save(ctx))
  expect_true(validate_sframe(back)$valid)
  a <- back$meta$authors
  expect_identical(as.character(unlist(a[[1]]$credit_roles)), c("conceptualization", "methodology"))
  expect_identical(a[[2]], "Second Author")

  # Reopened, the roles are ticked again and saved unchanged.
  ctx2 <- builder_context()
  builder_open(ctx2, back)
  ctx2$call("openSettings", "meta")
  expect_identical(ctx2$get("authRows[0].roles"), c("conceptualization", "methodology"))
  ctx2$call("saveSettings")
  again <- read_sframe(builder_save(ctx2))
  expect_identical(sframe_content_hash(again), sframe_content_hash(back))
})

test_that("Fetch after a pasted iD has filled the name asks ORCID only once", {
  # A pasted iD fetches by itself. A press of Fetch afterwards fetched again
  # and showed a second message. It now says the row is already filled.
  ctx <- orcid_context()
  ctx$eval("authRows = [{name: '', orcid: '', affiliation: '', roles: []}];
            authOrcidInput(0, '0000-0002-1825-0097');")
  expect_identical(ctx$get("authRows[0].name"), "Josiah Carberry")
  expect_length(ctx$get("__fetched"), 2L)
  n_toasts <- nrow(builder_toasts(ctx))
  expect_true(fetch_row(ctx))
  expect_length(ctx$get("__fetched"), 2L)
  t <- builder_toasts(ctx)
  expect_identical(nrow(t), n_toasts + 1L)
  expect_match(t$msg[nrow(t)], "Already filled from ORCID: Josiah Carberry", fixed = TRUE)
  # A name the user changes is theirs, and Fetch reads the record again.
  ctx$eval("authRows[0].name = '';")
  fetch_row(ctx)
  expect_length(ctx$get("__fetched"), 4L)
})
