# tests/testthat/test-mcda-report-similarity.R
# 2 reports of the same MCDA method on 2 different datasets share no run of
# 12 or more words of prose once their numbers and names are masked. The
# generic explanation of each method lives on its page on surveyframe.org,
# so a report carries only what its own data says, and 2 theses using the
# same method do not repeat each other's notes word for word.

test_that("no 2 reports of an MCDA method share 12 words of prose", {
  skip_on_cran()
  skip_if(is.null(similarity_hotel()), "the hotel supplier fixture is not installed")
  for (m in SIMILARITY_METHODS) {
    run <- similarity_for_method(m)
    expect_true(run$length < 12,
                info = sprintf("%s shares %d words: %s", m, run$length, run$words))
  }
})

test_that("a shared run stops at a masked number or name", {
  a <- similarity_tokens("the weights of 12 respondents to Cost were declared", "Cost")
  b <- similarity_tokens("the weights of 30 respondents to Price were declared", "Price")
  expect_identical(similarity_longest_run(a, b)$length, 3L)
  expect_identical(similarity_longest_run(a, b)$words, "the weights of")
})
