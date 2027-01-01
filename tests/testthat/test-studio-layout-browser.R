# tests/testthat/test-studio-layout-browser.R
#
# The SurveyStudio layout at the window sizes researchers use. The first
# screen offers 3 ways to start with two_group first among the demos. A
# demo opens with a banner. Below 900 px a bar of 5 stages sits at the
# bottom, and from 900 px the side menu shows. No screen is wider than
# the window, SurveyBuilder takes the size class of Studio's window, a
# tall dialog keeps its footer in view and on a touch screen every button
# is at least 44 px. Driven in a real Chrome against the build under test.

layout_session <- function(launch) {
  libpath <- sframe_build_libpath()
  port <- httpuv::randomPort()
  proc <- callr::r_bg(launch, args = list(port), libpath = libpath)
  url <- paste0("http://127.0.0.1:", port)
  for (i in 1:180) {
    up <- tryCatch({ suppressWarnings(readLines(url, n = 1)); TRUE }, error = function(e) FALSE)
    if (up) break
    Sys.sleep(0.5)
  }
  if (!up) {
    proc$kill()
    return(NULL)
  }
  b <- sframe_chrome_session(width = 1366, height = 768)
  b$Page$navigate(url)
  js <- function(code) b$Runtime$evaluate(code, returnByValue = TRUE)$result$value
  wait <- function(cond, n = 120) {
    for (i in 1:n) {
      if (isTRUE(tryCatch(js(cond), error = function(e) FALSE))) return(TRUE)
      Sys.sleep(0.5)
    }
    FALSE
  }
  size <- function(width, height, touch = FALSE) {
    b$Emulation$setDeviceMetricsOverride(width = width, height = height,
                                         deviceScaleFactor = 1, mobile = touch)
    b$Emulation$setTouchEmulationEnabled(enabled = touch, maxTouchPoints = if (touch) 5L else 1L)
    wait(paste0("window.innerWidth === ", width), n = 20)
    Sys.sleep(0.6)
  }
  list(proc = proc, b = b, js = js, wait = wait, size = size)
}

skip_without_layout_browser <- function() {
  skip_on_cran()
  skip_if_not_slow()
  skip_if_not_installed("shiny")
  skip_if_not_installed("chromote")
  skip_if_not_installed("callr")
  chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
  skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")
}

widest <- "Math.max(document.documentElement.scrollWidth, document.body.scrollWidth) <= window.innerWidth"

test_that("the first screen offers 3 ways to start and a demo opens with its banner", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(path = tempdir(), port = port, launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-open').hasClass('active')"))
  expect_identical(s$js("$('#studio_start .start-choice').length"), 3L)
  expect_identical(s$js("$('#start_demo_pick option').first().val()"), "two_group")
  expect_match(s$js("$('#start_demo_pick option').first().text()"), "^Start here")
  expect_identical(s$js("document.title"), "SurveyStudio")
  s$js("$('#start_demo_pick').val('two_group').trigger('change'); $('#start_demo_btn').click(); true")
  expect_true(s$wait("$('#studio_demo_banner').is(':visible')"))
  expect_match(s$js("$('#studio_demo_banner').text()"), "You are in a demo")
  expect_true(s$wait("document.title.indexOf('SurveyStudio | ') === 0"))
  expect_true(s$wait("$('#demo_loading').text() === ''"))
  s$js("$('#leave_demo').click(); true")
  expect_true(s$wait("$('#screen-open').hasClass('active') && !$('#studio_demo_banner').length"))
})

