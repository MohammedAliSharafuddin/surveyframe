# tests/testthat/test-text-language-faults.R
# The 8 text-analysis faults reproduced on a laptop check of 0.4.4: curly
# apostrophes, composed and decomposed letters, zero-width joiners, the
# English sentiment list on other languages, negation, phrases in term
# context, topic models on too little text, and English stop words on other
# languages. Each test failed before its fix.

text_fault_instrument <- function(language = "en") {
  sframe_instrument(
    title = "Text faults",
    languages = language,
    components = list(
      sframe_item("comments", "Any comments?", type = "textarea")
    )
  )
}

test_that("fault 1: a curly or modifier apostrophe inside a word keeps the word whole", {
  for (apo in c("\u2019", "\u2018", "\u02BC")) {
    toks <- .sframe_tokenise(paste0("I don", apo, "t like it"), stop_words = character(0))[[1]]
    expect_identical(toks, c("i", "don't", "like", "it"))
  }
  cleaned <- sframe_clean_text(data.frame(t = "It wasn\u2019t clean", stringsAsFactors = FALSE), "t")
  expect_identical(as.character(cleaned), "it wasn't clean")
  # The English stop-word list holds "wasn't", so a curly apostrophe now
  # meets it the way a straight one does.
  freq <- sframe_term_frequency(c("it wasn\u2019t clean", "it wasn't clean"))
  expect_identical(freq$term, "clean")
  # A curly quote around a word is still quoting, and is stripped.
  expect_identical(.sframe_tokenise("\u2018great\u2019 stay", stop_words = character(0))[[1]],
                   c("great", "stay"))
})

test_that("fault 2: composed and decomposed letters count as the same term", {
  composed <- "caf\u00e9 cr\u00e8me"
  decomposed <- "cafe\u0301 cre\u0300me"
  freq <- sframe_term_frequency(c(composed, decomposed), stop_words = character(0))
  expect_setequal(freq$term, c("caf\u00e9", "cr\u00e8me"))
  expect_identical(freq$n, c(2L, 2L))
  # Vietnamese stacks 2 marks on 1 letter, in either order of typing.
  viet <- sframe_term_frequency(c("vi\u1EC7t", "vie\u0323\u0302t", "vie\u0302\u0323t"),
                                stop_words = character(0))
  expect_identical(viet$term, "vi\u1EC7t")
  expect_identical(viet$n, 3L)
  # Greek and Cyrillic too.
  expect_identical(sframe_term_frequency(c("\u03AC", "\u03B1\u0301"), stop_words = character(0))$n, 2L)
  expect_identical(sframe_term_frequency(c("\u0439", "\u0438\u0306"), stop_words = character(0))$n, 2L)
})

test_that("fault 3: zero-width non-joiner and joiner stay inside the word", {
  persian <- "\u0645\u06CC\u200C\u062E\u0648\u0627\u0647\u0645"
  toks <- .sframe_tokenise(paste(persian, "\u0628\u0631\u0648\u0645"), stop_words = character(0))[[1]]
  expect_identical(toks, c(persian, "\u0628\u0631\u0648\u0645"))
  malayalam <- "\u0D28\u0D4D\u200D"
  expect_identical(.sframe_tokenise(malayalam, stop_words = character(0))[[1]], malayalam)
  cleaned <- sframe_clean_text(data.frame(t = persian, stringsAsFactors = FALSE), "t")
  expect_identical(as.character(cleaned), persian)
  # A joiner standing alone between spaces is not a word.
  expect_identical(.sframe_tokenise("a \u200C b", stop_words = character(0))[[1]], c("a", "b"))
})

test_that("fault 4: no English sentiment scores for a questionnaire in another language", {
  skip_if_not_installed("tidytext")
  german <- rep(c("Die Zimmer waren sauber", "Das Personal war freundlich",
                  "Die Lage ist gut", "Das Essen war kalt", "Wir kommen wieder"), 3)
  res <- sframe_run_tidy_sentiment(data.frame(comments = german, stringsAsFactors = FALSE),
                                   list(item = "comments"), list(), text_fault_instrument("de"))
  expect_match(res$error, "English", fixed = TRUE)
  expect_match(res$error, "de", fixed = TRUE)
  expect_null(res$table)
  # "ar-EG" and "ar, en" read as Arabic.
  for (code in c("ar-EG", "ar, en")) {
    res <- sframe_run_tidy_sentiment(data.frame(comments = german, stringsAsFactors = FALSE),
                                     list(item = "comments"), list(), text_fault_instrument(code))
    expect_false(is.null(res$error))
  }
  # Answers in another script under an English questionnaire, or with no
  # questionnaire, get no scores either.
  arabic <- rep("\u0627\u0644\u063A\u0631\u0641\u0629 \u0646\u0638\u064A\u0641\u0629", 15)
  res <- sframe_run_tidy_sentiment(data.frame(comments = arabic, stringsAsFactors = FALSE),
                                   list(item = "comments"), list(), NULL)
  expect_false(is.null(res$error))
  expect_null(res$table)
})

