# tests/testthat/test-builder-language-placeholders.R
#
# SurveyBuilder's boxes for the submit and start labels, the welcome page and
# the thank-you message are empty when nothing is set. Each shows, as its
# placeholder, the wording respondents will see, taken from the survey page's
# own language table for the survey's language. A new survey stores none of
# that wording, and a survey that already holds its own text keeps it.

# Arabic strings, written as escapes so this file stays ASCII.
ph_ar_submit  <- "إرسال"
ph_ar_start   <- "بدء الاستبيان"
ph_ar_thanks  <- "شكرًا لمشاركتك."
ph_ar_consent <- paste0("قرأتُ المعلومات ",
                        "أعلاه وأوافق على ",
                        "المشاركة.")

# The stub page holds no template, so the builder's inlined copy is given to
# it as the page would.
ph_builder <- function() {
  ctx <- builder_context()
  lines <- readLines(system.file("builder", "survey_builder.html",
                                 package = "surveyframe"),
                     warn = FALSE, encoding = "UTF-8")
  from <- grep('id="staticSurveyTpl"', lines, fixed = TRUE)
  to <- grep("STATIC_TEMPLATE_END", lines, fixed = TRUE)
  ctx$assign("__tpl", paste(lines[(from + 1):(to - 2)], collapse = "\n"))
  ctx$eval("document.getElementById('staticSurveyTpl').textContent = __tpl;")
  ctx
}

# Written and read back, so its content hash is the one a saved file holds.
ph_instrument <- function(languages = "en", render = list(theme = "#2563eb")) {
  inst <- sframe_instrument("Visitor study", components = list(
    sframe_item("q1", "How was your visit?", type = "text")))
  inst$meta$languages <- languages
  inst$render <- render
  src <- tempfile(fileext = ".sframe")
  on.exit(unlink(src))
  write_sframe(inst, src, new_instrument = TRUE)
  read_sframe(src, validate = FALSE)
}

ph_field <- function(ctx, id) {
  list(value = ctx$eval(sprintf("document.getElementById('%s').value", id)),
       placeholder = ctx$eval(sprintf("document.getElementById('%s').placeholder||''", id)))
}

test_that("a new survey stores no welcome, button or thank-you wording", {
  ctx <- builder_context()
  r <- ctx$get("S.render")
  expect_null(r$submit_label)
  expect_null(r$welcome$title)
  expect_null(r$welcome$intro_text)
  expect_null(r$welcome$consent_text)
  expect_null(r$welcome$start_label)
  expect_null(r$thankyou$message)
})

test_that("an English survey shows empty boxes with English placeholders", {
  ctx <- ph_builder()
  builder_open(ctx, ph_instrument("en"))
  ctx$call("openSettings")
  expect_identical(ph_field(ctx, "s-submit"), list(value = "", placeholder = "Submit"))
  ctx$call("selItem", "__welcome")
  expect_identical(ph_field(ctx, "s-wsl"), list(value = "", placeholder = "Start Survey"))
  expect_identical(ph_field(ctx, "s-wc"),
                   list(value = "", placeholder = "I have read and consent to participate."))
  # The welcome title falls back to the survey title on the page.
  expect_identical(ph_field(ctx, "s-wt"), list(value = "", placeholder = "Visitor study"))
  expect_identical(ph_field(ctx, "s-wi")$value, "")
  expect_true(nzchar(ph_field(ctx, "s-wi")$placeholder))
  ctx$call("selItem", "__thankyou")
  expect_identical(ph_field(ctx, "s-tym"),
                   list(value = "", placeholder = "Thank you for participating."))
})

test_that("an Arabic survey shows its placeholders in Arabic", {
  ctx <- ph_builder()
  builder_open(ctx, ph_instrument("ar"))
  ctx$call("openSettings")
  expect_identical(ph_field(ctx, "s-submit"), list(value = "", placeholder = ph_ar_submit))
  ctx$call("selItem", "__welcome")
  expect_identical(ph_field(ctx, "s-wsl"), list(value = "", placeholder = ph_ar_start))
  expect_identical(ph_field(ctx, "s-wc"), list(value = "", placeholder = ph_ar_consent))
  # The introduction's example is Arabic too, with no Latin letter in it.
  expect_false(grepl("[A-Za-z]", ph_field(ctx, "s-wi")$placeholder))
  ctx$call("selItem", "__thankyou")
  expect_identical(ph_field(ctx, "s-tym"), list(value = "", placeholder = ph_ar_thanks))
})