test_that("the stages are a bottom bar below 900 px and a side menu from 900 px", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", path = tempdir(), port = port, launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-dashboard').hasClass('active')"))
  sizes <- list(c(390, 844, 1), c(820, 1180, 1), c(960, 800, 0), c(1366, 768, 0))
  for (sz in sizes) {
    s$size(sz[1], sz[2], touch = sz[3] == 1)
    info <- paste0(sz[1], "x", sz[2])
    bar <- sz[1] < 900
    expect_identical(s$js("$('#studio_tabbar').is(':visible')"), bar, info = info)
    expect_identical(s$js("$('#studio_sidebar').is(':visible')"), !bar, info = info)
    for (screen in c("open", "design", "collect", "responses", "dashboard", "export")) {
      s$js(sprintf("$('.studio-nav-item a[data-tab=\"%s\"]').first().click(); true", screen))
      expect_true(s$wait(sprintf("$('#screen-%s').hasClass('active')", screen), n = 20), info = info)
      Sys.sleep(0.4)
      expect_true(s$js(widest), info = paste(info, screen))
    }
    # SurveyBuilder takes the size class of Studio's window.
    s$js("$('.studio-nav-item a[data-tab=\"design\"]').first().click(); true")
    expect_true(s$wait(paste0("(function(){ var f = document.getElementById('design_frame');",
      " return f && f.contentDocument && f.contentDocument.documentElement.getAttribute('data-size') ===",
      " document.documentElement.getAttribute('data-size'); })()"), n = 30), info = info)
  }
})

test_that("the Design head is 1 row at 960 px", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", screen = "design", path = tempdir(), port = port,
                  launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-design').hasClass('active')"))
  s$size(960, 800)
  tops <- unlist(s$js(paste0("$('#screen-design > .screen-head').children(':visible')",
                             ".map(function(){ var r = this.getBoundingClientRect(); return Math.round(r.top + r.height / 2); }).get()")))
  expect_lte(max(tops) - min(tops), 8)
})

test_that("on a laptop window 573 px tall the builder opened from the start screen fits below the Design head", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(path = tempdir(), port = port, launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  # The window is set first and Design opened from the start screen, as a
  # new user reaches it, since a builder sized while hidden kept a height
  # taller than the window.
  s$size(1352, 573)
  expect_true(s$wait("$('#start_new_btn').is(':visible')", n = 60))
  s$js("$('#start_new_btn').click(); true")
  expect_true(s$wait("$('#screen-design').hasClass('active')", n = 30))
  expect_true(s$wait("!!document.getElementById('design_frame').contentWindow.S", n = 60))
  Sys.sleep(1)
  # The builder ends inside the window, so the page itself does not scroll.
  expect_identical(s$js(paste0(
    "(function(){var f=document.getElementById('design_frame').getBoundingClientRect(),",
    "h=document.documentElement.scrollHeight;",
    "return f.bottom<=window.innerHeight+1&&h<=window.innerHeight+1?'fits':",
    "'frame top '+Math.round(f.top)+' bottom '+Math.round(f.bottom)+' page '+h+' window '+window.innerHeight;})()")),
    "fits")
})

test_that("a tall dialog keeps its footer in view at 1366 x 768", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(path = tempdir(), port = port, launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-open').hasClass('active')"))
  s$js(paste0("(function(){ var body = ''; for (var i = 0; i < 80; i++) body += '<p>Line ' + i + '</p>';",
    " $('body').append('<div class=\"modal fade\" id=\"tall_dlg\" tabindex=\"-1\"><div class=\"modal-dialog\">",
    "<div class=\"modal-content\"><div class=\"modal-header\"><h4>Tall</h4></div><div class=\"modal-body\">' + body +",
    " '</div><div class=\"modal-footer\"><button type=\"button\" id=\"tall_ok\" class=\"btn\">OK</button></div></div></div></div>');",
    " $('#tall_dlg').modal('show'); return true; })()"))
  expect_true(s$wait("$('#tall_ok').is(':visible')", n = 20))
  Sys.sleep(0.6)
  expect_true(s$js("document.getElementById('tall_ok').getBoundingClientRect().bottom <= window.innerHeight"))
})

