# data-raw/make_apa_reference_docs.R
#
# Builds inst/templates/apa-reference.docx and apa-reference.odt, the
# reference documents Quarto styles a Word or OpenDocument report with
# Each starts from pandoc's own default reference
# document, so every style pandoc writes exists, and sets APA 7: Times New
# Roman 12 throughout, black text, double spacing, a half-inch first-line
# indent in body text, level 1 headings centred and bold, level 2 bold,
# level 3 bold italic, and tables single-spaced.
#
# Run from the package root with Quarto and the zip command on the PATH:
#   Rscript data-raw/make_apa_reference_docs.R

quarto <- Sys.which("quarto")
stopifnot(nzchar(quarto), nzchar(Sys.which("zip")))
out_dir <- file.path("inst", "templates")

default_doc <- function(ext) {
  path <- tempfile(fileext = paste0(".", ext))
  status <- system2(quarto, c("pandoc", "-o", shQuote(path),
                              "--print-default-data-file", paste0("reference.", ext)))
  stopifnot(identical(status, 0L), file.exists(path))
  path
}

unpack <- function(path) {
  dir <- tempfile("refdoc-")
  utils::unzip(path, exdir = dir)
  dir
}

# mimetype first and stored, as OpenDocument requires, and harmless in docx.
repack <- function(dir, dest) {
  dest <- file.path(normalizePath(dirname(dest)), basename(dest))
  unlink(dest)
  old <- setwd(dir)
  on.exit(setwd(old), add = TRUE)
  if (file.exists("mimetype")) system2("zip", c("-X", "-0", "-q", shQuote(dest), "mimetype"))
  files <- setdiff(list.files(".", recursive = TRUE, all.files = TRUE), "mimetype")
  system2("zip", c("-X", "-q", shQuote(dest), shQuote(files)))
}

read_text <- function(path) paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
write_text <- function(text, path) writeLines(text, path, useBytes = TRUE)

# Word ----------------------------------------------------------------------
tnr_w <- "<w:rFonts w:ascii=\"Times New Roman\" w:hAnsi=\"Times New Roman\" w:eastAsia=\"Times New Roman\" w:cs=\"Times New Roman\" />"
double_w <- "<w:spacing w:before=\"0\" w:after=\"0\" w:line=\"480\" w:lineRule=\"auto\" />"

edit_w_style <- function(xml, id, f) {
  pattern <- sprintf("(?s)<w:style [^>]*w:styleId=\"%s\">.*?</w:style>", id)
  m <- regexpr(pattern, xml, perl = TRUE)
  stopifnot(m > 0)
  block <- regmatches(xml, m)
  regmatches(xml, m) <- f(block)
  xml
}
set_w_spacing <- function(block, spacing) {
  if (grepl("<w:spacing [^>]*/>", block)) sub("<w:spacing [^>]*/>", spacing, block)
  else sub("<w:pPr>", paste0("<w:pPr>", spacing), block, fixed = TRUE)
}
add_w_ppr <- function(block, tag) {
  if (grepl("<w:pPr>", block, fixed = TRUE)) sub("</w:pPr>", paste0(tag, "</w:pPr>"), block, fixed = TRUE)
  else sub("(<w:style [^>]*>)", paste0("\\1<w:pPr>", tag, "</w:pPr>"), block, perl = TRUE)
}
add_w_rpr <- function(block, tags) {
  block <- gsub("<w:b ?/>|<w:bCs ?/>|<w:i ?/>|<w:iCs ?/>", "", block)
  if (grepl("<w:rPr>", block, fixed = TRUE)) sub("<w:rPr>", paste0("<w:rPr>", tags), block, fixed = TRUE)
  else sub("</w:style>", paste0("<w:rPr>", tags, "</w:rPr></w:style>"), block, fixed = TRUE)
}

