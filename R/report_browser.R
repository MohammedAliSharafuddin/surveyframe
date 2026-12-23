# R/report_browser.R
#
# The report formats the browser build (webR) writes with no Quarto,
# pagedown or zip program: a print view of the built-in HTML report, which
# opens the browser's own print dialog for Save as PDF, and a Word file
# written from the same HTML page. A .docx is a zip of a few XML files, so
# the zip is written here too, in base R: gzfile() deflates each file and
# its gzip trailer gives the CRC-32 the zip headers need.

# --- zip ---------------------------------------------------------------------

# Little-endian unsigned integers of 2 or 4 bytes.
sframe_zip_le <- function(x, size) writeBin(as.integer(x), raw(), size = size, endian = "little")

# Raw deflate data and the CRC-32 of `bytes`, from a gzip file written by
# gzfile(): a 10-byte header with no optional fields, the deflate stream,
# then the CRC-32 and the length, each in 4 bytes.
sframe_zip_deflate <- function(bytes) {
  tmp <- tempfile(fileext = ".gz")
  on.exit(unlink(tmp), add = TRUE)
  con <- gzfile(tmp, "wb")
  writeBin(bytes, con)
  close(con)
  gz <- readBin(tmp, "raw", file.size(tmp))
  n <- length(gz)
  if (n < 18L || !identical(gz[1:4], as.raw(c(0x1f, 0x8b, 0x08, 0x00)))) {
    rlang::abort("This R session wrote an unexpected gzip header, so the zip could not be written.",
                 class = "sframe_error")
  }
  list(data = gz[11:(n - 8L)], crc = gz[(n - 7L):(n - 4L)])
}

# Writes a zip archive at `path` from a named list of raw vectors, each
# name the file's path in the archive, deflated, in the order given.
sframe_zip_write <- function(path, files) {
  le <- sframe_zip_le
  now <- as.POSIXlt(Sys.time())
  dos_time <- now$hour * 2048L + now$min * 32L + as.integer(now$sec) %/% 2L
  dos_date <- (now$year + 1900L - 1980L) * 512L + (now$mon + 1L) * 32L + now$mday
  local <- vector("list", length(files))
  central <- vector("list", length(files))
  offset <- 0
  for (i in seq_along(files)) {
    bytes <- files[[i]]
    if (is.character(bytes)) bytes <- charToRaw(enc2utf8(paste(bytes, collapse = "\n")))
    d <- sframe_zip_deflate(bytes)
    name <- charToRaw(enc2utf8(names(files)[i]))
    common <- c(le(20L, 2L), le(0L, 2L), le(8L, 2L), le(dos_time, 2L), le(dos_date, 2L), d$crc,
                le(length(d$data), 4L), le(length(bytes), 4L), le(length(name), 2L), le(0L, 2L))
    head <- c(as.raw(c(0x50, 0x4b, 0x03, 0x04)), common, name)
    local[[i]] <- c(head, d$data)
    central[[i]] <- c(as.raw(c(0x50, 0x4b, 0x01, 0x02)), le(20L, 2L), common,
                      le(0L, 2L), le(0L, 2L), le(0L, 2L), le(0L, 4L), le(offset, 4L), name)
    offset <- offset + length(local[[i]])
  }
  cd <- unlist(central, use.names = FALSE)
  end <- c(as.raw(c(0x50, 0x4b, 0x05, 0x06)), le(0L, 2L), le(0L, 2L),
           le(length(files), 2L), le(length(files), 2L), le(length(cd), 4L), le(offset, 4L),
           le(0L, 2L))
  writeBin(c(unlist(local, use.names = FALSE), cd, end), path)
  invisible(path)
}

# --- print view --------------------------------------------------------------

# What the print view adds to the report's own print rules: each section
# from the second on a new page, and none of the page's controls.
sframe_print_view_css <- paste(
  "@media screen {",
  "  .sf-print-steps { margin: 0 0 24px; padding: 12px 16px; border: 1px solid var(--sf-line, #d9e2ec); border-left: 4px solid var(--sf-accent, #0e7c7a); background: var(--sf-panel, #f8fafc); }",
  "  .sf-print-steps p { margin: 0; }",
  "}",
  "@media print {",
  "  html, body { background: #fff; }",
  "  body { font-size: 11pt; }",
  "  section ~ section { break-before: page; }",
  "  details.sf-code, .sf-print-steps, .sf-print-link, .sf-foot { display: none; }",
  "  img { max-width: 100% !important; }",
  "}",
  sep = "\n")

