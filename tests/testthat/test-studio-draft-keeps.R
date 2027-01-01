# tests/testthat/test-studio-draft-keeps.R
#
# Work is not lost between Design, References and a refresh. A draft's edits
# go to Studio by themselves, Save settings with a title alone opens the
# questionnaire in Studio, a source added before the first question stays, and
# unsaved work from the last visit opens again in Design.

draft_text <- function(title = "Title alone", items = "[]", refs = NULL) {
  ctx <- builder_context()
  ctx$eval(sprintf("S.meta.title='%s';S.items=%s;", title, items))
  if (!is.null(refs)) ctx$eval(sprintf("S.references=%s;", refs))
  paste(readLines(builder_save(ctx), warn = FALSE), collapse = "\n")
}
one_question <- "[{id:'q1',label:'A question',type:'text',required:false,reverse:false}]"
bib <- "@article{likert_1932, author={Likert, R.}, title={A technique}, year={1932}, journal={Archives of Psychology}}"
ref_keys <- function(ins) vapply(ins$references %||% list(), function(r) r$id, "")

test_that("a draft with a title alone opens in Studio, with no message and no file", {
  skip_if_not_installed("shiny")
  dir <- studio_save_server({
    session$setInputs(builder_draft = draft_text())
    expect_identical(srv$rv$instrument$meta$title, "Title alone")
    expect_identical(srv$studio_save_label(), "Saved in this session")
    last <- utils::tail(sent("surveyframe-design-saved"), 1)[[1]]$message
    expect_true(last$ok)
    expect_true(last$auto)
    expect_identical(last$message, "")
  })
  expect_length(list.files(dir, "[.]sframe$"), 0)
})

test_that("a draft edit after a save to file says the file is behind", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(builder_sframe = draft_text(items = one_question))
    expect_identical(srv$studio_save_label(), "Saved to file")
    session$setInputs(builder_draft = draft_text("New title", one_question))
    expect_identical(srv$rv$instrument$meta$title, "New title")
    expect_identical(srv$studio_save_label(), "Changes not in the file")
  })
})

test_that("a fixed plan takes no draft", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(builder_sframe = draft_text(items = one_question))
    srv$rv$locked <- TRUE
    session$flushReact()
    expect_true(utils::tail(sent("surveyframe-plan-state"), 1)[[1]]$message$fixed)
    session$setInputs(builder_draft = draft_text("Slipped in", one_question))
    expect_identical(srv$rv$instrument$meta$title, "Title alone")
    expect_false(utils::tail(sent("surveyframe-design-saved"), 1)[[1]]$message$ok)
  })
})

test_that("a draft Studio cannot read stays in Design, and Design says why", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(builder_draft = "{ not json")
    expect_null(srv$rv$instrument)
    expect_match(as.character(output$design_status$html), "not yet in Studio", fixed = TRUE)
    session$setInputs(builder_draft = draft_text())
    expect_false(grepl("not yet in Studio", as.character(output$design_status$html), fixed = TRUE))
  })
})

test_that("a source added before the first question reaches the questionnaire and Design", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(builder_draft = draft_text())
    session$setInputs(refs_bibtex = bib, refs_cited_by = "instrument", refs_add_btn = 1)
    expect_identical(ref_keys(srv$rv$instrument), "likert_1932")
    msg <- utils::tail(sent("surveyframe-design-sframe"), 1)[[1]]$message
    # Sent as references alone, so a question being typed is left as it is.
    expect_true(msg$from_builder)
    expect_match(msg$text, "likert_1932", fixed = TRUE)
  })
})

test_that("the content Studio composes again is not sent back over Design", {
  skip_if_not_installed("shiny")
  studio_save_server({
    session$setInputs(builder_draft = draft_text(items = one_question))
    session$setInputs(builder_draft = draft_text("Second", one_question))
    back <- Filter(function(m) !is.null(m$message$text), sent("surveyframe-design-sframe"))
    expect_true(all(vapply(back, function(m) isTRUE(m$message$from_builder), logical(1))))
  })
})