test_that("on a touch screen at 390 x 844 every visible button is at least 44 px", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", path = tempdir(), port = port, launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-dashboard').hasClass('active')"))
  s$size(390, 844, touch = TRUE)
  skip_if_not(isTRUE(s$js("window.matchMedia('(pointer: coarse)').matches")),
              "Chrome did not report a coarse pointer")
  small <- "$('.studio-main button:visible, .studio-main .btn:visible, .studio-tab:visible').filter(function(){ var r = this.getBoundingClientRect(); return r.width > 0 && r.height < 43.5; }).map(function(){ return this.id || this.className; }).get()"
  for (screen in c("open", "dashboard", "responses", "export")) {
    s$js(sprintf("$('[data-tab=\"%s\"]').first().click(); true", screen))
    expect_true(s$wait(sprintf("$('#screen-%s').hasClass('active')", screen), n = 20))
    Sys.sleep(0.4)
    expect_length(unlist(s$js(small)), 0L)
  }
})

test_that("on a touch screen at 390 x 844 no 2 tabs in a row overlap", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", path = tempdir(), port = port, launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-dashboard').hasClass('active')"))
  s$size(390, 844, touch = TRUE)
  # A 44 px minimum on a touch screen must not let a row of tabs squeeze
  # each label under the next: the row scrolls sideways.
  overlap <- paste0("(function(sel){ var r = $(sel).filter(':visible').map(function(){",
    " return this.getBoundingClientRect(); }).get(); var bad = [];",
    " for (var i = 1; i < r.length; i++) if (r[i].left < r[i - 1].right - 0.5) bad.push(i);",
    " return bad.length; })")
  for (screen in c("dashboard", "export")) {
    s$js(sprintf("$('[data-tab=\"%s\"]').first().click(); true", screen))
    expect_true(s$wait(sprintf("$('#screen-%s').hasClass('active')", screen), n = 20))
    Sys.sleep(0.4)
    expect_identical(s$js(paste0(overlap, "('#studio_subtabs a')")), 0L, info = screen)
  }
  expect_identical(s$js(paste0(overlap, "('#screen-export .report-tab')")), 0L)
})

test_that("on a phone, Design keeps its actions in 1 row and the builder near the top", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", screen = "design", path = tempdir(), port = port,
                  launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-design').hasClass('active')"))
  # The demo loads after the first screen shows, so wait for its banner.
  expect_true(s$wait("$('#studio_demo_banner').length > 0"))
  s$size(390, 844, touch = TRUE)
  Sys.sleep(0.6)
  expect_true(s$js("$('#design_save').is(':visible')"))
  # undo, redo, Download and Save to Studio share 1 row.
  mids <- unlist(s$js(paste0("$('#screen-design .design-actions').find('button:visible, a.btn:visible')",
    ".map(function(){ var r = this.getBoundingClientRect(); return Math.round(r.top + r.height / 2); }).get()")))
  expect_gte(length(mids), 3L)
  expect_lte(max(mids) - min(mids), 8)
  # The builder starts in the top 40 % of the screen, under 1 slim demo line.
  expect_true(s$js("document.getElementById('design_frame').getBoundingClientRect().top <= 0.4 * window.innerHeight"))
  expect_lte(s$js("document.getElementById('studio_demo_banner').getBoundingClientRect().height"), 56)
  expect_match(s$js("$('#studio_demo_banner').text()"), "You are in a demo")
  # Share this survey moves into More actions on a phone.
  expect_true(s$js("$('#studio_more_menu .studio-more-phone a[data-tab=\"collect\"]').length === 1"))
})