test_that("the placeholders follow a change of language", {
  ctx <- ph_builder()
  builder_open(ctx, ph_instrument("en"))
  ctx$call("openSettings")
  # Typing a language code rewords the submit box at once.
  ctx$eval("document.getElementById('s-lang').value = 'ar-EG'; langPlaceholders('ar-EG');")
  expect_identical(ph_field(ctx, "s-submit")$placeholder, ph_ar_submit)
  ctx$call("saveSettings")
  expect_identical(ctx$get("S.meta.languages"), "ar-EG")
  expect_null(ctx$get("S.render")$submit_label)
  ctx$call("selItem", "__welcome")
  expect_identical(ph_field(ctx, "s-wsl")$placeholder, ph_ar_start)
  # The Language box calls it as it changes.
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_match(src, 'id="s-lang" oninput="langPlaceholders(this.value)"', fixed = TRUE)
})

test_that("an open welcome page rewords when the language is saved", {
  ctx <- ph_builder()
  builder_open(ctx, ph_instrument("en"))
  ctx$call("selItem", "__welcome")
  expect_identical(ph_field(ctx, "s-wsl")$placeholder, "Start Survey")
  ctx$call("openSettings")
  ctx$eval("document.getElementById('s-lang').value = 'ar';")
  ctx$call("saveSettings")
  expect_identical(ph_field(ctx, "s-wsl")$placeholder, ph_ar_start)
  expect_identical(ph_field(ctx, "s-wc")$placeholder, ph_ar_consent)
})

test_that("boxes left empty store nothing, and saved text stays as it was", {
  ctx <- ph_builder()
  ins <- ph_instrument("ar")
  builder_open(ctx, ins)
  ctx$call("selItem", "__welcome")
  for (id in c("s-wt", "s-wi", "s-wc", "s-wsl")) ctx$call("updScreen", id)
  ctx$call("selItem", "__thankyou")
  ctx$call("updScreen", "s-tym")
  ctx$call("openSettings")
  ctx$call("saveSettings")
  back <- read_sframe(builder_save(ctx), validate = FALSE)
  expect_identical(sframe_content_hash(back), sframe_content_hash(ins))
  expect_null(back$render$welcome)
  expect_null(back$render$thankyou)
  expect_null(back$render$submit_label)

  own <- ph_instrument("ar", render = list(
    theme = "#2563eb", submit_label = "Send",
    welcome = list(title = "Hello", intro_text = "About the study.",
                   consent_text = "I agree.", start_label = "Go"),
    thankyou = list(message = "Thanks a lot.")))
  ctx2 <- ph_builder()
  builder_open(ctx2, own)
  ctx2$call("openSettings")
  expect_identical(ph_field(ctx2, "s-submit")$value, "Send")
  ctx2$call("selItem", "__welcome")
  expect_identical(ph_field(ctx2, "s-wt")$value, "Hello")
  expect_identical(ph_field(ctx2, "s-wi")$value, "About the study.")
  expect_identical(ph_field(ctx2, "s-wc")$value, "I agree.")
  expect_identical(ph_field(ctx2, "s-wsl")$value, "Go")
  ctx2$call("selItem", "__thankyou")
  expect_identical(ph_field(ctx2, "s-tym")$value, "Thanks a lot.")
  back2 <- read_sframe(builder_save(ctx2), validate = FALSE)
  expect_identical(sframe_content_hash(back2), sframe_content_hash(own))
})

test_that("the builder fills no English default into the boxes", {
  src <- sframe_installed_text("inst", "builder", "survey_builder.html")
  expect_false(grepl("r.submit_label||'Submit'", src, fixed = TRUE))
  expect_false(grepl("w.start_label||'Start Survey'", src, fixed = TRUE))
  expect_false(grepl("ty.message||'Thank you for participating.'", src, fixed = TRUE))
  expect_false(grepl("return v||'Start Survey';", src, fixed = TRUE))
  expect_false(grepl("title:'Welcome to this survey'", src, fixed = TRUE))
})