docx_dir <- unpack(default_doc("docx"))
sty_path <- file.path(docx_dir, "word", "styles.xml")
xml <- read_text(sty_path)
xml <- gsub("<w:rFonts [^>]*/>", tnr_w, xml)
xml <- gsub("<w:sz w:val=\"[0-9]+\" ?/>", "<w:sz w:val=\"24\" />", xml)
xml <- gsub("<w:szCs w:val=\"[0-9]+\" ?/>", "<w:szCs w:val=\"24\" />", xml)
xml <- gsub("<w:color [^>]*/>", "", xml)
xml <- sub("<w:spacing w:after=\"200\" />", double_w, xml, fixed = TRUE)
for (id in c("BodyText", "FirstParagraph")) {
  xml <- edit_w_style(xml, id, function(b) add_w_ppr(set_w_spacing(b, double_w), "<w:ind w:firstLine=\"720\" />"))
}
# Table cells and tight lists: single-spaced with no first-line indent. Compact
# is based on Body Text, and inherited its 0.5-inch indent, which in a narrow
# landscape column put a cell's first character on a line of its own.
xml <- edit_w_style(xml, "Compact", function(b) {
  add_w_ppr(set_w_spacing(b, "<w:spacing w:before=\"0\" w:after=\"0\" w:line=\"240\" w:lineRule=\"auto\" />"),
            "<w:ind w:firstLine=\"0\" />")
})
for (id in c("Title", "Subtitle", "Author", "Date", "Heading1")) {
  xml <- edit_w_style(xml, id, function(b) add_w_ppr(set_w_spacing(b, double_w), "<w:jc w:val=\"center\" />"))
}
for (id in c("Title", "Heading1", "Heading2")) {
  xml <- edit_w_style(xml, id, function(b) add_w_rpr(b, "<w:b /><w:bCs />"))
}
xml <- edit_w_style(xml, "Heading3", function(b) add_w_rpr(b, "<w:b /><w:bCs /><w:i /><w:iCs />"))
for (id in c("Heading2", "Heading3", "Heading4", "Heading5")) {
  xml <- edit_w_style(xml, id, function(b) set_w_spacing(b, double_w))
}
# 18 points above a level-3 heading, each research question in a report,
# so one analysis ends before the next begins.
xml <- edit_w_style(xml, "Heading3", function(b)
  set_w_spacing(b, sub("w:before=\"0\"", "w:before=\"360\"", double_w, fixed = TRUE)))
# Captions above the float, flush left and upright, kept with what follows.
for (id in c("Caption", "TableCaption", "ImageCaption")) {
  xml <- edit_w_style(xml, id, function(b) {
    b <- gsub("<w:i ?/>|<w:iCs ?/>", "", b)
    add_w_ppr(set_w_spacing(b, double_w), "<w:keepNext />")
  })
}
# Code single-spaced in a monospaced face at 12 point, the body's size: it
# took the body's double spacing and Times New Roman, so a 6-line block
# filled a third of a page and its columns did not line up. pandoc writes
# Source Code paragraphs and Verbatim Char runs, and adds Source Code itself
# only when the reference document lacks it.
mono_w <- "<w:rFonts w:ascii=\"Courier New\" w:hAnsi=\"Courier New\" w:eastAsia=\"Courier New\" w:cs=\"Courier New\" />"
xml <- edit_w_style(xml, "VerbatimChar", function(b) {
  b <- sub("<w:rFonts [^>]*/>", mono_w, b)
  gsub("<w:sz w:val=\"[0-9]+\" ?/>", "<w:sz w:val=\"24\" />", b)
})
if (!grepl("w:styleId=\"SourceCode\"", xml, fixed = TRUE)) {
  xml <- sub("</w:styles>", paste0(
    "<w:style w:type=\"paragraph\" w:customStyle=\"1\" w:styleId=\"SourceCode\">",
    "<w:name w:val=\"Source Code\" /><w:basedOn w:val=\"Normal\" /><w:link w:val=\"VerbatimChar\" />",
    "<w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"240\" w:lineRule=\"auto\" />",
    "<w:ind w:firstLine=\"0\" /><w:shd w:val=\"clear\" w:fill=\"f1f3f5\" /></w:pPr>",
    "<w:rPr>", mono_w, "<w:sz w:val=\"24\" /><w:szCs w:val=\"24\" /></w:rPr></w:style></w:styles>"),
    xml, fixed = TRUE)
}
stopifnot(grepl("w:styleId=\"SourceCode\"", xml, fixed = TRUE))
write_text(xml, sty_path)
# A4 portrait with 1-inch margins, stated, so a table set in a landscape
# section (report-tables.lua) has pages of the same size around it. A
# section with no page size took Word's own default.
doc_path <- file.path(docx_dir, "word", "document.xml")
doc <- read_text(doc_path)
a4 <- paste0("<w:pgSz w:w=\"11906\" w:h=\"16838\" />",
             "<w:pgMar w:top=\"1440\" w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\" ",
             "w:header=\"720\" w:footer=\"720\" w:gutter=\"0\" />")