test_that("fault 4: an English result says how many answers held no listed word", {
  skip_if_not_installed("tidytext")
  answers <- c(rep("The room was great", 6), rep("We arrived on Tuesday", 4), rep("Awful noise", 2))
  res <- sframe_run_tidy_sentiment(data.frame(comments = answers, stringsAsFactors = FALSE),
                                   list(item = "comments"), list(), text_fault_instrument("en"))
  expect_null(res$error)
  expect_identical(res$n_no_listed_word, 4L)
  expect_match(res$table_note, "4 of 12 answers contained no word from the list", fixed = TRUE)
})

test_that("fault 5: negation is stated as a limit and counted", {
  skip_if_not_installed("tidytext")
  answers <- c("The room was not good at all", "Staff were not helpful", "It was never clean",
               "The view was good", "Breakfast was good", "Lovely pool",
               "The bed was comfortable", "Great location", "Wifi was slow", "Noisy street")
  res <- sframe_run_tidy_sentiment(data.frame(comments = answers, stringsAsFactors = FALSE),
                                   list(item = "comments"), list(), NULL)
  expect_null(res$error)
  # "not good", "not helpful" and "never clean": a negating word just
  # before a scored word.
  expect_identical(res$n_negated, 3L)
  expect_match(res$table_note, "3 answers have a negating word", fixed = TRUE)
  expect_match(res$table_note, "scored as written", fixed = TRUE)
  # The help page states the limit. Its source is read where the tests run
  # from a checkout, since an installed package keeps no Rd files.
  rd <- testthat::test_path("..", "..", "man", "sframe_plot_sentiment.Rd")
  skip_if_not(file.exists(rd), "help source not present")
  expect_match(paste(readLines(rd, warn = FALSE), collapse = " "), "negat", ignore.case = TRUE)
})

test_that("fault 6: term context finds a phrase of more than 1 word", {
  text <- c("the pool area was crowded", "we liked the pool area at night",
            "the area near the pool was quiet", "Pool  Area closed early")
  ctx <- sframe_term_context(text, "pool area", window = 2)
  expect_identical(nrow(ctx), 3L)
  expect_identical(ctx$match, c("pool area", "pool area", "Pool Area"))
  expect_identical(ctx$before[1], "the")
  expect_identical(ctx$after[1], "was crowded")
  expect_identical(ctx$respondent, c(1L, 2L, 4L))
  # Single words still work, and a curly apostrophe in the search matches.
  expect_identical(nrow(sframe_term_context(c("don\u2019t go", "don't stay"), "don't")), 2L)
})

test_that("fault 7: STM with as many topics as distinct words gives a plain message", {
  skip_if_not_installed("stm")
  skip_if_not_installed("tidytext")
  answers <- rep(c("pool", "food", "staff"), length.out = 12)
  res <- sframe_run_stm_topics(data.frame(comments = answers, stringsAsFactors = FALSE),
                               list(item = "comments"), list(k = 4L), NULL)
  expect_match(res$error, "distinct words", fixed = TRUE)
  expect_match(res$error, "k = 4", fixed = TRUE)
})

test_that("fault 7: LDA on identical answers gives a plain message", {
  skip_if_not_installed("topicmodels")
  skip_if_not_installed("tidytext")
  answers <- rep("the pool was lovely and the food was fresh", 15)
  res <- sframe_run_topic_model_lda(data.frame(comments = answers, stringsAsFactors = FALSE),
                                    list(item = "comments"), list(k = 4L), NULL)
  expect_match(res$error, "same", fixed = TRUE)
  expect_null(res$table)
  res <- sframe_run_stm_topics(data.frame(comments = answers, stringsAsFactors = FALSE),
                               list(item = "comments"), list(k = 4L), NULL)
  expect_false(is.null(res$error))
})

