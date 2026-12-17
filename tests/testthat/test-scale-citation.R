# tests/testthat/test-scale-citation.R
#
# A scale can cite the source it was adapted from. The link is the
# reference's cited_by target "scale:<id>", which the .sframe format
# already holds, so the scale dialog sets it and the plan prints it beside
# the scale. The builder runs under V8 (helper-v8-builder.R).

davis <- function(cited_by = "instrument") {
  sframe_reference("davis_1989", type = "article-journal", author = "Davis, F. D.",
                   year = 1989, title = "Perceived usefulness, perceived ease of use, and user acceptance of information technology",
                   container = "MIS Quarterly", volume = "13", issue = "3",
                   pages = "319-340", cited_by = cited_by)
}
venkatesh <- function() {
  sframe_reference("venkatesh_2003", type = "article-journal",
                   author = c("Venkatesh, V.", "Morris, M. G."), year = 2003,
                   title = "User acceptance of information technology",
                   container = "MIS Quarterly", cited_by = "instrument")
}

scale_instrument <- function(cited_by = "instrument") {
  sframe_instrument(
    "Usefulness", version = "1.0.0",
    components = list(
      sframe_choice_set("agree", as.character(1:5),
                        c("Strongly disagree", "Disagree", "Neutral", "Agree", "Strongly agree")),
      sframe_item("pu1", "Using the system improves my work.", type = "likert", choice_set = "agree"),
      sframe_item("pu2", "Using the system saves me time.", type = "likert", choice_set = "agree"),
      sframe_scale("pu", "Perceived usefulness", items = c("pu1", "pu2")),
      davis(cited_by), venkatesh()))
}

scales_table <- function(ins) {
  blocks <- surveyframe:::sframe_plan_blocks(ins)
  Filter(function(b) identical(b$type, "table") &&
           identical(b$caption, "Scales and how they are scored"), blocks)[[1]]$df
}

test_that("the plan prints a scale's source beside it", {
  df <- scales_table(scale_instrument(c("instrument", "scale:pu")))
  expect_identical(names(df)[length(df)], "Source")
  expect_identical(df$Source, "(Davis, 1989)")
  expect_false("Source" %in% names(scales_table(scale_instrument())))
})

test_that("the scale dialog has a source field listing the references", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, "<label class=\"fl\" for=\"sc-src\">Source</label>", fixed = TRUE)
  expect_match(src, "<select id=\"sc-src\">", fixed = TRUE)
  ctx <- builder_context()
  builder_open(ctx, scale_instrument())
  ctx$call("openScaleModal")
  opts <- ctx$get("document.getElementById('sc-src').innerHTML")
  expect_match(opts, "<option value=\"\">None</option>", fixed = TRUE)
  expect_match(opts, "<option value=\"davis_1989\">", fixed = TRUE)
  expect_match(opts, "<option value=\"venkatesh_2003\">", fixed = TRUE)
})

# The scale pu is already defined, so it is saved again through Edit. A new
# scale under its id would ask before replacing it.
save_scale_with <- function(ctx, source) {
  ctx$call("openScaleModal", "pu")
  ctx$eval("document.getElementById('sc-id').value = 'pu';
            document.getElementById('sc-lbl').value = 'Perceived usefulness';
            __registerSelector('#scItemCBs input:checked', [__mkControl('pu1'), __mkControl('pu2')]);")
  ctx$eval(sprintf("document.getElementById('sc-src').value = '%s';", source))
  ctx$call("saveScale")
}

cited_by_of <- function(ins, id) {
  refs <- ins$references
  unlist(refs[[which(vapply(refs, function(r) r$id, character(1)) == id)]]$cited_by)
}

test_that("a source chosen in the dialog survives the round trip", {
  ctx <- builder_context()
  builder_open(ctx, scale_instrument())
  save_scale_with(ctx, "davis_1989")
  path <- builder_save(ctx)
  back <- read_sframe(path)
  expect_true("scale:pu" %in% cited_by_of(back, "davis_1989"))
  expect_true("instrument" %in% cited_by_of(back, "davis_1989"))
  expect_false("scale:pu" %in% cited_by_of(back, "venkatesh_2003"))
  # Through write_sframe() and read_sframe() again, the link holds.
  again <- tempfile(fileext = ".sframe")
  write_sframe(back, again)
  expect_true("scale:pu" %in% cited_by_of(read_sframe(again), "davis_1989"))
  expect_identical(scales_table(back)$Source, "(Davis, 1989)")
})

test_that("another source moves the link, and None leaves it as it is", {
  ctx <- builder_context()
  builder_open(ctx, scale_instrument(c("instrument", "scale:pu")))
  save_scale_with(ctx, "venkatesh_2003")
  back <- read_sframe(builder_save(ctx))
  expect_false("scale:pu" %in% cited_by_of(back, "davis_1989"))
  expect_true("scale:pu" %in% cited_by_of(back, "venkatesh_2003"))
  save_scale_with(ctx, "")
  back <- read_sframe(builder_save(ctx))
  expect_true("scale:pu" %in% cited_by_of(back, "venkatesh_2003"))
})