test_that("on a phone, 1 head row sits above the content", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", screen = "open", path = tempdir(), port = port,
                  launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-open').hasClass('active')"))
  expect_true(s$wait("$('#studio_demo_banner').length > 0"))
  s$size(390, 844, touch = TRUE)
  Sys.sleep(0.6)
  # The Design stage needs no tabs on a phone: Design is in the bottom bar
  # and Open Questionnaire in More actions.
  expect_false(s$js("$('#studio_subtabs').is(':visible')"))
  # A demo shows as a tag in the head row, with Leave demo in More actions.
  expect_false(s$js("$('#studio_demo_banner').is(':visible')"))
  expect_true(s$js("$('#studio_headrow .studio-head-demo').is(':visible')"))
  # The tag is short on a phone, so the title has room for a word or 2.
  s$size(360, 740, touch = TRUE)
  expect_gte(s$js("document.getElementById('studio_head_title').getBoundingClientRect().width"), 50)
  # The same in a wide font, as some systems use for the page.
  s$js("var s=document.createElement('style');s.id='wide_font';s.textContent='body,body *:not(i){font-family:\"DejaVu Sans\" !important}';document.head.appendChild(s);true")
  expect_gte(s$js("document.getElementById('studio_head_title').getBoundingClientRect().width"), 50)
  s$js("document.getElementById('wide_font').remove();true")
  s$size(390, 844, touch = TRUE)
  expect_true(s$js("$('#studio_more_menu #leave_demo_menu').closest('li').css('display') !== 'none'"))
  # The head row names the screen, so the screen repeats no title.
  expect_false(s$js("$('#screen-open .screen-title').is(':visible')"))
  # The file picker is 1 button, with no empty box beside it.
  expect_false(s$js("$('#start_open .input-group .form-control').is(':visible')"))
  expect_true(s$js("$('#start_open .card-title').first()[0].getBoundingClientRect().top <= 0.25 * window.innerHeight"))
  # The stages with more than 1 screen keep their tabs.
  s$js("$('.studio-tab[data-stage=\"responses\"]').first().click(); true")
  expect_true(s$wait("$('#studio_subtabs a').length > 1 && $('#studio_subtabs').is(':visible')", n = 20))
  # Leave demo in More actions ends the demo.
  s$js("$('#studio_more_btn').click(); $('#leave_demo_menu').click(); true")
  expect_true(s$wait("$('#screen-open').hasClass('active') && !$('#studio_demo_banner').length", n = 20))
})

