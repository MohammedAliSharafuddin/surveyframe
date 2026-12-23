# tests/testthat/test-studio-design-names-browser.R
#
# Every SurveyBuilder control has an accessible name, so a screen reader and
# browser automation can find it by what it is. The check reads Chrome's own
# accessibility tree of the builder inside a fresh SurveyStudio Design screen,
# frame and all, with the Survey settings dialog open, then with the Add
# question menu and the question editor open. The controls in those 3 places
# also carry a stable id or data-testid. The question editor's free-text
# fields update the preview as they are typed in. Driven in a real Chrome
# against the build under test.

# The interactive nodes of the builder frame's accessibility tree, as a data
# frame of role and name. Ignored nodes (hidden, or outside an open modal
# dialog) are left out, as a screen reader leaves them out.
names_builder_ax <- function(b) {
  tree <- b$Page$getFrameTree()$frameTree
  frames <- tree$childFrames
  builder <- Filter(function(f) grepl("survey_builder\\.html", f$frame$url), frames)
  testthat::expect_length(builder, 1L)
  nodes <- b$Accessibility$getFullAXTree(frameId = builder[[1]]$frame$id)$nodes
  roles <- c("button", "textbox", "combobox", "checkbox", "radio", "menuitem",
             "listbox", "spinbutton", "slider", "tab", "searchbox", "switch")
  rows <- lapply(nodes, function(n) {
    role <- if (is.null(n$role$value)) "" else n$role$value
    if (isTRUE(n$ignored) || !role %in% roles) return(NULL)
    name <- if (is.null(n$name$value)) "" else trimws(n$name$value)
    data.frame(role = role, name = name, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

names_frame_js <- function(b, code) {
  ui2_js(b, paste0("(function(){var w=document.getElementById('design_frame').contentWindow,",
                   "d=w.document;", code, "})()"), await = TRUE)
}

test_that("a fresh Studio session names every Design control", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  skip_if_not_installed("httpuv")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
  on.exit(ui1_close(), add = TRUE)

  b <- ui1_studio("none", "design")
  expect_identical(ui2_js(b, "document.getElementById('design_frame').title"),
                   "SurveyBuilder: questionnaire editor")
  expect_true(ui2_wait(b, paste0(
    "document.getElementById('design_frame').contentWindow.S &&",
    "document.getElementById('design_frame').contentDocument.getElementById('settingsBtn')"), 30))

  # Survey settings, with 1 author row.
  names_frame_js(b, "w.openSettings('meta');w.authAdd();return 1;")
  expect_true(ui2_wait(b, paste0(
    "document.getElementById('design_frame').contentDocument",
    ".getElementById('auth-name-0')"), 5))
  ax <- names_builder_ax(b)
  expect_gt(nrow(ax), 10L)
  expect_identical(ax[!nzchar(ax$name), , drop = FALSE],
                   data.frame(role = character(), name = character(),
                              row.names = integer(), stringsAsFactors = FALSE))
  for (nm in c("Survey title *", "Version", "Language", "Author 1 name",
               "Author 1 ORCID iD, optional", "Author 1 affiliation, optional",
               "Description", "Save settings", "Cancel")) {
    expect_true(nm %in% ax$name, info = nm)
  }

  # The Add question menu and the editor of a new single-choice question.
  names_frame_js(b, paste0(
    "w.closeModal('m-settings');w.qAdd('single_choice');",
    "w.selItem(w.S.items[0].id);w.toggleFabMenu();return 1;"))
  expect_true(ui2_wait(b, paste0(
    "document.getElementById('design_frame').contentDocument",
    ".getElementById('fi-id')"), 5))
  ax <- names_builder_ax(b)
  expect_identical(ax$name[!nzchar(ax$name)], character())
  qid <- names_frame_js(b, "return w.S.items[0].id;")
  for (nm in c("Likert scale", "Single choice", "Section break", "Branching rule",
               "Question ID *", "Question text *", "Response type",
               "Answer options", "Answer option labels",
               paste("Move", qid, "up"), paste("Delete", qid))) {
    expect_true(nm %in% ax$name, info = nm)
  }

  # A stable id or data-testid on every control in the 3 places, and an
  # accessible name on every control anywhere in the builder, shown or not.
  missing <- names_frame_js(b, paste0(
    "function nm(e){var l=e.getAttribute('aria-label');if(l&&l.trim())return l;",
    "var lb=e.getAttribute('aria-labelledby');if(lb)return lb.split(/\\s+/).map(function(i){",
    "var x=d.getElementById(i);return x?x.textContent.trim():'';}).join(' ').trim()||lb;",
    "if(e.labels&&e.labels.length)return e.labels[0].textContent.trim();",
    "if(e.tagName==='BUTTON')return e.textContent.trim()||e.title;return e.title||'';}",
    "var c=Array.prototype.slice.call(d.querySelectorAll('input,select,textarea,button'))",
    ".filter(function(e){return e.type!=='hidden';});",
    "var noName=c.filter(function(e){return !nm(e);}).map(function(e){return e.outerHTML.slice(0,80);});",
    "var scope=Array.prototype.slice.call(d.querySelectorAll(",
    "'#m-settings input,#m-settings select,#m-settings textarea,#m-settings button,",
    "#fabMenu button,#cfgMenu button,#inspBody input,#inspBody select,#inspBody textarea,#inspBody button,",
    "#itemList button,#fabMoreBtn,#settingsBtn'));",
    "var noId=scope.filter(function(e){return !e.id&&!e.getAttribute('data-testid');})",
    ".map(function(e){return e.outerHTML.slice(0,80);});",
    "return {noName:noName,noId:noId};"))
  expect_identical(unlist(missing$noName), NULL)
  expect_identical(unlist(missing$noId), NULL)
})

test_that("the question text updates the preview as it is typed, 1 undo step a pause", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("chromote")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
  on.exit(ui2_close(), add = TRUE)

  s <- ui2_builder(sframe_demo("likert_scale")$instrument)
  expect_true(ui2_wait(s, "S.items.length > 0", 10))
  ui2_js(s, "selItem(S.items[0].id); 1")
  expect_true(ui2_wait(s, "!!document.getElementById('fi-lbl')", 5))
  before <- ui2_js(s, "hist.length")
  ui2_type(s, "fi-lbl", " typed live")
  # No blur: the text reaches the questionnaire after the pause.
  expect_true(ui2_wait(s, "/typed live$/.test(S.items[0].label)", 5))
  expect_identical(ui2_js(s, "document.activeElement.id"), "fi-lbl")
  expect_identical(ui2_js(s, "hist.length") - before, 1L)
  # The blur after it finds the text applied and adds no second step.
  ui2_js(s, "document.getElementById('fi-lbl').blur(); 1")
  expect_identical(ui2_js(s, "hist.length") - before, 1L)
})

# The editor in a tab of its own, opened from Studio's Design head. Browser
# automation reads a frame as 1 empty element, so this is the route that
# lists the fields by name inside a Studio session. A save there reaches
# Studio, and closing the tab brings the Design frame back with it.
test_that("the editor opens in its own tab, saves to Studio and comes back", {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  skip_if_not_installed("httpuv")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
  on.exit(ui1_close(), add = TRUE)

  b <- ui1_studio("instrument:likert_scale", "design")
  expect_true(ui2_wait(b, paste0(
    "document.getElementById('design_frame').contentWindow.S &&",
    "document.getElementById('design_frame').contentWindow.S.items.length > 0"), 30))
  expect_false(ui2_js(b, "$('#design_newtab').prop('disabled')"))
  # A click with a user gesture, as a person's, so the browser allows the tab.
  # Only the tab this click opens: a tab another test left open has the same address.
  before <- vapply(b$parent$Target$getTargets()$targetInfos, function(t) t$targetId, "")
  b$Runtime$evaluate("document.getElementById('design_newtab').click()", userGesture = TRUE)
  expect_true(ui2_wait(b, "!document.getElementById('design_tab_note').hidden", 10))
  expect_false(ui2_js(b, "$('#design_frame').is(':visible')"))

  tab_target <- NULL
  for (i in 1:40) {
    targets <- b$parent$Target$getTargets()$targetInfos
    hit <- Filter(function(t) identical(t$type, "page") &&
                    grepl("window=tab", t$url, fixed = TRUE) &&
                    !(t$targetId %in% before), targets)
    if (length(hit)) { tab_target <- hit[[1]]$targetId; break }
    Sys.sleep(0.25)
  }
  expect_false(is.null(tab_target))
  tab <- chromote::ChromoteSession$new(parent = b$parent, targetId = tab_target)
  on.exit(try(tab$close(), silent = TRUE), add = TRUE)
  expect_true(ui2_wait(tab, "typeof STUDIO_TAB !== 'undefined' && STUDIO_TAB && S.items.length > 0", 20))
  expect_identical(ui2_js(tab, "document.title"),
                   "SurveyBuilder: questionnaire editor (SurveyStudio)")

  # A tool that reads the tooltip finds the button by its visible words, so
  # each tooltip starts with them.
  starts <- "(function(ids){return ids.filter(function(id){var e=document.getElementById(id);return !e||e.title.indexOf(e.textContent.trim())!==0;});})"
  expect_identical(unlist(ui2_js(tab, paste0(starts, "(['studioBackBtn','saveBtn'])"))), NULL)
  expect_identical(unlist(ui2_js(b, paste0(starts, "(['design_newtab','design_save'])"))), NULL)

  # The tab is a page of its own, so its accessibility tree holds the fields
  # with no frame between.
  ui2_js(tab, "openSettings('meta'); 1")
  nodes <- tab$Accessibility$getFullAXTree()$nodes
  named <- vapply(nodes, function(n) if (is.null(n$name$value)) "" else n$name$value, "")
  for (nm in c("Survey title *", "Version", "Language", "Save settings")) {
    expect_true(nm %in% named, info = nm)
  }

  # A change saved in the tab is the questionnaire Studio has open.
  ui2_js(tab, paste0("document.getElementById('s-title').value = 'Saved from the tab';",
                     "saveSettings(); 1"))
  ui2_js(tab, "saveSframe(); 1")
  expect_true(ui2_wait(b, "studioDesignText && studioDesignText.indexOf('Saved from the tab') > 0", 20))
  expect_true(ui2_wait(tab, "!dirty", 10))

  # Closing it brings the frame back, holding the saved questionnaire.
  ui2_js(b, "document.getElementById('design_tab_back').click(); 1")
  expect_true(ui2_wait(b, "$('#design_frame').is(':visible')", 10))
  expect_true(ui2_js(b, "document.getElementById('design_tab_note').hidden"))
  expect_true(ui2_wait(b, paste0(
    "document.getElementById('design_frame').contentWindow.S.meta.title === 'Saved from the tab'"), 10))
})