# What the print view says on screen, above the report.
sframe_print_view_steps <- paste0(
  "<div class=\"sf-print-steps\" role=\"note\"><p>Your browser's print dialog opens by itself. ",
  "Choose Save as PDF as the destination, then press Save. If it does not open, ",
  "press Print or save as PDF below.</p></div>")

# Opens the print dialog once the page and its charts have loaded.
sframe_print_view_script <- paste(
  "<script>",
  "(function () {",
  "  var asked = false;",
  "  function ask() { if (asked) return; asked = true; setTimeout(function () { window.print(); }, 300); }",
  "  if (document.readyState === 'complete') ask(); else window.addEventListener('load', ask);",
  "})();",
  "</script>",
  sep = "\n")

# The built-in HTML report or plan as a print view: on A4 with the title and
# the questionnaire's short hash in the footer, each section on a new page,
# no controls, and the print dialog opened as the page loads. The plan has
# its A4 page and print link already, and keeps them.
sframe_report_print_view <- function(html) {
  html <- paste(html, collapse = "\n")
  title <- regmatches(html, regexpr("(?s)<title>.*?</title>", html, perl = TRUE))
  title <- if (length(title)) sframe_docx_unescape(gsub("</?title>", "", title)) else "Survey report"
  hash <- regmatches(html, regexpr("Questionnaire hash <code>[0-9a-f]+</code>", html))
  hash <- if (length(hash)) gsub(".*<code>|</code>", "", hash) else ""
  css <- c(if (!grepl("@page", html, fixed = TRUE)) sframe_print_css(title, hash),
           sframe_print_view_css)
  html <- sframe_insert_before(html, "</style>", paste0(paste(css, collapse = "\n"), "\n"))
  if (!grepl("class=\"sf-print-link\"", html, fixed = TRUE)) {
    html <- sframe_insert_before(html, "<p class=\"meta\">", paste0(sframe_print_link, "\n"))
  }
  html <- sub("<body>", paste0("<body>\n", sframe_print_view_steps), html, fixed = TRUE)
  sframe_insert_before(html, "</body>", paste0(sframe_print_fit_script, "\n", sframe_print_view_script, "\n"))
}

# --- Word --------------------------------------------------------------------

# HTML text as plain text: numeric character references and the named ones
# the report engines write.
sframe_docx_unescape <- function(x) {
  m <- gregexpr("&#[xX]?[0-9a-fA-F]+;", x)
  regmatches(x, m) <- lapply(regmatches(x, m), function(e) {
    vapply(e, function(s) {
      hex <- grepl("^&#[xX]", s)
      code <- if (hex) strtoi(substring(s, 4L, nchar(s) - 1L), 16L)
              else suppressWarnings(as.integer(substring(s, 3L, nchar(s) - 1L)))
      if (is.na(code) || code < 1L) s else intToUtf8(code)
    }, character(1), USE.NAMES = FALSE)
  })
  for (e in list(c("&middot;", "\u00b7"), c("&hellip;", "\u2026"), c("&times;", "\u00d7"),
                 c("&minus;", "\u2212"), c("&le;", "\u2264"), c("&ge;", "\u2265"),
                 c("&lsquo;", "\u2018"), c("&rsquo;", "\u2019"), c("&ldquo;", "\u201c"),
                 c("&rdquo;", "\u201d"), c("&apos;", "'"))) {
    x <- gsub(e[1], e[2], x, fixed = TRUE)
  }
  sframe_html_unescape(x)
}

# Text escaped for XML, with the control characters XML 1.0 forbids dropped.
sframe_xml_escape <- function(x) {
  x <- gsub("[\x01-\x08\x0b\x0c\x0e-\x1f]", "", x, perl = TRUE)
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub("\"", "&quot;", x, fixed = TRUE)
}

# The value of 1 attribute of an HTML start tag, or "".
sframe_html_attr <- function(tag, name) {
  m <- regmatches(tag, regexec(paste0("\\s", name, "\\s*=\\s*(\"([^\"]*)\"|'([^']*)')"), tag))[[1]]
  if (!length(m)) return("")
  if (nzchar(m[3])) m[3] else m[4]
}

# A PNG's width and height in pixels, from its IHDR chunk.
sframe_png_size <- function(bytes) {
  if (length(bytes) < 24L || !identical(bytes[2:4], charToRaw("PNG"))) return(NULL)
  be <- function(b) sum(as.numeric(b) * 256^(3:0))
  c(be(bytes[17:20]), be(bytes[21:24]))
}

