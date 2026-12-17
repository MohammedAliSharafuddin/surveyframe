# tests/testthat/test-builder-author-align-browser.R
#
# Survey settings, an author card: the ORCID iD box sat about 8 px lower than
# the Name box beside it, because the 44 px Fetch button set the row's height
# and the box was centred against it (owner, 2026-12-17). The Name box, the
# ORCID iD box and Fetch now share one top edge and one height, at a laptop
# width and on a phone, where the 2 fields stack.
#
# Skipped on CRAN and wherever chromote or Chrome is unavailable.

skip_on_cran()
skip_if_not_slow()
skip_if_not_installed("chromote")
chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome),
        "Chrome not available")

auth_boxes <- function(session) {
  ui2_js(session, "
    authRows = [{name: 'Josiah Carberry', orcid: '0000-0002-1825-0097',
                 affiliation: 'Brown University', roles: []}];
    openSettings('meta'); renderAuths(); 1")
  ui2_wait(session, "!!document.getElementById('auth-fetch-0') &&
    document.getElementById('auth-fetch-0').getBoundingClientRect().height > 0")
  ui2_js(session, "(function(){
    function r(id){var b=document.getElementById(id).getBoundingClientRect();
      return {top:b.top,bottom:b.bottom,height:b.height};}
    return {name:r('auth-name-0'),orcid:r('auth-orcid-0'),fetch:r('auth-fetch-0'),
            aff:r('auth-aff-0'),
            fetch_min:getComputedStyle(document.getElementById('auth-fetch-0')).minHeight};})()")
}

test_that("the Name box, the ORCID iD box and Fetch line up on a laptop", {
  session <- ui2_builder(sframe_demo("first_survey")$instrument, width = 1440, height = 900)
  on.exit(ui2_close(), add = TRUE)
  b <- auth_boxes(session)
  expect_lt(abs(b$name$top - b$orcid$top), 1)
  expect_lt(abs(b$orcid$top - b$fetch$top), 1)
  expect_lt(abs(b$name$height - b$orcid$height), 1)
  expect_lt(abs(b$orcid$height - b$fetch$height), 1)
  # Fetch keeps its 44 px target, and the affiliation box matches the others.
  expect_identical(b$fetch_min, "44px")
  expect_lt(abs(b$aff$height - b$name$height), 1)
})

test_that("on a phone the ORCID iD box and Fetch share a row and a height", {
  session <- ui2_builder(sframe_demo("first_survey")$instrument, width = 390, height = 844)
  on.exit(ui2_close(), add = TRUE)
  b <- auth_boxes(session)
  expect_lt(abs(b$orcid$top - b$fetch$top), 1)
  expect_lt(abs(b$orcid$height - b$fetch$height), 1)
  expect_identical(b$fetch_min, "44px")
  expect_lt(abs(b$name$height - b$orcid$height), 1)
})