studio_builder <- function() {
  ctx <- builder_context()
  ctx$eval("STUDIO_HOST=true;STUDIO_TAB=false;var posted=[];STUDIO_WIN={closed:false,postMessage:function(m){posted.push(m);}};
    var location={origin:'x'};sframeHash=async function(p){return window.sha256pure(sframeCanonStr(p));};studioReady=true;")
  ctx
}

test_that("references from Studio reach the undo steps too", {
  ctx <- studio_builder()
  ctx$eval("snap();S.meta.title='Second';studioTakeRefs([{id:'likert_1932',title:'A technique'}]);undo();")
  expect_identical(ctx$get("S.references[0].id"), "likert_1932")
  ctx$eval("redo();")
  expect_identical(ctx$get("S.references[0].id"), "likert_1932")
  expect_identical(ctx$get("S.meta.title"), "Second")
})

test_that("the builder sends a draft, waits on a fixed plan, and keeps a later edit unsaved", {
  ctx <- studio_builder()
  sent_n <- function() ctx$get("posted.filter(function(m){return m.type==='sframe';}).length")
  ctx$eval("S.meta.title='A';setDirty();")
  ctx$eval("studioDraftSave()", await = TRUE)
  expect_equal(sent_n(), 1)
  expect_true(ctx$get("posted.filter(function(m){return m.type==='sframe';})[0].auto"))
  ctx$eval("studioFixed=true;setDirty();")
  ctx$eval("studioDraftSave()", await = TRUE)
  expect_equal(sent_n(), 1)
  expect_true(ctx$get("editSeq!==studioSentSeq"))
})

test_that("unsaved work of the same questionnaire opens by itself, another one's stays an offer", {
  ctx <- studio_builder()
  ctx$eval("window._as=JSON.parse(S_BLANK);window._as.meta.title='Mine';")
  expect_false(ctx$get("recAutoOpen(JSON.stringify({meta:{title:'Another'}}))"))
  expect_true(ctx$get("recAutoOpen(JSON.stringify({meta:{title:'Mine'}}))"))
  expect_identical(ctx$get("S.meta.title"), "Mine")
  expect_true(ctx$get("dirty"))
  expect_true(ctx$get("recOpened"))
})

test_that("a reference's key changes with every citation of it", {
  f <- sframe_rename_citations
  expect_identical(f("As [@a_1; see @a_1, p. 3] and [@a_12; -@a_1.] but me@a_1.com [@a_1.b]", "a_1", "z_9"),
                   "As [@z_9; see @z_9, p. 3] and [@a_12; -@z_9.] but me@a_1.com [@a_1.b]")
  expect_identical(f("[@x.y+z]", "x.y+z", "k"), "[@k]")
  ins <- sframe_instrument("Keys", components = list(sframe_item("q1", "A question", type = "text")),
    study = list(problem = "Shown before [@likert_1932]."))
  ins <- sframe_add_references(ins, read_bibtex(text = bib))
  out <- sframe_rename_reference(ins, "likert_1932", "likert")
  expect_identical(ref_keys(out), "likert")
  expect_identical(out$study$problem, "Shown before [@likert].")
  expect_error(sframe_rename_reference(ins, "likert_1932", "two words"), "not valid")
  two <- sframe_add_references(ins, sframe_reference("other", "Another work", author = "B, C.", year = 2000))
  expect_error(sframe_rename_reference(two, "likert_1932", "other"), "already here")
})

test_that("Edit a reference changes the key, the study and the places, and Undo puts them back", {
  skip_if_not_installed("shiny")
  old_store <- options(surveyframe.interp_store_dir = tempfile("interp-"))
  on.exit(options(old_store), add = TRUE)
  studio_save_server({
    ins <- sframe_instrument("Keys", components = list(sframe_item("q1", "A question", type = "text")),
      study = list(problem = "Shown before [@likert_1932]."))
    ins <- sframe_add_references(ins, read_bibtex(text = bib))
    session$setInputs(builder_sframe = studio_save_builder_text(ins), design_dirty = FALSE)
    session$setInputs(refs_edit_id = "likert_1932", refs_edit_key = "likert", refs_edit_cited_by = "item:q1", refs_edit_btn = 1)
    expect_identical(ref_keys(srv$rv$instrument), "likert")
    expect_identical(srv$rv$instrument$study$problem, "Shown before [@likert].")
    expect_identical(as.character(srv$rv$instrument$references[[1]]$cited_by), "item:q1")
    session$setInputs(refs_edit_undo = 1)
    expect_identical(ref_keys(srv$rv$instrument), "likert_1932")
    expect_identical(srv$rv$instrument$study$problem, "Shown before [@likert_1932].")
  })
})
