# tests/testthat/test-studio-builder-fixes-browser.R
#
# Fixes to SurveyStudio and SurveyBuilder, checked in a real Chrome against
# the build under test: the blank CSV on Responses, Quality's wording, the
# Responses error that stays, and the builder's targets, Tab stops, hidden
# field, ORD badge and suggestions.

skip_if_not_slow()
skip_on_cran()
skip_if_not_installed("chromote")
skip_if_not_installed("callr")
skip_if_not_installed("httpuv")

test_that("The blank CSV on Responses holds the open instrument's columns", {
  b <- ui1_studio("two_group", width = 1280, height = 900)
  expect_true(ui1_screen(b, "responses"))
  expect_true(ui2_wait(b, "!!document.getElementById('download_sample_csv') && document.getElementById('download_sample_csv').getAttribute('href').indexOf('download') >= 0", 20))
  expect_match(ui1_text(b, "download_sample_csv"), "blank CSV for this questionnaire")
  head <- ui2_js(b, "fetch(document.getElementById('download_sample_csv').href).then(function(r){ return r.text(); })",
                 await = TRUE)
  first <- strsplit(head, "\r?\n")[[1]][1]
  want <- sframe_response_template_columns(sframe_demo("two_group", preview = FALSE)$instrument)
  expect_identical(first, paste0('"', want, '"', collapse = ","))
  expect_false(grepl("information_channels", head, fixed = TRUE))
})

test_that("Quality never prints NA%, words no duplicates, and leads with its chart", {
  b <- ui1_studio("two_group", width = 1280, height = 900)
  expect_true(ui1_screen(b, "quality"))
  expect_true(ui2_wait(b, "$('#screen-quality').text().indexOf('Duplicates and missingness') >= 0", 30))
  q <- ui2_js(b, "document.getElementById('screen-quality').innerText")
  expect_false(grepl("NA%", q, fixed = TRUE))
  # No duplicates is said in words, never as "0 rows repeat".
  expect_false(grepl("(^|\n)0 (rows?|submissions?) repeats?", q))
  expect_match(q, paste0("No respondent ID appears on more than one row\\.|",
                         "(1 row repeats|[1-9][0-9]* rows repeat) the respondent ID of an earlier row\\."))
  expect_match(q, paste0("No submission repeats an earlier one's answers\\.|",
                         "(1 submission repeats|[1-9][0-9]* submissions repeat) the answers of an earlier one"))
  # the chart comes before the tables in the screen's order
  expect_true(ui2_js(b, "(function(){ var c = document.getElementById('studio_quality_chart_box'), t = document.getElementById('quality_output'); return !!(c.compareDocumentPosition(t) & Node.DOCUMENT_POSITION_FOLLOWING); })()"))
})

test_that("Quality names scales by label, says which were not checked, and hides an empty chart", {
  # Found on the retaken sem_pls screenshot: its 3-item scales read "0" and
  # "0.0%" under their ids, below an empty 260 pixel chart.
  b <- ui1_studio("sem_pls", width = 1280, height = 900)
  expect_true(ui1_screen(b, "quality"))
  expect_true(ui2_wait(b, "$('#screen-quality').text().indexOf('Straight-lining by scale') >= 0", 30))
  q <- ui2_js(b, "document.getElementById('screen-quality').innerText")
  expect_match(q, "Content quality", fixed = TRUE)
  expect_false(grepl("content_quality", q, fixed = TRUE))
  expect_match(q, "Not checked: 3 items, 4 needed", fixed = TRUE)
  expect_true(ui2_wait(b, "(function(){ var c = document.getElementById('studio_quality_chart'); return !c || c.offsetHeight <= 30; })()", 20))
  # A chart with something to draw keeps its height
  b2 <- ui1_studio("two_group", width = 1280, height = 900)
  expect_true(ui1_screen(b2, "quality"))
  expect_true(ui2_wait(b2, "document.getElementById('studio_missing_chart').offsetHeight >= 200 || document.getElementById('studio_quality_chart').offsetHeight >= 200", 30))
})