test_that("on a phone, buttons fit their cards and the open tab is in view", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", screen = "design", path = tempdir(), port = port,
                  launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-design').hasClass('active')"))
  expect_true(s$wait("$('#studio_demo_banner').length > 0"))
  s$size(390, 844, touch = TRUE)
  Sys.sleep(0.6)
  # A save state cut to 1 letter reads as nothing, so on a phone it is
  # either hidden or wide enough to read.
  expect_true(s$js(paste0(
    "$('#screen-design .design-save-state:visible').toArray().every(function(e) {",
    " return e.getBoundingClientRect().width >= 60; })")))
  # Host: the Apps Script download is the screen's 1 primary action, so
  # it sits at the foot of the window, inside its edges.
  s$js("$('.studio-tab[data-stage=\"host\"]').first().click(); true")
  expect_true(s$wait("$('#screen-host').hasClass('active') && $('#collect_gs_dl').is(':visible')", n = 20))
  expect_true(s$wait("$('#collect_gs_dl').hasClass('sf-dock')", n = 20))
  expect_true(s$js(paste0(
    "var b = $('#collect_gs_dl')[0].getBoundingClientRect();",
    " b.left >= 0 && b.right <= window.innerWidth")))
  # Analyse: the open tab of the stage is scrolled into view.
  s$js("$('.studio-tab[data-stage=\"responses\"]').first().click(); true")
  expect_true(s$wait("$('#studio_subtabs a').length > 1", n = 20))
  s$js("$('#studio_subtabs a[data-tab=\"analysis\"]').click(); true")
  expect_true(s$wait("$('#screen-analysis').hasClass('active')", n = 20))
  Sys.sleep(0.4)
  expect_true(s$js(paste0(
    "var a = $('#studio_subtabs a.active')[0].getBoundingClientRect(),",
    " r = $('#studio_subtabs')[0].getBoundingClientRect();",
    " a.left >= r.left - 0.5 && a.right <= r.right + 0.5")))
  # Explore: the view tabs keep to 1 row.
  s$js("$('#studio_subtabs a[data-tab=\"dashboard\"]').click(); true")
  expect_true(s$wait("$('#screen-dashboard').hasClass('active')", n = 20))
  Sys.sleep(0.4)
  expect_true(s$js(paste0(
    "var t = $('#screen-dashboard .studio-tabs .radio-inline').toArray().map(function(e) {",
    " return Math.round(e.getBoundingClientRect().top); });",
    " t.length === 4 && t.every(function(x) { return x === t[0]; })")))
  # Report: the download and export buttons stack at 1 width with a gap.
  s$js("$('.studio-tab[data-stage=\"export\"]').first().click(); true")
  expect_true(s$wait(paste0("$('#screen-export').hasClass('active') && $('#download_plan_btn').is(':visible')",
                            " && $('#download_sframe_btn').is(':visible')"), n = 60))
  # The check names each button with its box when it fails, so a failure
  # on the runner shows which button keeps its own width or overlaps.
  expect_identical(s$js(paste0(
    "var b = $('#screen-export .screen-head-actions .btn:visible').not('.sf-dock').toArray(),",
    " r = b.map(function(e) { return e.getBoundingClientRect(); }),",
    " ok = r.length >= 2 && r.every(function(x, i) { return Math.abs(x.width - r[0].width) < 1 &&",
    " (i === 0 || x.top >= r[i - 1].bottom + 4); });",
    " ok ? 'stacked' : b.map(function(e, i) { return (e.id || e.textContent.trim()) + ' w' +",
    " Math.round(r[i].width) + ' top' + Math.round(r[i].top) + ' bottom' + Math.round(r[i].bottom) +",
    " ' max ' + getComputedStyle(e).maxWidth + ' disp ' + getComputedStyle(e).display +",
    " ' parent ' + getComputedStyle(e.parentNode).display; }).join(' | ')")), "stacked")
})

test_that("on a phone, Survey Settings fills the builder and nothing runs past its edge", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "first_survey", screen = "design", path = tempdir(), port = port,
                  launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-design').hasClass('active')"))
  s$size(360, 740, touch = TRUE)
  expect_true(s$wait(paste0("(function(){var f=document.getElementById('design_frame');",
                            "var w=f&&f.contentWindow;return !!(w&&w.S&&w.S.items&&w.S.items.length);})()"), n = 60))
  Sys.sleep(0.6)
  # The builder runs the full width of the window.
  # On a miss the check names the widths that set the frame's, so a
  # failure on the runner shows which box is narrower than the window.
  expect_identical(s$js(paste0(
    "(function(){var f=document.getElementById('design_frame'),w=f.getBoundingClientRect().width;",
    "if (w >= window.innerWidth - 2) return 'full';",
    "var box=function(q){var e=document.querySelector(q);if(!e)return q+' none';",
    "var r=e.getBoundingClientRect(),c=getComputedStyle(e);",
    "return q+' w'+Math.round(r.width)+' l'+Math.round(r.left)+' pad '+c.paddingLeft+'/'+c.paddingRight+",
    "' margin '+c.marginLeft+'/'+c.marginRight+' maxw '+c.maxWidth;};",
    "var cw=document.documentElement.clientWidth;",
    "var wide=[].filter.call(document.querySelectorAll('body *'),function(e){var r=e.getBoundingClientRect();",
    "return r.width>0&&r.right>cw+0.5&&getComputedStyle(e).position!=='fixed';}).slice(0,6).map(function(e){",
    "var r=e.getBoundingClientRect();return (e.id?'#'+e.id:e.tagName.toLowerCase()+'.'+String(e.className).split(' ')[0])+",
    "' right '+Math.round(r.right)+' w'+Math.round(r.width);});",
    "return ['frame w'+Math.round(w)+' inner '+window.innerWidth+' client '+cw,",
    "box('#screen-design'),box('.studio-main'),box('#design_frame'),'past the edge: '+wide.join(', ')].join(' | ');})()")), "full")
  fr <- function(code) s$js(sprintf(
    "(function(){var w=document.getElementById('design_frame').contentWindow;%s})()", code))
  fr("w.openSettings('study');return true;")
  Sys.sleep(0.6)
  # The dialog fills the frame, its tabs keep to 1 row, and no control in
  # it reaches past its right edge.
  expect_true(fr(paste0(
    "var m=w.document.querySelector('#m-settings .modal').getBoundingClientRect();",
    "return m.left<=0.5&&m.right>=w.innerWidth-0.5&&m.top<=0.5;")))
  expect_true(fr(paste0(
    "var t=[].map.call(w.document.querySelectorAll('#m-settings .stab'),function(e){return Math.round(e.getBoundingClientRect().top);});",
    "return t.length===5&&t.every(function(x){return x===t[0];});")))
  expect_true(fr(paste0(
    "var m=w.document.querySelector('#m-settings .modal').getBoundingClientRect();",
    "var els=w.document.querySelectorAll('#m-settings .mfoot .btn, #m-settings #s-objs input, #m-settings #s-objs .obj-rqs');",
    "return els.length>2&&[].every.call(els,function(e){var r=e.getBoundingClientRect();return r.width===0||r.right<=m.right+0.5;});")))
  fr("w.closeModal('m-settings');return true;")
})

