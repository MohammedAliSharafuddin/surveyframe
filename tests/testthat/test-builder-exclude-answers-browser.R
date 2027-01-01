# tests/testthat/test-builder-exclude-answers-browser.R
#
# Plan's data quality question sets the answers that leave a person out, such
# as No to a screening question, and R applies them.
#
# Skipped on CRAN and wherever chromote or Chrome is unavailable.

skip_on_cran()
skip_if_not_slow()
skip_if_not_installed("chromote")
chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome),
        "Chrome not available")

ea_open <- function() {
  s <- ui2_builder(sframe_demo("two_group")$instrument)
  expect_true(ui2_wait(s, "typeof openRQModal==='function' && S.items.length>0", 10))
  s
}
ea_new <- function(s) ui2_js(s, "openRQModal();document.getElementById('rq-q').value='Who is left out?';var m=document.getElementById('rq-test');m.value='quality';m.dispatchEvent(new Event('change',{bubbles:true}));var o=document.getElementById('rq-obj');if(o&&o.options.length>1)o.selectedIndex=o.options.length-1;1")
ea_last <- function(s) ui2_js(s, "JSON.stringify(S.analysis_plan[S.analysis_plan.length-1].options)")

test_that("an answer ticked in Plan leaves its respondents out in R", {
  s <- ea_open(); ea_new(s)
  expect_true(ui2_js(s, "[].some.call(document.getElementById('rq-ans-add').options,function(o){return o.value==='format'})"))
  # The tick boxes stay beside their labels.
  expect_lt(ui2_js(s, "document.querySelector('#rqOptFields .chk input').offsetWidth"), 30)
  # A number question has no answers to tick, so it is not offered.
  expect_false(ui2_js(s, "[].some.call(document.getElementById('rq-ans-add').options,function(o){return o.value==='sessions_attended'})"))
  ui2_js(s, "rqAnsAdd('format');1")
  n <- ui2_js(s, "S.analysis_plan.length")
  ui2_js(s, "saveRQ();1")
  expect_identical(ui2_js(s, "S.analysis_plan.length"), n)
  expect_match(ui2_js(s, "document.getElementById('toastR').textContent"), "Tick the answers that exclude")
  code <- ui2_js(s, "var b=document.querySelector('#rqAnsBox input[type=checkbox]');b.click();b.value")
  ui2_js(s, "saveRQ();1")
  expect_identical(ui2_js(s, "S.analysis_plan.length"), n + 1L)
  opts <- jsonlite::fromJSON(ea_last(s), simplifyVector = FALSE)
  expect_identical(unlist(opts$exclude_answers), c(format = code))
  d <- sframe_demo("two_group")
  qr <- sframe_quality_results(d$responses, d$instrument, exclude_answers = opts$exclude_answers)
  expect_identical(length(unique(qr$exclusions$row)), sum(d$responses$format == code))
  expect_gt(nrow(qr$exclusions), 0L)
})

test_that("a rule from R is shown, kept as it was and removed on request", {
  s <- ea_open()
  ui2_js(s, "S.analysis_plan.push({id:'RQ9',research_question:'Quality',family:'data_quality',method:'quality',test:'quality',roles:{},options:{exclude_answers:{format:asArr(rqAnsSet('format').values)[1],sessions_attended:'0'}}});1")
  before <- ea_last(s)
  ui2_js(s, "openRQModal('RQ9');1")
  expect_identical(ui2_js(s, "document.querySelectorAll('#rqAnsBox input:checked').length"), 1L)
  expect_match(ui2_js(s, "document.getElementById('rqAnsBox').textContent"), "Answers: 0", fixed = TRUE)
  ui2_js(s, "var o=document.getElementById('rq-obj');if(o&&o.options.length>1&&!o.value)o.selectedIndex=o.options.length-1;saveRQ();1")
  expect_identical(ea_last(s), before)
  ui2_js(s, "renameItemRefs('format','mode');1")
  expect_match(ea_last(s), "\"exclude_answers\":{\"mode\":", fixed = TRUE)
  ui2_js(s, "openRQModal('RQ9');rqAnsDrop(0);rqAnsDrop(0);var o=document.getElementById('rq-obj');if(o&&o.options.length>1&&!o.value)o.selectedIndex=o.options.length-1;saveRQ();1")
  expect_no_match(ea_last(s), "exclude_answers", fixed = TRUE)
})