test_that("A response file with the wrong columns leaves its reason on Responses", {
  b <- ui1_studio("two_group", width = 1280, height = 900)
  expect_true(ui1_screen(b, "responses"))
  f <- tempfile(fileext = ".csv")
  on.exit(unlink(f))
  writeLines(c("x,y", "1,2"), f)
  doc <- b$DOM$getDocument()
  node <- b$DOM$querySelector(doc$root$nodeId, "#resp_file")
  b$DOM$setFileInputFiles(files = list(normalizePath(f)), nodeId = node$nodeId)
  expect_true(ui2_wait(b, "$('#resp_file_progress').text().indexOf('complete') >= 0 || $('#resp_file_progress .progress-bar').width() > 0", 20))
  Sys.sleep(1)
  ui2_js(b, "document.getElementById('load_responses_btn').click(); true")
  expect_true(ui2_wait(b, "!!document.getElementById('responses_error_card')", 20))
  Sys.sleep(8)  # past a notification's life
  expect_match(ui1_text(b, "responses_error_card"), "undeclared columns")
  # The advice names the tick box, and the reason sits next to the button.
  expect_match(ui1_text(b, "responses_error_card"), "untick the strict column check", fixed = TRUE)
  expect_no_match(ui1_text(b, "responses_error_card"), "meta_cols", fixed = TRUE)
  expect_lt(ui2_js(b, "document.getElementById('responses_error_card').getBoundingClientRect().top - document.getElementById('load_responses_btn').getBoundingClientRect().bottom"), 120)
})

test_that("A refused file leaves the open questionnaire's badge alone", {
  b <- ui1_studio("two_group", width = 1280, height = 900)
  expect_true(ui1_screen(b, "open"))
  before <- ui1_text(b, "open_status")
  doc <- b$DOM$getDocument()
  node <- b$DOM$querySelector(doc$root$nodeId, "#instr_file")
  bad <- system.file("extdata", "demos", "verification_tampered.sframe", package = "surveyframe")
  b$DOM$setFileInputFiles(files = list(normalizePath(bad)), nodeId = node$nodeId)
  expect_true(ui2_wait(b, "!!document.getElementById('open_refused_card')", 30))
  expect_match(ui1_text(b, "open_refused_card"), "Integrity check failed", fixed = TRUE)
  expect_match(ui1_text(b, "open_refused_card"), "is still open", fixed = TRUE)
  expect_identical(ui1_text(b, "open_status"), before)
})

test_that("The Version box on Open Questionnaire breaks no word", {
  b <- ui1_studio("two_group", width = 1280, height = 900)
  expect_true(ui1_screen(b, "open"))
  expect_true(ui2_wait(b, "!!document.getElementById('open_version')", 20))
  fits <- "(function(){var e=document.getElementById('open_version'),s=document.createElement('span');s.style.whiteSpace='nowrap';var ok=true,t=e.textContent;t.trim().split(/[ ]+/).forEach(function(w){s.textContent=w;e.appendChild(s);if(s.offsetWidth>e.clientWidth)ok=false;});s.remove();return ok;})()"
  expect_true(ui2_js(b, fits))
  # A wide font, as some systems use for the page.
  ui2_js(b, "var s=document.createElement('style');s.id='wide_font';s.textContent='body,body *:not(i){font-family:\"DejaVu Sans\" !important}';document.head.appendChild(s);true")
  on.exit(ui2_js(b, "document.getElementById('wide_font').remove();true"), add = TRUE)
  expect_true(ui2_js(b, fits))
})

test_that("A response file without a question's column is refused, or loads with a note", {
  b <- ui1_studio("likert_scale", width = 1280, height = 900)
  expect_true(ui1_screen(b, "responses"))
  x <- utils::read.csv(system.file("extdata", "demos", "likert_scale_responses.csv", package = "surveyframe"),
                       colClasses = "character", check.names = FALSE)
  f <- tempfile(fileext = ".csv")
  on.exit(unlink(f))
  utils::write.csv(x[setdiff(names(x), "org_2")], f, row.names = FALSE, na = "")
  doc <- b$DOM$getDocument()
  node <- b$DOM$querySelector(doc$root$nodeId, "#resp_file")
  b$DOM$setFileInputFiles(files = list(normalizePath(f)), nodeId = node$nodeId)
  expect_true(ui2_wait(b, "$('#resp_file_progress').text().indexOf('complete') >= 0 || $('#resp_file_progress .progress-bar').width() > 0", 20))
  Sys.sleep(1)
  ui2_js(b, "document.getElementById('load_responses_btn').click(); true")
  expect_true(ui2_wait(b, "!!document.getElementById('responses_error_card')", 20))
  expect_match(ui1_text(b, "responses_error_card"), "org_2", fixed = TRUE)
  ui2_js(b, "document.getElementById('resp_strict').click(); true")
  Sys.sleep(1)
  ui2_js(b, "document.getElementById('load_responses_btn').click(); true")
  expect_true(ui2_wait(b, "!!document.getElementById('responses_absent_card')", 30))
  expect_match(ui1_text(b, "responses_absent_card"), "org_2", fixed = TRUE)
})

