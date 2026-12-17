# tests/testthat/test-studio-phone-save-state.R
#
# On a phone the Design head hid the save state with display none, so after
# Save to Studio a phone user had no sign the save worked. It now shows as a
# dot and 1 word, Saved or Unsaved, from a data-short attribute, while the
# full text stays for screen readers and wide screens.

test_that("the save state carries a short word for a phone", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(src, 'id = "design_saved", class = "hint design-save-state", `data-short` = "Saved"',
               fixed = TRUE)
  expect_match(src, 'id = "design_unsaved", class = "hint design-save-state", `data-short` = "Unsaved"',
               fixed = TRUE)
  # The full text stays in the element, for screen readers and wide screens.
  expect_match(src, '`data-short` = "Saved",\n                    "Saved"),', fixed = TRUE)
  expect_match(src, 'style = "display: none;", "Unsaved changes"),', fixed = TRUE)
})

test_that("on a phone the save state shows as a dot and its short word, not hidden", {
  src <- sframe_installed_text("inst", "shiny", "app.R")
  phone <- studio_css_media_block(src, "@media (max-width: 599px) {")
  expect_false(is.na(phone))
  expect_false(grepl("#screen-design .design-save-state { display: none", phone, fixed = TRUE))
  expect_match(phone, "#screen-design .design-save-state { display: inline-flex;", fixed = TRUE)
  # The text node is set to 0 size, so it stays in the accessibility tree,
  # and the short word is drawn after it, with no text of its own to read.
  expect_match(phone, "min-width: 60px; font-size: 0;", fixed = TRUE)
  expect_match(phone, "#screen-design .design-save-state::after { content: attr(data-short); content: attr(data-short) / '';",
               fixed = TRUE)
  expect_match(phone, "#screen-design .design-save-state::before { content: '';", fixed = TRUE)
  expect_match(phone, "#design_unsaved.design-save-state::before { background: var(--sf-warning-ink); }", fixed = TRUE)
  # The builder's dirty message still toggles the 2 states, so the dot and
  # its word follow each save.
  expect_match(src, "$('#design_unsaved').toggle(d.dirty === true);", fixed = TRUE)
  expect_match(src, "$('#design_saved').toggle(d.dirty !== true);", fixed = TRUE)
})

test_that("a new questionnaire with nothing in it does not read Saved on a phone", {
  # The builder labels an empty new questionnaire No changes, but the phone
  # word stayed Saved, so a phone said Saved for work never saved (finding
  # 81). The short word now follows the builder's label.
  src <- sframe_installed_text("inst", "shiny", "app.R")
  expect_match(src, "$('#design_saved').attr('data-short', d.label === 'No changes' ? 'No changes' : 'Saved');",
               fixed = TRUE)
})