doc <- gsub("<w:pgSz [^>]*/>|<w:pgMar [^>]*/>", "", doc)
if (grepl("<w:sectPr>", doc, fixed = TRUE)) {
  doc <- sub("<w:sectPr>", paste0("<w:sectPr>", a4), doc, fixed = TRUE)
} else if (grepl("<w:sectPr [^>]*>", doc)) {
  doc <- sub("(<w:sectPr [^>]*>)", paste0("\\1", a4), doc)
} else {
  doc <- sub("</w:body>", paste0("<w:sectPr>", a4, "</w:sectPr></w:body>"), doc, fixed = TRUE)
}
stopifnot(grepl("w:w=\"11906\"", doc, fixed = TRUE))
write_text(doc, doc_path)
repack(docx_dir, file.path(out_dir, "apa-reference.docx"))

# OpenDocument --------------------------------------------------------------
odt_dir <- unpack(default_doc("odt"))
sty_path <- file.path(odt_dir, "styles.xml")
xml <- read_text(sty_path)
xml <- gsub("style:font-name=\"Arial\"", "style:font-name=\"Times New Roman\"", xml, fixed = TRUE)
xml <- gsub("fo:font-size=\"[^\"]*\"", "fo:font-size=\"12pt\"", xml)
xml <- gsub("style:font-size-(asian|complex)=\"[^\"]*\"", "style:font-size-\\1=\"12pt\"", xml)
xml <- sub("<style:style style:name=\"Standard\" style:family=\"paragraph\"\\s+style:class=\"text\" />",
           paste0("<style:style style:name=\"Standard\" style:family=\"paragraph\" style:class=\"text\">",
                  "<style:paragraph-properties fo:line-height=\"200%\" fo:margin-top=\"0in\" fo:margin-bottom=\"0in\" />",
                  "<style:text-properties style:font-name=\"Times New Roman\" fo:font-size=\"12pt\" fo:color=\"#000000\" />",
                  "</style:style>"), xml, perl = TRUE)
stopifnot(grepl("fo:line-height=\"200%\"", xml, fixed = TRUE))
odt_style <- function(xml, name, f) {
  pattern <- sprintf("(?s)<style:style style:name=\"%s\".*?</style:style>", name)
  m <- regexpr(pattern, xml, perl = TRUE)
  stopifnot(m > 0)
  regmatches(xml, m) <- f(regmatches(xml, m))
  xml
}
xml <- odt_style(xml, "Text_20_body", function(b)
  sub("<style:paragraph-properties [^>]*/>",
      "<style:paragraph-properties fo:margin-top=\"0in\" fo:margin-bottom=\"0in\" fo:text-indent=\"0.5in\" style:contextual-spacing=\"false\" />",
      b, perl = TRUE))
xml <- odt_style(xml, "Heading", function(b)
  sub("<style:paragraph-properties [^>]*/>",
      "<style:paragraph-properties fo:margin-top=\"0in\" fo:margin-bottom=\"0in\" style:contextual-spacing=\"false\" fo:keep-with-next=\"always\" />",
      b, perl = TRUE))
upright <- function(b) gsub("(fo|style):font-style(-asian|-complex)?=\"italic\"", "", b, perl = TRUE)
xml <- odt_style(xml, "Heading_20_1", function(b)
  sub("<style:text-properties", "<style:paragraph-properties fo:text-align=\"center\" /><style:text-properties",
      upright(b), fixed = TRUE))
xml <- odt_style(xml, "Heading_20_2", upright)
# Table cells single-spaced, 10 point, with no indent. pandoc names the styles and
# defines neither, so cells took Standard's double spacing.
xml <- sub("</office:styles>", paste0(
  "<style:style style:name=\"Table_20_Contents\" style:display-name=\"Table Contents\" ",
  "style:family=\"paragraph\" style:parent-style-name=\"Standard\" style:class=\"extra\">",
  "<style:paragraph-properties fo:line-height=\"100%\" fo:margin-top=\"0.02in\" fo:margin-bottom=\"0.02in\" fo:text-indent=\"0in\" />",
  "<style:text-properties fo:font-size=\"10pt\" style:font-size-asian=\"10pt\" style:font-size-complex=\"10pt\" />",
  "</style:style>",
  "<style:style style:name=\"Table_20_Heading\" style:display-name=\"Table Heading\" ",
  "style:family=\"paragraph\" style:parent-style-name=\"Table_20_Contents\" style:class=\"extra\" />",
  "</office:styles>"), xml, fixed = TRUE)