ui1_close()

# -- SurveyBuilder ----------------------------------------------------------

rb_instrument <- function() {
  sframe_instrument("Review 043 builder", components = list(
    sframe_choice_set("agree", 1:5, c("Strongly disagree", "Disagree", "Neutral",
                                       "Agree", "Strongly agree")),
    sframe_choice_set("grp3", 1:3, c("A", "B", "C")),
    sframe_choice_set("lvl", 1:3, c("Low", "Medium", "High"), ordered = TRUE),
    sframe_item("sat", "Satisfied", "likert", choice_set = "agree"),
    sframe_item("age", "Age", type = "numeric"),
    sframe_item("grp", "Group", "single_choice", choice_set = "grp3"),
    sframe_item("level", "Level", "single_choice", choice_set = "lvl"),
    sframe_item("why", "Why?", type = "text")))
}

test_that("The builder's buttons are at least 44 px tall", {
  s <- ui2_builder(rb_instrument(), width = 1400, height = 900)
  expect_true(ui2_wait(s, "document.querySelectorAll('#itemList .ic').length > 2", 20))
  small <- ui2_js(s, "(function(){ var out = []; document.querySelectorAll('.topbar .btn, .m-btn, #undoBtn, #redoBtn, .sidebar .btn, #itemList .ib').forEach(function(e){ var r = e.getBoundingClientRect(); if (r.width > 0 && r.height < 43.5) out.push((e.id || e.className) + ':' + Math.round(r.height)); }); return out.join(', '); })()")
  expect_identical(small, "")
})

test_that("A question row is 1 Tab stop, with arrows into its buttons", {
  s <- ui2_builder(rb_instrument(), width = 1280, height = 900)
  expect_true(ui2_wait(s, "document.querySelectorAll('#itemList .ic').length > 2", 20))
  expect_identical(ui2_js(s, "document.querySelectorAll('#itemList .ic .ib:not([tabindex=\"-1\"])').length"), 0L)
  id <- ui2_js(s, "document.querySelectorAll('#itemList .ic')[1].getAttribute('data-id')")
  row <- sprintf("#itemList .ic[data-id='%s']", id)
  ui2_js(s, sprintf("document.querySelector(\"%s\").focus(); 1", row))
  ui2_key(s, "", "ArrowRight")
  expect_identical(ui2_js(s, "document.activeElement.getAttribute('aria-label')"), paste("Move", id, "up"))
  ui2_key(s, "", "ArrowRight")
  expect_identical(ui2_js(s, "document.activeElement.getAttribute('aria-label')"), paste("Move", id, "down"))
  ui2_key(s, "", "Escape")
  expect_identical(ui2_js(s, "document.activeElement.getAttribute('data-id')"), id)
})

test_that("The method description stays hidden, and an ordered single choice shows ORD", {
  s <- ui2_builder(rb_instrument(), width = 1400, height = 900)
  expect_true(ui2_wait(s, "document.querySelectorAll('#itemList .ic').length > 2", 20))
  expect_identical(ui2_js(s, "getComputedStyle(document.getElementById('s-other-f')).display"), "none")
  badges <- ui2_js(s, "document.querySelector('#itemList .ic[data-id=\"level\"]').innerText")
  expect_match(badges, "ORD", fixed = TRUE)
  expect_false(grepl("ORD", ui2_js(s, "document.querySelector('#itemList .ic[data-id=\"grp\"]').innerText"), fixed = TRUE))
  # the type menu shows whole at 900 px
  ui2_js(s, "toggleFabMenu(); true")
  expect_true(ui2_wait(s, "document.getElementById('fabMenu').classList.contains('open')", 5))
  expect_true(ui2_js(s, "(function(){ var m = document.getElementById('fabMenu'); return m.scrollHeight <= m.clientHeight + 1; })()"))
})

