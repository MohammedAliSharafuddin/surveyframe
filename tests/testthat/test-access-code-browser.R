# tests/testthat/test-access-code-browser.R
# The access code in a real Chrome, with the survey page on 1 address and the
# collector on another. The stand-in answers as Google's Apps Script does: a
# POST gets a redirect to a second address, and the reply there may be read by
# any page. The page is opened from a web server and from disk, at 1280 px and
# at 360 px. Google itself is not called.

skip_on_cran()
skip_if_not_slow()
skip_if_not_installed("V8")
skip_if_not_installed("chromote")
skip_if_not_installed("callr")
skip_if_not_installed("httpuv")
chrome <- tryCatch(chromote::find_chrome(), error = function(e) NULL)
skip_if(length(chrome) != 1L || is.na(chrome) || !nzchar(chrome), "Chrome not found")

# 2 servers in 1 process: the collector on `port`, the survey page on `page`.
access_server <- function(js, html, port, page) {
  ctx <- V8::v8()
  ctx$eval(js)
  kept <- new.env()
  any_page <- list("Access-Control-Allow-Origin" = "*", "Content-Type" = "application/json")
  httpuv::startServer("127.0.0.1", port, list(call = function(req) {
    if (identical(req$REQUEST_METHOD, "POST")) {
      body <- rawToChar(req$rook.input$read())
      id <- as.character(length(ls(kept)) + 1L)
      assign(id, ctx$call("doPost", list(postData = list(contents = body)), auto_unbox = TRUE), envir = kept)
      return(list(status = 302L, headers = c(list(Location = sprintf("http://127.0.0.1:%d/echo/%s", port, id)), any_page), body = ""))
    }
    if (identical(req$PATH_INFO, "/rows")) return(list(status = 200L, headers = any_page, body = ctx$get("JSON.stringify(__ss.sheets)")))
    list(status = 200L, headers = any_page, body = get(basename(req$PATH_INFO), envir = kept))
  }))
  httpuv::startServer("127.0.0.1", page, list(call = function(req)
    list(status = 200L, headers = list("Content-Type" = "text/html; charset=utf-8"), body = html)))
  repeat httpuv::service(100)
}

test_that("the code is checked before the first question, from a web address and from disk", {
  gs <- paste(readLines(system.file("static_survey", "collector_template.gs", package = "surveyframe"), warn = FALSE), collapse = "\n")
  gs <- sub("{{EXPECTED_COLUMNS}}", '["respondent_id","q1"]', gs, fixed = TRUE)
  gs <- sub("{{TARGET_SHEET_URL}}", '""', gs, fixed = TRUE)
  js <- paste0(apps_script_mock, "\nglobalThis.doPost = (function(){\n", gs, "\nreturn doPost;\n})();\n__props.ACCESS_CODE = 'TIDE-4821-REEF';")
  port <- httpuv::randomPort()
  page <- httpuv::randomPort()
  ins <- sframe_instrument("Tide study", components = list(sframe_item("q1", "Question 1", type = "text")))
  file <- tempfile(fileext = ".html")
  suppressMessages(export_survey(ins, file, open = FALSE, ask_access_code = TRUE, endpoint_url = sprintf("http://127.0.0.1:%d/exec", port)))
  html <- paste(readLines(file, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_false(grepl("4821", html, fixed = TRUE))
  proc <- callr::r_bg(access_server, args = list(js = js, html = html, port = port, page = page))
  on.exit(proc$kill(), add = TRUE)
  b <- sframe_chrome_session(width = 1280, height = 900)
  on.exit(b$close(), add = TRUE)
  rows <- function() {
    out <- tryCatch(jsonlite::fromJSON(sprintf("http://127.0.0.1:%d/rows", port), simplifyVector = FALSE), error = function(e) NULL)
    max(0L, length(out$Responses$rows) - 1L)
  }
  for (k in 1:60) if (!inherits(try(suppressWarnings(readLines(sprintf("http://127.0.0.1:%d", page), n = 1)), silent = TRUE), "try-error")) break else Sys.sleep(0.25)
  opens <- c(sprintf("http://127.0.0.1:%d/", page), paste0("file://", normalizePath(file)))
  done <- 0L
  for (address in opens) for (width in c(1280, 360)) {
    at <- paste(substr(address, 1, 4), width)
    b$Emulation$setDeviceMetricsOverride(width = width, height = 740, deviceScaleFactor = 1, mobile = width == 360)
    ui2_navigate(b, address)
    expect_true(ui2_wait(b, "!!document.getElementById('access-code')", 20), info = at)
    expect_true(ui2_js(b, "document.documentElement.scrollWidth <= window.innerWidth"), info = at)
    ui2_js(b, "document.getElementById('access-code').value = 'NOT-THE-1'; document.querySelector('.btn-p').click(); true")
    expect_true(ui2_wait(b, "document.getElementById('access-err').textContent.indexOf('Tries left: 4') >= 0", 20), info = at)
    expect_identical(ui2_js(b, "document.activeElement.id"), "access-code", info = at)
    ui2_js(b, "document.getElementById('access-code').value = 'tide-4821-reef'; document.querySelector('.btn-p').click(); true")
    expect_true(ui2_wait(b, "!!document.getElementById('inp_q1')", 20), info = at)
    ui2_js(b, "var i = document.getElementById('inp_q1'); i.value = 'fine'; i.dispatchEvent(new Event('input', {bubbles: true})); i.dispatchEvent(new Event('change', {bubbles: true})); document.querySelector('.nav-row .btn-p').click(); true")
    expect_true(ui2_wait(b, "document.body.textContent.indexOf('Your answers were received and saved') >= 0", 20), info = at)
    done <- done + 1L
    expect_identical(rows(), done, info = at)
  }
})