test_that("on a phone, each screen has 1 primary action above the bottom bar and tables of 5 columns or fewer read as cards", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", screen = "design", path = tempdir(), port = port,
                  launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-design').hasClass('active')"))
  expect_true(s$wait("$('#studio_demo_banner').length > 0"))
  s$size(360, 740, touch = TRUE)
  # The 6 stages fit the bar at 360 px, side by side, each at least 44 px
  # wide.
  expect_true(s$js(paste0(
    "var r = $('#studio_tabbar .studio-tab:visible').toArray().map(function(e) { return e.getBoundingClientRect(); });",
    " r.length === 6 && r.every(function(x, i) { return x.left >= 0 && x.right <= window.innerWidth + 0.5 &&",
    " x.width >= 44 && (i === 0 || x.left >= r[i - 1].right - 0.5); })")))
  # Each stage's name reads in full, the active one included.
  for (stage in c("design", "responses", "export")) {
    s$js(sprintf("$('.studio-tab[data-stage=\"%s\"]').first().click(); true", stage))
    expect_true(s$wait(sprintf("$('.studio-tab.active').attr('data-stage') === '%s'", stage), n = 30))
    Sys.sleep(0.4)
    expect_true(s$js(paste0(
      "$('#studio_tabbar .studio-tab-label:visible').toArray().every(function(e) {",
      " return e.scrollWidth <= e.clientWidth + 0.5; })")), label = paste("stage names with", stage, "active"))
  }
  # On Host, the address field takes the row's full width, Copy under it.
  s$js("$('.studio-tab[data-stage=\"host\"]').first().click(); true")
  expect_true(s$wait("$('#screen-host').hasClass('active')", n = 30))
  Sys.sleep(0.6)
  expect_true(s$js(paste0(
    "var i = $('#collect_endpoint'), row = i.closest('.sf-copy-row');",
    " i.outerWidth() >= row.width() - 1 && row.find('.sf-copy')[0].getBoundingClientRect().top >=",
    " i[0].getBoundingClientRect().bottom - 0.5")))
  # The screen tabs of a stage scroll with no scroll bar over the active tab.
  expect_identical(s$js("getComputedStyle(document.getElementById('studio_subtabs')).scrollbarWidth"), "none")
  screens <- c("host", "collect", "responses", "codebook", "quality", "missing", "dashboard",
               "reliability", "analysis", "export", "amendments")
  # A long questionnaire title, as a study's own title can be.
  s$js("$('.studio-head-title .shiny-text-output').text('Using AI tools for study at a university in 2026'); true")
  for (tab in screens) {
    s$js(sprintf("$('a[data-tab=\"%s\"]').first().click(); true", tab))
    expect_true(s$wait(sprintf("$('#screen-%s').hasClass('active')", tab), n = 30), label = tab)
    Sys.sleep(1.2)
    # Nothing runs past the right edge of the window.
    expect_true(s$js(widest), label = paste(tab, "fits the window"))
    # The head row keeps the stage name, the title and More inside the
    # window, however long the stage name and the title are.
    expect_true(s$js(paste0(
      "var w = window.innerWidth; $('#studio_headrow').children(':visible').toArray().every(function(e) {",
      " var r = e.getBoundingClientRect(); return r.width === 0 || (r.left >= -0.5 && r.right <= w + 0.5); })")),
      label = paste(tab, "head row in the window"))
    # At most 1 primary action is docked, and it sits inside the window,
    # above the bar of stages, across the width less 12 px each side.
    expect_true(s$js(paste0(
      "var d = $('.sf-dock:visible'), bar = $('#studio_tabbar')[0].getBoundingClientRect();",
      " d.length <= 1 && d.toArray().every(function(e) { var r = e.getBoundingClientRect();",
      " return r.left >= 11 && r.right <= window.innerWidth - 11 && r.bottom <= bar.top + 0.5 &&",
      " r.height >= 44 && r.width >= window.innerWidth - 25; })")), label = paste(tab, "docks 1 primary"))
    # A row of view tabs keeps to 1 line and scrolls.
    expect_true(s$js(paste0(
      "$('#screen-", tab, " .studio-tabs:visible').toArray().every(function(g) {",
      " var t = $(g).find('.radio-inline').toArray().map(function(e) { return Math.round(e.getBoundingClientRect().top); });",
      " return t.every(function(x) { return x === t[0]; }); })")), label = paste(tab, "view tabs in 1 row"))
    # A table of 5 columns or fewer reads as cards, each cell under its
    # column's name, and a wider one scrolls inside its own box. A result
    # table keeps its rows and scrolls, as an APA table does.
    expect_true(s$js(paste0(
      "$('#screen-", tab, " table:visible').toArray().every(function(t) {",
      " var h = $(t).find('thead th').length;",
      " if (h === 0) return true;",
      " if (h <= 5 && !$(t).hasClass('sf-result-table')) return $(t).hasClass('sf-stack') &&",
      "  $(t).find('tbody td').toArray().every(function(c) { return c.hasAttribute('data-label'); }) &&",
      "  t.getBoundingClientRect().right <= window.innerWidth + 0.5;",
      " var box = $(t).closest('.sf-scroll')[0];",
      " return !!box && box.getBoundingClientRect().right <= window.innerWidth + 0.5; })")),
      label = paste(tab, "tables"))
  }
})