# The styles of the Word report, after the bundled APA 7 reference document:
# Times New Roman 12, double spacing, APA headings, tables single spaced.
sframe_docx_styles <- function() {
  font <- "<w:rFonts w:ascii=\"Times New Roman\" w:hAnsi=\"Times New Roman\" w:eastAsia=\"Times New Roman\" w:cs=\"Times New Roman\"/>"
  para <- function(id, name, based = "Normal", ppr = "", rpr = "", next_style = NULL)
    paste0("<w:style w:type=\"paragraph\" w:customStyle=\"1\" w:styleId=\"", id, "\"><w:name w:val=\"", name, "\"/>",
           if (nzchar(based)) paste0("<w:basedOn w:val=\"", based, "\"/>"),
           if (!is.null(next_style)) paste0("<w:next w:val=\"", next_style, "\"/>"),
           "<w:qFormat/>", if (nzchar(ppr)) paste0("<w:pPr>", ppr, "</w:pPr>"),
           if (nzchar(rpr)) paste0("<w:rPr>", rpr, "</w:rPr>"), "</w:style>")
  heading <- function(level, ppr, rpr)
    sub("w:customStyle=\"1\" ", "", para(paste0("Heading", level), paste("heading", level), ppr = paste0(
      "<w:keepNext/><w:keepLines/>", ppr, "<w:outlineLvl w:val=\"", level - 1L, "\"/>"),
      rpr = rpr, next_style = "BodyText"), fixed = TRUE)
  single <- "<w:spacing w:before=\"0\" w:after=\"0\" w:line=\"240\" w:lineRule=\"auto\"/>"
  # A heading or a caption after a table or a list keeps a line of space.
  space <- "<w:spacing w:before=\"240\" w:after=\"0\" w:line=\"480\" w:lineRule=\"auto\"/>"
  paste0(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n",
    "<w:styles xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\">",
    "<w:docDefaults><w:rPrDefault><w:rPr>", font,
    "<w:sz w:val=\"24\"/><w:szCs w:val=\"24\"/><w:lang w:val=\"en-GB\"/></w:rPr></w:rPrDefault>",
    "<w:pPrDefault><w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"480\" w:lineRule=\"auto\"/></w:pPr></w:pPrDefault>",
    "</w:docDefaults>",
    "<w:style w:type=\"paragraph\" w:default=\"1\" w:styleId=\"Normal\"><w:name w:val=\"Normal\"/><w:qFormat/></w:style>",
    "<w:style w:type=\"character\" w:default=\"1\" w:styleId=\"DefaultParagraphFont\"><w:name w:val=\"Default Paragraph Font\"/><w:uiPriority w:val=\"1\"/><w:semiHidden/></w:style>",
    "<w:style w:type=\"table\" w:default=\"1\" w:styleId=\"TableNormal\"><w:name w:val=\"Normal Table\"/><w:semiHidden/>",
    "<w:tblPr><w:tblInd w:w=\"0\" w:type=\"dxa\"/><w:tblCellMar><w:top w:w=\"0\" w:type=\"dxa\"/><w:left w:w=\"108\" w:type=\"dxa\"/>",
    "<w:bottom w:w=\"0\" w:type=\"dxa\"/><w:right w:w=\"108\" w:type=\"dxa\"/></w:tblCellMar></w:tblPr></w:style>",
    sub("w:customStyle=\"1\" ", "", para("Title", "Title", ppr = "<w:jc w:val=\"center\"/>", rpr = "<w:b/><w:bCs/>",
                                         next_style = "BodyText"), fixed = TRUE),
    heading(1L, paste0(space, "<w:jc w:val=\"center\"/>"), "<w:b/><w:bCs/>"),
    heading(2L, space, "<w:b/><w:bCs/>"),
    heading(3L, space, "<w:b/><w:bCs/><w:i/><w:iCs/>"),
    heading(4L, "", "<w:i/><w:iCs/>"),
    para("BodyText", "Body Text"),
    para("Compact", "Compact", ppr = single),
    # Tables in 10 point, as sframe_fit_col_widths() measures them.
    para("TableText", "Table Text", ppr = single, rpr = "<w:sz w:val=\"20\"/><w:szCs w:val=\"20\"/>"),
    para("ListItem", "List Item", ppr = single),
    para("TableCaption", "Table Caption", ppr = paste0("<w:keepNext/>", space)),
    para("ImageCaption", "Image Caption", ppr = "<w:keepNext/>"),
    # A picture's line single spaced, since Word doubles a double-spaced
    # line to twice the picture's height.
    para("Figure", "Figure", ppr = "<w:spacing w:before=\"0\" w:after=\"240\" w:line=\"240\" w:lineRule=\"auto\"/>"),
    para("TableNote", "Table Note", ppr = "<w:spacing w:before=\"0\" w:after=\"240\" w:line=\"480\" w:lineRule=\"auto\"/>"),
    para("Bibliography", "Bibliography", ppr = "<w:ind w:left=\"720\" w:hanging=\"720\"/>"),
    para("SourceCode", "Source Code", ppr = single,
         rpr = "<w:rFonts w:ascii=\"Courier New\" w:hAnsi=\"Courier New\" w:cs=\"Courier New\"/><w:sz w:val=\"20\"/>"),
    "<w:style w:type=\"character\" w:customStyle=\"1\" w:styleId=\"VerbatimChar\"><w:name w:val=\"Verbatim Char\"/>",
    "<w:rPr><w:rFonts w:ascii=\"Courier New\" w:hAnsi=\"Courier New\" w:cs=\"Courier New\"/><w:sz w:val=\"22\"/></w:rPr></w:style>",
    "<w:style w:type=\"table\" w:customStyle=\"1\" w:styleId=\"Table\"><w:name w:val=\"Table\"/><w:basedOn w:val=\"TableNormal\"/><w:qFormat/>",
    "<w:pPr>", single, "</w:pPr></w:style>",
    "</w:styles>")
}

