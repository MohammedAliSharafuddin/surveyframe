# tests/testthat/test-text-links-dropped.R
#
# A web or email address typed in an open answer was cut by punctuation
# stripping into "https", "www", "com" and the parts of a name, which then
# filled a term frequency table. Both kinds of address are removed first.

test_that("web and email addresses do not become words", {
  txt <- c("Booked through https://www.example-hotels.com/offers?x=1 and it was easy",
           "Send the receipt to jo.bloggs@example.com please",
           "See www.example.org for the menu, very easy",
           "Easy booking and friendly staff")
  tf <- sframe_term_frequency(txt)
  words <- tf$term
  for (w in c("https", "www", "com", "org", "example", "hotels", "offers", "jo", "bloggs"))
    expect_false(w %in% words, info = w)
  expect_true("easy" %in% words)
  expect_identical(tf$n[tf$term == "easy"], 3L)
})

test_that("cleaning drops the addresses and keeps the rest of the answer", {
  d <- data.frame(c1 = c("Write to a.b@uni.edu or visit http://x.org/y", "fine"))
  out <- sframe_clean_text(d, "c1")
  expect_identical(as.character(out), c("write to or visit", "fine"))
  kept <- sframe_clean_text(d, "c1", remove_punct = FALSE)
  expect_match(kept[1], "a.b@uni.edu", fixed = TRUE)
})