stopifnot(grepl("Table_20_Contents", xml, fixed = TRUE))
xml <- odt_style(xml, "Caption", upright)
# Code single-spaced at 12 point, as in Word: Preformatted Text took
# Standard's double spacing.
xml <- odt_style(xml, "Preformatted_20_Text", function(b) {
  b <- sub("<style:paragraph-properties ", "<style:paragraph-properties fo:line-height=\"100%\" fo:text-indent=\"0in\" ", b, fixed = TRUE)
  gsub("(fo:font-size|style:font-size-asian|style:font-size-complex)=\"[^\"]*\"", "\\1=\"12pt\"", b, perl = TRUE)
})
# A4 portrait with 1-inch margins, as the Word reference, and a Landscape
# page for a wide table: report-tables.lua starts it with an empty paragraph
# in SF_Landscape and returns with 1 in SF_Portrait.
xml <- sub("fo:page-width=\"[^\"]*\"(\\s+)fo:page-height=\"[^\"]*\"",
           "fo:page-width=\"21cm\"\\1fo:page-height=\"29.7cm\"", xml, perl = TRUE)
stopifnot(grepl("fo:page-width=\"21cm\"", xml, fixed = TRUE))
layout <- regmatches(xml, regexpr("(?s)<style:page-layout style:name=\"Mpm1\">.*?</style:page-layout>", xml, perl = TRUE))
landscape_layout <- sub("style:name=\"Mpm1\"", "style:name=\"MpmLandscape\"", layout, fixed = TRUE)
landscape_layout <- sub("fo:page-width=\"21cm\"(\\s+)fo:page-height=\"29.7cm\"",
                        "fo:page-width=\"29.7cm\"\\1fo:page-height=\"21cm\"", landscape_layout, perl = TRUE)
landscape_layout <- sub("style:print-orientation=\"portrait\"", "style:print-orientation=\"landscape\"",
                        landscape_layout, fixed = TRUE)
xml <- sub("</office:automatic-styles>", paste0(landscape_layout, "</office:automatic-styles>"), xml, fixed = TRUE)
master <- regmatches(xml, regexpr("(?s)<style:master-page style:name=\"Standard\".*?</style:master-page>", xml, perl = TRUE))
landscape_master <- sub("style:name=\"Standard\"", "style:name=\"Landscape\"", master, fixed = TRUE)
landscape_master <- sub("style:page-layout-name=\"Mpm1\"", "style:page-layout-name=\"MpmLandscape\"",
                        landscape_master, fixed = TRUE)
xml <- sub("</office:master-styles>", paste0(landscape_master, "</office:master-styles>"), xml, fixed = TRUE)
switch_styles <- paste0(
  "<style:style style:name=\"SF_Landscape\" style:family=\"paragraph\" style:parent-style-name=\"Standard\" style:master-page-name=\"Landscape\">",
  "<style:paragraph-properties fo:line-height=\"100%\" /><style:text-properties fo:font-size=\"2pt\" /></style:style>",
  "<style:style style:name=\"SF_Portrait\" style:family=\"paragraph\" style:parent-style-name=\"Standard\" style:master-page-name=\"Standard\">",
  "<style:paragraph-properties fo:line-height=\"100%\" /><style:text-properties fo:font-size=\"2pt\" /></style:style>")
xml <- sub("</office:styles>", paste0(switch_styles, "</office:styles>"), xml, fixed = TRUE)
stopifnot(grepl("MpmLandscape", xml, fixed = TRUE), grepl("SF_Portrait", xml, fixed = TRUE))
write_text(xml, sty_path)
repack(odt_dir, file.path(out_dir, "apa-reference.odt"))

cat("Wrote", file.path(out_dir, c("apa-reference.docx", "apa-reference.odt")), sep = "\n")