test_that("on a phone the whole save button shows, saved or unsaved, with a wide font", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(sframe_demo("likert_scale")$instrument, screen = "design", path = tempdir(), port = port,
                  launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill_tree() }, add = TRUE)
  expect_true(s$wait("!!document.getElementById('design_save') && document.getElementById('design_save').offsetParent !== null"))
  # Download joins the row a moment later and takes 48 px of it.
  expect_true(s$wait("!!document.getElementById('design_sframe_dl') && document.getElementById('design_sframe_dl').offsetParent !== null"))
  # Many Android and Linux browsers fall back to a font as wide as this one.
  s$js("var st=document.createElement('style'); st.textContent='#screen-design .screen-head *{font-family:\"DejaVu Sans\",Verdana,sans-serif !important}'; document.head.appendChild(st); 1")
  for (width in c(360, 390)) {
    s$size(width, 740, touch = TRUE)
    for (state in c("saved", "unsaved")) {
      s$js(sprintf("$('#design_saved').toggle(%s); $('#design_unsaved').toggle(%s); 1",
                   tolower(state == "saved"), tolower(state == "unsaved")))
      expect_lte(s$js("document.getElementById('design_save').getBoundingClientRect().right"), width - 8)
      expect_true(s$js(widest), label = paste(state, "at", width))
    }
  }
  # Its name for a screen reader stays whole.
  expect_identical(s$js("document.getElementById('design_save').textContent"), "Save to Studio")
  s$size(1280, 800)
  expect_gt(s$js("document.querySelector('#design_save .save-long').getBoundingClientRect().width"), 10)
})

