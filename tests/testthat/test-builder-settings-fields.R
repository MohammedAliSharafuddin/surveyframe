# tests/testthat/test-builder-settings-fields.R
#
# On Survey settings the author block (name, ORCID iD, affiliation, CRediT
# roles) and the objective inputs were plain boxes with none of the dialog's
# field styling, and on a phone an objective's text sat on 1 cut-off line.
# Each author is now a card of labelled fields (.field, .fl, .fc), and an
# objective's id and text sit in .fc boxes, the text in a box that wraps.

two_authors <- "authRows = [
  {name: 'Josiah Carberry', orcid: '0000-0002-1825-0097', affiliation: 'Brown University', roles: ['conceptualization']},
  {name: '', orcid: '', affiliation: '', roles: []}];"

test_that("each author is a card of labelled fields styled as the dialog's others", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  ctx$eval(two_authors)
  ctx$call("renderAuths")
  html <- ctx$get("document.getElementById('s-auths').innerHTML")
  expect_identical(lengths(regmatches(html, gregexpr('<div class="auth-row">', html, fixed = TRUE))), 2L)
  expect_match(html, '<div class="auth-head"><span class="fl">Author 1</span>', fixed = TRUE)
  # Name, ORCID iD and affiliation each have a visible label tied to its box.
  expect_match(html, '<div class="field"><label class="fl" for="auth-name-0">Name</label><div class="fc"><input type="text" id="auth-name-0" aria-label="Author 1 name" value="Josiah Carberry"',
               fixed = TRUE)
  expect_match(html, '<label class="fl" for="auth-orcid-0">ORCID iD <span class="fopt">optional</span></label><div class="fc auth-orcid"><input type="text" id="auth-orcid-0"',
               fixed = TRUE)
  expect_match(html, 'id="auth-fetch-0" aria-label="Fetch author 1 name from ORCID"', fixed = TRUE)
  expect_match(html, '<div class="field auth-aff"><label class="fl" for="auth-aff-0">Affiliation <span class="fopt">optional</span></label><div class="fc"><input type="text" id="auth-aff-0" aria-label="Author 1 affiliation, optional" value="Brown University"',
               fixed = TRUE)
  expect_match(html, 'aria-label="Remove author 2"', fixed = TRUE)
  expect_match(html, '<summary>Roles (CRediT): Conceptualization</summary>', fixed = TRUE)
  # No box in the block is left without the dialog's field styling.
  expect_false(grepl('<div class="frow" style="align-items:center', html, fixed = TRUE))
  boxes <- regmatches(html, gregexpr('<input type="text"[^>]*>', html))[[1]]
  expect_length(boxes, 6L)
  expect_identical(lengths(regmatches(html, gregexpr('<div class="fc[^"]*"><input type="text"', html))), 6L)
})

test_that("an objective's id and text sit in field boxes, the text in a box that wraps", {
  ctx <- builder_context()
  builder_open(ctx, sframe_demo("first_survey")$instrument)
  ctx$eval("studyObjs = [{id: 'O1', text: 'Describe the reasons students give for using AI tools in their coursework.'}];")
  ctx$call("renderStudyObjs")
  html <- ctx$get("document.getElementById('s-objs').innerHTML")
  expect_match(html, '<div class="obj-row"><div class="fc obj-id"><input type="text" aria-label="Objective 1 id" value="O1"',
               fixed = TRUE)
  expect_match(html, '<div class="fc obj-text"><textarea rows="2" aria-label="Objective 1 text"', fixed = TRUE)
  expect_match(html, '>Describe the reasons students give for using AI tools in their coursework.</textarea></div>',
               fixed = TRUE)
  # The text stays 1 line of text: a line break typed or pasted becomes a
  # space as it is stored.
  oninput <- regmatches(html, regexpr('oninput="studyObjs\\[0\\]\\.text=[^"]*"', html))
  expect_length(oninput, 1L)
  body <- sub('^oninput="', "", sub('"$', "", oninput))
  ctx$assign("__oninput", body)
  ctx$eval("(new Function(__oninput)).call({ value: 'First part\\n  second part' });")
  expect_identical(ctx$get("studyObjs[0].text"), "First part second part")
  expect_match(html, "onkeydown=\"if(event.key==='Enter')event.preventDefault()\"", fixed = TRUE)
})

test_that("the author and objective rules sit in the dialog's style, and a phone stacks them", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, ".auth-grid{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:8px;align-items:start}",
               fixed = TRUE)
  expect_match(src, ".auth-row{display:flex;flex-direction:column;gap:8px;margin:0 0 10px;padding:10px 12px;",
               fixed = TRUE)
  expect_match(src, ".obj-row .fc textarea{min-height:0;overflow-wrap:anywhere}", fixed = TRUE)
  narrow <- studio_css_media_block(src, "@media (max-width:760px){")
  for (scope in c("html:not([data-size])", 'html[data-size="phone"]')) {
    rules <- if (startsWith(scope, "html:not")) narrow else src
    expect_match(rules, paste0(scope, " .obj-row>.obj-id{grid-column:1/-1}"), fixed = TRUE)
    expect_match(rules, paste0(scope, " .auth-grid{grid-template-columns:minmax(0,1fr)}"), fixed = TRUE)
    expect_match(rules, paste0(scope, " .auth-roles .chk-grid{grid-template-columns:minmax(0,1fr)}"), fixed = TRUE)
  }
  # The id box of a new objective takes the focus, as before.
  expect_match(src, "ins=box?box.querySelectorAll('.obj-id input'):[];\n  if(ins.length)ins[ins.length-1].focus();",
               fixed = TRUE)
})