test_that("fault 8: the note says when the English stop-word list meets another language", {
  arabic <- rep(c("\u0641\u064A \u0627\u0644\u063A\u0631\u0641\u0629",
                  "\u0645\u0646 \u0627\u0644\u0641\u0646\u062F\u0642"), 6)
  data <- data.frame(comments = arabic, stringsAsFactors = FALSE)
  note <- function(d, options = list(), instrument = NULL) {
    sframe_text_table_note(d, "comments", options, "term_freq", nrow(d), instrument)
  }
  ar <- note(data, instrument = text_fault_instrument("ar"))
  expect_match(ar, "English stop-word list", fixed = TRUE)
  expect_match(ar, "does not suit", fixed = TRUE)
  expect_match(ar, "language is \"ar\"", fixed = TRUE)
  expect_match(ar, "stop_words", fixed = TRUE)
  # With no questionnaire, the script of the answers decides.
  expect_match(note(data), "12 of the 12 answers contain no letter of the Latin alphabet", fixed = TRUE)
  # An English questionnaire with English answers keeps the plain note.
  en <- data.frame(comments = rep(c("the pool was lovely", "food was fresh"), 6), stringsAsFactors = FALSE)
  expect_no_match(note(en, instrument = text_fault_instrument("en")), "does not suit", fixed = TRUE)
  # Declared stop words need no warning.
  expect_no_match(note(data, list(stop_words = "\u0641\u064A"), text_fault_instrument("ar")),
                  "does not suit", fixed = TRUE)
  # Through the plan, the note reaches the result.
  res <- sframe_run_one_block(list(id = "b", method = "term_freq", roles = list(item = "comments"),
                                   options = list()), data, text_fault_instrument("ar"))
  expect_match(res$table_note, "does not suit", fixed = TRUE)
})

test_that("STM says when too few words are shared between answers", {
  skip_if_not_installed("stm")
  skip_if_not_installed("tidytext")
  run <- function(answers, k = 3L) {
    sframe_run_stm_topics(data.frame(comments = answers, stringsAsFactors = FALSE),
                          list(item = "comments"), list(k = k, stop_words = character(0)), NULL)
  }
  # Every word used once, as in Thai or Chinese answers written without
  # spaces: STM keeps no word at all.
  unique_words <- paste0("w", seq_len(36))
  res <- run(vapply(1:12, function(i) paste(unique_words[(i * 3 - 2):(i * 3)], collapse = " "), ""))
  expect_match(res$error, "more than 1 answer", fixed = TRUE)
  # 2 shared words and the rest used once, as in Tamil: STM stopped with
  # an internal error about spectral initialisation.
  res <- run(vapply(1:12, function(i) paste("pool food", unique_words[i], unique_words[i + 12]), ""))
  expect_match(res$error, "more than 1 answer", fixed = TRUE)
  expect_match(res$error, "k = 3", fixed = TRUE)
  expect_no_match(res$error, "Spectral", fixed = TRUE)
})

test_that("an emoji's variation selector is not counted as a word", {
  toks <- .sframe_tokenise("family room \u2764\uFE0F \U0001F44D\U0001F3FD", stop_words = character(0))[[1]]
  expect_identical(toks, c("family", "room"))
  # Marks with no letter left to carry them are not a word either.
  expect_identical(.sframe_tokenise("good \u064E\u0652 stay", stop_words = character(0))[[1]], c("good", "stay"))
  # A mark on a letter stays.
  expect_identical(.sframe_tokenise("\u0645\u064E\u0631\u0652", stop_words = character(0))[[1]], "\u0645\u064E\u0631\u0652")
  cleaned <- sframe_clean_text(data.frame(t = "nice \u2764\uFE0F", stringsAsFactors = FALSE), "t")
  expect_identical(as.character(cleaned), "nice")
})

test_that("answers left blank do not decide the language of a text result", {
  skip_if_not_installed("tidytext")
  blank <- data.frame(comments = rep(c("", "   ", NA, "..."), 3), stringsAsFactors = FALSE)
  res <- sframe_run_tidy_sentiment(blank, list(item = "comments"), list(), NULL)
  expect_match(res$error, "at least 10 usable responses", fixed = TRUE)
  # Punctuation-only answers are not counted as answers in another script.
  english <- data.frame(comments = c(rep("The room was great", 6), rep("...", 8)), stringsAsFactors = FALSE)
  note <- sframe_text_table_note(english, "comments", list(), "term_freq", 6L, NULL)
  expect_no_match(note, "does not suit", fixed = TRUE)
})

test_that("a result with no n-gram or term says so, not a term called none", {
  one_word <- data.frame(comments = rep(c("clean", "quiet", "great"), 4), stringsAsFactors = FALSE)
  res <- sframe_run_ngram_freq(one_word, list(item = "comments"), list(), NULL)
  expect_null(res$error)
  expect_no_match(res$apa, "\"none\"", fixed = TRUE)
  expect_match(res$apa, "no 2-gram found", fixed = TRUE)
  stop_only <- data.frame(comments = rep(c("the", "and it", "was"), 4), stringsAsFactors = FALSE)
  res <- sframe_run_term_freq(stop_only, list(item = "comments"), list(), NULL)
  expect_no_match(res$apa, "\"none\"", fixed = TRUE)
})