test_that("The Plan dialog suggests a method from 2 variables of any kind", {
  s <- ui2_builder(rb_instrument(), width = 1400, height = 900)
  expect_true(ui2_wait(s, "document.querySelectorAll('#itemList .ic').length > 2", 20))
  ui2_js(s, "setMode('analyse'); openRQModal(); true")
  expect_true(ui2_wait(s, "!!document.getElementById('rq-sug-a') && document.getElementById('rq-sug-a').options.length > 2", 10))
  # the text-item nudge leaves the method where it was: none, since a new
  # plan has no method until one is chosen
  expect_identical(ui2_js(s, "document.getElementById('rq-test').value"), "")
  # 2 variables open Help me choose at the question their levels lead to;
  # the method is left for the user to choose there
  pick <- function(a, b) {
    ui2_js(s, sprintf("(function(){ var x = document.getElementById('rq-sug-a'), y = document.getElementById('rq-sug-b'); x.value = '%s'; y.value = '%s'; suggestFromPair(); return [document.getElementById('rq-test').value, document.getElementById('rqChQ').textContent, document.getElementById('rqChTrail').textContent].join(' | '); })()", a, b))
  }
  expect_identical(pick("sat", "age"), " | Which one fits? | Start\u203aRelationship between variables\u203aOrdinal")
  expect_identical(pick("grp", "age"), " | Normal distribution expected? | Start\u203aDifference between groups or conditions\u203aScale")
  expect_identical(pick("age", "why"), " | Which one fits? | Start\u203aText analysis")
  expect_identical(pick("age", "sat"), " | Which one fits? | Start\u203aRelationship between variables\u203aOrdinal")
})

ui2_close()

test_that("Host shows Date your plan without a Google Sheet, its buttons in even rows", {
  b <- ui1_studio("two_group", width = 1280, height = 900)
  expect_true(ui1_screen(b, "host"))
  expect_true(ui2_wait(b, "$('#plan-date-card').is(':visible') && $('#plan_date_btn').is(':visible')", 20))
  expect_match(ui1_text(b, "plan_date_body"), "Responses are loaded already", fixed = TRUE)
  row <- "(function(){var r=['plan_date_btn','plan_note_dl'].map(function(i){return document.getElementById(i).getBoundingClientRect();});return %s;})()"
  expect_true(ui2_js(b, sprintf(row, "Math.abs(r[0].top-r[1].top)<=1&&Math.abs(r[0].height-r[1].height)<=1&&r[1].left-r[0].right>=8")))
  # The buttons and the file field start on 1 line down the card.
  expect_true(ui2_js(b, "Math.abs(document.getElementById('plan_date_btn').getBoundingClientRect().left-document.querySelector('#plan_date_body .shiny-input-container').getBoundingClientRect().left)<=1"))
  # Host still has 1 primary button.
  expect_identical(ui2_js(b, "$('#screen-host .sf-primary:visible').length"), 1L)
})

test_that("a line that says what Studio is working on stays readable, and messages clear an open dialog", {
  b <- ui1_studio("two_group", width = 1280, height = 900)
  probe <- "(function(cls){ var d = document.createElement('div'); d.className = 'shiny-html-output recalculating'; d.innerHTML = '<p class=\"hint ' + cls + '\">Working</p>'; document.querySelector('.studio-main').appendChild(d); d.getBoundingClientRect(); var o = parseFloat(getComputedStyle(d).opacity); d.remove(); return o; })('%s')"
  expect_equal(ui2_js(b, sprintf(probe, "studio-pending")), 1)
  # What is seen is the line, which Shiny fades on its own when its spinners
  # are on, so the line is measured after the fade would have run.
  ui2_js(b, "document.documentElement.setAttribute('data-shiny-busy-spinners', ''); $('.studio-main').append('<div class=\"shiny-html-output recalculating\" id=\"fade-probe\"><p class=\"hint studio-pending\">Working</p><p class=\"hint\">Old</p></div>'); 1")
  fade <- "parseFloat(getComputedStyle(document.querySelectorAll('#fade-probe > p')[%d]).opacity)"
  expect_true(ui2_wait(b, paste(sprintf(fade, 1L), "< 0.5"), 10))
  expect_equal(ui2_js(b, sprintf(fade, 0L)), 1)
  ui2_js(b, "document.getElementById('fade-probe').remove(); 1")
  # Analyse and Interpret say so too, where they showed an empty card.
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(src, 'studio_pending_output("analysis_results_output"', fixed = TRUE)
  expect_match(src, 'studio_pending_output("export_interpretations_ui"', fixed = TRUE)
  ui2_js(b, "Shiny.notifications.show({html: 'Probe', id: 'probe', duration: null}); 1")
  expect_true(ui2_wait(b, "!!document.getElementById('shiny-notification-probe')", 10))
  top <- "document.getElementById('shiny-notification-panel').getBoundingClientRect().top"
  expect_gt(ui2_js(b, top), 300)
  ui2_js(b, "document.body.classList.add('modal-open'); 1")
  expect_lt(ui2_js(b, top), 60)
  ui2_js(b, "document.body.classList.remove('modal-open'); Shiny.notifications.remove('probe'); 1")
})