# Turns the built-in engine's HTML report or plan into the body of a Word
# document: headings, paragraphs with bold, italic and code runs, lists,
# APA tables with their merged header cells, captions and notes, and the
# charts as pictures. The R code folded under each result and the page's
# links and controls are left out. Returns the body XML and the pictures.
sframe_html_docx_body <- function(html) {
  html <- paste(html, collapse = "\n")
  body <- sub("(?s)^.*?<body[^>]*>", "", html, perl = TRUE)
  body <- sub("(?s)</body>.*$", "", body, perl = TRUE)
  body <- gsub("(?s)<!--.*?-->", "", body, perl = TRUE)
  body <- gsub("(?s)<(script|style)\\b.*?</\\1>", "", body, perl = TRUE)
  tokens <- regmatches(body, gregexpr("<[^>]*>|[^<]+", body))[[1]]

  st <- new.env(parent = emptyenv())
  st$out <- character(0)
  st$para <- NULL
  st$stack <- list()
  st$table <- NULL
  st$lists <- list()
  st$media <- list()
  void <- c("br", "img", "hr", "meta", "input", "wbr", "col", "link", "source")
  skip_class <- c("sf-foot", "sf-print-link", "sf-print-steps")
  skip_tag <- c("details", "script", "style", "button", "nav", "noscript", "svg", "template")
  blocks <- c("p", "h1", "h2", "h3", "h4", "h5", "h6", "li", "caption", "figcaption",
              "div", "section", "figure", "pre", "blockquote", "ul", "ol", "table", "tr",
              "td", "th", "thead", "tbody", "dl", "dt", "dd", "article", "header", "footer", "main")

  open_tags <- function() vapply(st$stack, `[[`, character(1), "tag")
  has_open <- function(tags) any(open_tags() %in% tags)
  skipping <- function() any(vapply(st$stack, function(e) isTRUE(e$skip), logical(1)))
  classes_open <- function() unlist(lapply(st$stack, `[[`, "class"))

  ppr <- function(p) {
    parts <- c(sprintf("<w:pStyle w:val=\"%s\"/>", p$style),
               if (isTRUE(p$keep_next)) "<w:keepNext/>",
               if (isTRUE(p$page_break)) "<w:pageBreakBefore/>",
               if (!is.null(p$ind)) p$ind,
               if (!is.null(p$jc)) sprintf("<w:jc w:val=\"%s\"/>", p$jc))
    paste0("<w:pPr>", paste(parts, collapse = ""), "</w:pPr>")
  }
  emit <- function(xml) {
    if (!is.null(st$table)) {
      if (!is.null(st$table$cell)) st$table$cell$xml <- c(st$table$cell$xml, xml)
      else st$table$before <- c(st$table$before, xml)
    } else {
      st$out <- c(st$out, xml)
    }
  }
  flush <- function() {
    p <- st$para
    st$para <- NULL
    if (is.null(p) || !length(p$runs)) return(invisible())
    emit(paste0("<w:p>", ppr(p), paste(p$runs, collapse = ""), "</w:p>"))
  }
  in_cell <- function() !is.null(st$table) && !is.null(st$table$cell)
  cell_jc <- function() {
    if (!in_cell()) return(NULL)
    c_ <- st$table$cell
    if (isTRUE(c_$num)) "right" else if (isTRUE(c_$head) && c_$colspan > 1L) "center" else NULL
  }
  open_para <- function(style, ...) {
    flush()
    if (in_cell()) style <- "TableText"
    st$para <- c(list(style = style, runs = character(0), lead = TRUE, jc = cell_jc()), list(...))
  }
  implicit_style <- function() {
    cls <- classes_open()
    if ("csl-entry" %in% cls) return("Bibliography")
    if ("tbl-note" %in% cls) return("TableNote")
    "BodyText"
  }
  run <- function(text = NULL, br = FALSE) {
    tags <- open_tags()
    rpr <- c(if (any(tags %in% c("code", "kbd", "samp", "tt")) && !("pre" %in% tags))
               "<w:rStyle w:val=\"VerbatimChar\"/>",
             if (any(tags %in% c("strong", "b"))) "<w:b/><w:bCs/>",
             if (any(tags %in% c("em", "i", "cite", "var"))) "<w:i/><w:iCs/>",
             if ("sup" %in% tags) "<w:vertAlign w:val=\"superscript\"/>"
             else if ("sub" %in% tags) "<w:vertAlign w:val=\"subscript\"/>")
    rpr <- if (length(rpr)) paste0("<w:rPr>", paste(rpr, collapse = ""), "</w:rPr>") else ""
    inner <- if (br) "<w:br/>" else paste0("<w:t xml:space=\"preserve\">", sframe_xml_escape(text), "</w:t>")
    st$para$runs <- c(st$para$runs, paste0("<w:r>", rpr, inner, "</w:r>"))
  }
  add_text <- function(txt) {
    if (skipping()) return(invisible())
    if (!is.null(st$table) && is.null(st$table$cell) && !has_open(c("caption"))) {
      if (!nzchar(trimws(txt))) return(invisible())
    }
    txt <- sframe_docx_unescape(txt)
    if (has_open("pre")) {
      if (is.null(st$para)) open_para("SourceCode")
      lines <- strsplit(txt, "\n", fixed = TRUE)[[1]]
      if (grepl("\n$", txt)) lines <- c(lines, "")
      for (i in seq_along(lines)) {
        if (i > 1L) run(br = TRUE)
        if (nzchar(lines[i])) run(lines[i])
      }
      st$para$lead <- FALSE
      return(invisible())
    }
    txt <- gsub("[ \t\r\n]+", " ", txt)
    if (in_cell()) st$table$cell$text <- paste0(st$table$cell$text, txt)
    if (is.null(st$para)) {
      if (!nzchar(trimws(txt))) return(invisible())
      open_para(implicit_style())
    }
    if (isTRUE(st$para$lead)) {
      txt <- sub("^ +", "", txt)
      if (!nzchar(txt)) return(invisible())
      st$para$lead <- FALSE
    }
    run(txt)
  }
  add_image <- function(tag) {
    src <- sframe_html_attr(tag, "src")
    alt <- sframe_docx_unescape(sframe_html_attr(tag, "alt"))
    bytes <- if (startsWith(src, "data:image/png;base64,"))
      tryCatch(openssl::base64_decode(sub("^data:image/png;base64,", "", src)), error = function(e) NULL)
    size <- if (!is.null(bytes)) sframe_png_size(bytes)
    if (is.null(size)) {
      # A picture Word cannot take from here is named by its description.
      if (nzchar(alt)) {
        open_para("Figure")
        st$stack[[length(st$stack) + 1L]] <- list(tag = "em", class = character(0))
        run(paste0("[", alt, "]"))
        st$stack[[length(st$stack)]] <- NULL
        flush()
      }
      return(invisible())
    }
    st$media[[length(st$media) + 1L]] <- bytes
    n <- length(st$media)
    # Charts fit the text width of an A4 page, at most 6 inches.
    width_in <- min(size[1] / 96, 6)
    cx <- round(width_in * 914400)
    cy <- round(cx * size[2] / size[1])
    alt_x <- sframe_xml_escape(alt)
    open_para("Figure")
    st$para$runs <- c(st$para$runs, paste0(
      "<w:r><w:drawing><wp:inline distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\">",
      "<wp:extent cx=\"", cx, "\" cy=\"", cy, "\"/>",
      "<wp:docPr id=\"", n, "\" name=\"Picture ", n, "\" descr=\"", alt_x, "\"/>",
      "<a:graphic xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\">",
      "<a:graphicData uri=\"http://schemas.openxmlformats.org/drawingml/2006/picture\">",
      "<pic:pic xmlns:pic=\"http://schemas.openxmlformats.org/drawingml/2006/picture\">",
      "<pic:nvPicPr><pic:cNvPr id=\"", n, "\" name=\"image", n, ".png\" descr=\"", alt_x, "\"/><pic:cNvPicPr/></pic:nvPicPr>",
      "<pic:blipFill><a:blip r:embed=\"rIdImage", n, "\"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>",
      "<pic:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"", cx, "\" cy=\"", cy, "\"/></a:xfrm>",
      "<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>",
      "</a:graphicData></a:graphic></wp:inline></w:drawing></w:r>"))
    flush()
  }
  table_xml <- function(tb) {
    rows <- tb$rows
    if (!length(rows)) return(character(0))
    # Where each cell sits on the column grid. A merged cell opens in its
    # first row, and each later row it spans holds a continuation there.
    pending <- integer(0)
    span_at <- integer(0)
    laid <- vector("list", length(rows))
    for (r in seq_along(rows)) {
      at <- list()
      col <- 1L
      fill_merged <- function() {
        while (col <= length(pending) && !is.na(pending[col]) && pending[col] > 0L) {
          span <- span_at[col]
          at[[length(at) + 1L]] <<- list(col = col, span = span, cell = NULL)
          pending[col:(col + span - 1L)] <<- pending[col:(col + span - 1L)] - 1L
          col <<- col + span
        }
      }
      for (cell in rows[[r]]$cells) {
        fill_merged()
        at[[length(at) + 1L]] <- list(col = col, span = cell$colspan, cell = cell)
        if (cell$rowspan > 1L) {
          pending[col:(col + cell$colspan - 1L)] <- cell$rowspan - 1L
          span_at[col] <- cell$colspan
        }
        col <- col + cell$colspan
      }
      fill_merged()
      laid[[r]] <- at
    }
    ncol <- max(1L, unlist(lapply(laid, function(at) vapply(at, function(a) a$col + a$span - 1L, integer(1)))))
    # Each column as wide as its text needs, within the A4 text width, as
    # the Quarto Word report sets them. A merged cell sets no column's width.
    texts <- lapply(laid, function(at) {
      t <- rep("", ncol)
      for (a in at) if (!is.null(a$cell) && a$span == 1L) t[a$col] <- trimws(a$cell$text)
      t
    })
    widths <- sframe_fit_col_widths(texts, ncol, 9026) %||% rep(9026 / ncol, ncol)
    border <- "<w:tcBorders><w:bottom w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"000000\"/></w:tcBorders>"
    row_xml <- vapply(seq_along(laid), function(r) {
      head <- isTRUE(rows[[r]]$head)
      head_last <- head && (r == length(rows) || !isTRUE(rows[[r + 1L]]$head))
      cells <- vapply(laid[[r]], function(a) {
        cell <- a$cell
        merge <- if (is.null(cell)) "<w:vMerge/>" else if (cell$rowspan > 1L) "<w:vMerge w:val=\"restart\"/>"
        bottom <- head_last || (!is.null(cell) && isTRUE(cell$head) && a$span > 1L)
        paste0("<w:tc><w:tcPr><w:tcW w:w=\"", round(sum(widths[a$col:(a$col + a$span - 1L)])), "\" w:type=\"dxa\"/>",
               if (a$span > 1L) sprintf("<w:gridSpan w:val=\"%d\"/>", a$span),
               merge, if (bottom) border, "</w:tcPr>",
               if (!is.null(cell) && length(cell$xml)) paste(cell$xml, collapse = "")
               else "<w:p><w:pPr><w:pStyle w:val=\"TableText\"/></w:pPr></w:p>",
               "</w:tc>")
      }, character(1))
      paste0("<w:tr><w:trPr><w:cantSplit/>", if (head) "<w:tblHeader/>", "</w:trPr>",
             paste(cells, collapse = ""), "</w:tr>")
    }, character(1))
    rule <- function(side) sprintf("<w:%s w:val=\"single\" w:sz=\"8\" w:space=\"0\" w:color=\"000000\"/>", side)
    c(tb$before,
      paste0("<w:tbl><w:tblPr><w:tblStyle w:val=\"Table\"/>",
             sprintf("<w:tblW w:w=\"%d\" w:type=\"dxa\"/>", as.integer(round(sum(widths)))),
             "<w:tblBorders>", rule("top"), rule("bottom"), "</w:tblBorders>",
             "<w:tblLayout w:type=\"autofit\"/></w:tblPr><w:tblGrid>",
             paste(sprintf("<w:gridCol w:w=\"%d\"/>", as.integer(round(widths))), collapse = ""),
             "</w:tblGrid>", paste(row_xml, collapse = ""), "</w:tbl>"))
  }

  for (tok in tokens) {
    if (!startsWith(tok, "<")) {
      add_text(tok)
      next
    }
    if (startsWith(tok, "<!") || startsWith(tok, "<?")) next
    closing <- startsWith(tok, "</")
    tag <- tolower(sub("^</?\\s*([a-zA-Z0-9]+).*$", "\\1", tok))
    if (!grepl("^[a-z0-9]+$", tag)) next

    if (closing) {
      idx <- which(open_tags() == tag)
      if (!length(idx)) next
      idx <- max(idx)
      el <- st$stack[[idx]]
      was_skip <- skipping()
      if (!was_skip && tag %in% blocks) flush()
      if (!was_skip) {
        if (tag %in% c("td", "th") && !is.null(st$table$cell)) {
          st$table$row$cells[[length(st$table$row$cells) + 1L]] <- st$table$cell
          st$table$cell <- NULL
        } else if (tag == "tr" && !is.null(st$table$row)) {
          st$table$rows[[length(st$table$rows) + 1L]] <- st$table$row
          st$table$row <- NULL
        } else if (tag == "thead" && !is.null(st$table)) {
          st$table$in_head <- FALSE
        } else if (tag == "table" && !is.null(st$table)) {
          xml <- table_xml(st$table)
          st$table <- el$outer_table
          for (x in xml) emit(x)
        } else if (tag %in% c("ul", "ol") && length(st$lists)) {
          st$lists[[length(st$lists)]] <- NULL
        }
      }
      st$stack <- st$stack[seq_len(idx - 1L)]
      next
    }

    cls <- strsplit(sframe_html_attr(tok, "class"), "\\s+")[[1]]
    if (skipping()) {
      if (!(tag %in% void)) st$stack[[length(st$stack) + 1L]] <- list(tag = tag, class = cls, skip = TRUE)
      next
    }
    skip <- tag %in% skip_tag || any(cls %in% skip_class)
    # A paragraph that opens a list item carries on its line.
    if (tag == "p" && !skip && !is.null(st$para) && identical(st$para$style, "ListItem") &&
        isTRUE(st$para$lead)) {
      st$stack[[length(st$stack) + 1L]] <- list(tag = tag, class = cls, skip = FALSE)
      next
    }
    if (tag %in% blocks) flush()
    if (tag == "br") {
      if (is.null(st$para)) open_para(implicit_style())
      run(br = TRUE)
      next
    }
    if (tag == "img") {
      add_image(tok)
      next
    }
    if (tag %in% void) next
    el <- list(tag = tag, class = cls, skip = skip)
    if (!skip) {
      if (tag == "h1") open_para("Title")
      else if (tag %in% c("h2", "h3", "h4", "h5", "h6")) {
        level <- min(match(tag, c("h2", "h3", "h4", "h5", "h6")), 4L)
        open_para(paste0("Heading", level), page_break = "sf-new-page" %in% cls)
      } else if (tag == "p") {
        style <- if ("tbl-note" %in% cls) "TableNote" else "BodyText"
        open_para(style)
      } else if (tag == "caption") {
        open_para("TableCaption", keep_next = TRUE)
      } else if (tag == "figcaption") {
        open_para("ImageCaption", keep_next = TRUE)
      } else if (tag == "div" && "csl-entry" %in% cls) {
        open_para("Bibliography")
      } else if (tag == "pre") {
        open_para("SourceCode")
      } else if (tag %in% c("ul", "ol")) {
        start <- suppressWarnings(as.integer(sframe_html_attr(tok, "start")))
        st$lists[[length(st$lists) + 1L]] <- list(type = tag, n = if (is.na(start)) 1L else start)
      } else if (tag == "li") {
        depth <- max(length(st$lists), 1L)
        open_para("ListItem", ind = sprintf("<w:ind w:left=\"%d\" w:hanging=\"360\"/>", 360L + 360L * depth))
        lst <- if (length(st$lists)) st$lists[[length(st$lists)]] else list(type = "ul", n = 1L)
        st$para$runs <- paste0("<w:r><w:t xml:space=\"preserve\">",
                               if (lst$type == "ol") paste0(lst$n, ". ") else "\u2022 ", "</w:t></w:r>")
        st$para$lead <- TRUE
        if (length(st$lists)) st$lists[[length(st$lists)]]$n <- lst$n + 1L
      } else if (tag == "table") {
        el$outer_table <- st$table
        st$table <- list(rows = list(), before = character(0), in_head = FALSE, row = NULL, cell = NULL)
      } else if (tag == "thead" && !is.null(st$table)) {
        st$table$in_head <- TRUE
      } else if (tag == "tr" && !is.null(st$table)) {
        st$table$row <- list(cells = list(), head = isTRUE(st$table$in_head))
      } else if (tag %in% c("td", "th") && !is.null(st$table)) {
        n_of <- function(a) {
          v <- suppressWarnings(as.integer(sframe_html_attr(tok, a)))
          if (is.na(v) || v < 1L) 1L else v
        }
        if (is.null(st$table$row)) st$table$row <- list(cells = list(), head = isTRUE(st$table$in_head))
        st$table$cell <- list(xml = character(0), text = "", colspan = n_of("colspan"), rowspan = n_of("rowspan"),
                              num = "num" %in% cls, head = tag == "th")
      }
    }
    st$stack[[length(st$stack) + 1L]] <- el
    # A header cell's text is bold, as the HTML page draws it.
    if (!skip && tag == "th") st$stack[[length(st$stack) + 1L]] <- list(tag = "b", class = character(0))
  }
  flush()
  list(xml = paste(st$out, collapse = ""), media = st$media)
}