# The review, seal, registration and records cards on Host, in the page's font
# and in DejaVu Sans. Every name here is invented.
test_that("a review is added from Host by clicking, and the cards fit at 1280 and 360 px", {
  skip_without_layout_browser()
  s <- layout_session(function(port) {
    library(surveyframe)
    launch_studio(demo = "two_group", screen = "host", path = tempdir(), port = port, launch.browser = FALSE)
  })
  skip_if(is.null(s), "Studio did not start")
  on.exit({ s$b$close(); s$proc$kill() }, add = TRUE)
  expect_true(s$wait("$('#screen-host').hasClass('active') && $('#review-card').is(':visible')"))
  expect_true(s$js("$('#review_travels').is(':visible')"))
  s$js("$('#review_reviewer').val('Invented Reviewer With A Long Name').trigger('change');
        $('#review_date').val('2027-01-12').trigger('change');
        $('#review_comments').val('An invented comment.').trigger('change'); true")
  Sys.sleep(0.6)
  s$js("$('#review_add').click(); true")
  expect_true(s$wait("$('#review_records_list li').length === 1", n = 40))
  s$js("$('#registration_id').val('10.17605/OSF.IO/ABCDE').trigger('change');
        $('#registration_date').val('2026-12-24').trigger('change'); true")
  Sys.sleep(0.6)
  s$js("$('#registration_add').click(); true")
  expect_true(s$wait("$('#plan_records_list li').length === 1", n = 40))

  # Nothing in the cards runs past its card, and no button is cut.
  fits <- paste0("(function(){var bad=[];['review-card','seal-card','registration-card','plan-records-card'].forEach(function(id){",
    "var c=document.getElementById(id);if(!c)return bad.push(id+' missing');var r=c.getBoundingClientRect();",
    "if(r.right>window.innerWidth+1)bad.push(id+' wider than the screen');",
    "c.querySelectorAll('p,li,input,select,textarea,button,a').forEach(function(e){var q=e.getBoundingClientRect();",
    "if(q.width&&q.right>r.right+1&&e.type!=='file')bad.push(id+' '+(e.id||e.tagName));});});return bad.join(', ');})()")
  wide <- "var s=document.createElement('style');s.id='wide_font';s.textContent='body,body *:not(i){font-family:\"DejaVu Sans\" !important}';document.head.appendChild(s);true"
  for (size in list(c(1280, 900), c(360, 740))) {
    s$size(size[1], size[2], touch = size[1] < 500)
    Sys.sleep(0.6)
    expect_identical(s$js(fits), "", info = paste(size[1], "px"))
    s$js(wide)
    expect_identical(s$js(fits), "", info = paste(size[1], "px, DejaVu Sans"))
    s$js("document.getElementById('wide_font').remove();true")
  }
  # A pilot shows its own fields, and the review's go.
  s$js("var z=$('#review_type')[0].selectize;if(z)z.setValue('pilot');else $('#review_type').val('pilot').trigger('change');true")
  expect_true(s$wait("$('#pilot_n').is(':visible') && !$('#review_reviewer').is(':visible')", n = 20))
})