# Writes the built-in engine's HTML report or plan to `path` as a Word
# document, in base R.
sframe_html_to_docx <- function(html, path, title = NULL) {
  html <- paste(html, collapse = "\n")
  if (is.null(title)) {
    t <- regmatches(html, regexpr("(?s)<title>.*?</title>", html, perl = TRUE))
    title <- if (length(t)) sframe_docx_unescape(gsub("</?title>", "", t)) else "Survey report"
  }
  body <- sframe_html_docx_body(html)
  n_media <- length(body$media)
  ns <- paste0(
    "xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\" ",
    "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\" ",
    "xmlns:wp=\"http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing\" ",
    "xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\" ",
    "xmlns:pic=\"http://schemas.openxmlformats.org/drawingml/2006/picture\"")
  document <- paste0(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n",
    "<w:document ", ns, "><w:body>", body$xml,
    # A4, with 1-inch margins.
    "<w:sectPr><w:pgSz w:w=\"11906\" w:h=\"16838\"/>",
    "<w:pgMar w:top=\"1440\" w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\" w:header=\"708\" w:footer=\"708\" w:gutter=\"0\"/>",
    "</w:sectPr></w:body></w:document>")
  rel <- function(id, type, target)
    sprintf("<Relationship Id=\"%s\" Type=\"http://schemas.openxmlformats.org/%s\" Target=\"%s\"/>", id, type, target)
  rels_open <- "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
  doc_rels <- paste0(rels_open,
    rel("rIdStyles", "officeDocument/2006/relationships/styles", "styles.xml"),
    rel("rIdSettings", "officeDocument/2006/relationships/settings", "settings.xml"),
    paste(vapply(seq_len(n_media), function(i)
      rel(paste0("rIdImage", i), "officeDocument/2006/relationships/image", sprintf("media/image%d.png", i)),
      character(1)), collapse = ""),
    "</Relationships>")
  root_rels <- paste0(rels_open,
    rel("rIdDocument", "officeDocument/2006/relationships/officeDocument", "word/document.xml"),
    rel("rIdCore", "package/2006/relationships/metadata/core-properties", "docProps/core.xml"),
    "</Relationships>")
  wml <- "application/vnd.openxmlformats-officedocument.wordprocessingml"
  types <- paste0(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n",
    "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">",
    "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/>",
    "<Default Extension=\"xml\" ContentType=\"application/xml\"/>",
    "<Default Extension=\"png\" ContentType=\"image/png\"/>",
    "<Override PartName=\"/word/document.xml\" ContentType=\"", wml, ".document.main+xml\"/>",
    "<Override PartName=\"/word/styles.xml\" ContentType=\"", wml, ".styles+xml\"/>",
    "<Override PartName=\"/word/settings.xml\" ContentType=\"", wml, ".settings+xml\"/>",
    "<Override PartName=\"/docProps/core.xml\" ContentType=\"application/vnd.openxmlformats-package.core-properties+xml\"/>",
    "</Types>")
  settings <- paste0(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n",
    "<w:settings xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\">",
    "<w:defaultTabStop w:val=\"720\"/>",
    "<w:compat><w:compatSetting w:name=\"compatibilityMode\" w:uri=\"http://schemas.microsoft.com/office/word\" w:val=\"15\"/></w:compat>",
    "</w:settings>")
  core <- paste0(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n",
    "<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/package/2006/metadata/core-properties\" ",
    "xmlns:dc=\"http://purl.org/dc/elements/1.1/\">",
    "<dc:title>", sframe_xml_escape(title), "</dc:title><dc:creator>surveyframe</dc:creator>",
    "</cp:coreProperties>")
  files <- list(
    "[Content_Types].xml" = types,
    "_rels/.rels" = root_rels,
    "docProps/core.xml" = core,
    "word/document.xml" = document,
    "word/styles.xml" = sframe_docx_styles(),
    "word/settings.xml" = settings,
    "word/_rels/document.xml.rels" = doc_rels)
  for (i in seq_len(n_media)) files[[sprintf("word/media/image%d.png", i)]] <- body$media[[i]]
  sframe_zip_write(path, files)
}
