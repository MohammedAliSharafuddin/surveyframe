# tests/testthat/test-alpha-plain.R
#
# Cronbach's alpha with no optional package. The browser build installs
# psych only when the app names it, so reliability falls back to base R and
# gives psych::alpha()'s numbers to 3 decimal places on the bundled demos.

# psych::alpha() on the demos, version 2.4.1: raw alpha, standardised alpha
# and alpha with each item left out.
stored_alpha <- list(
  likert_scale = list(organisation = list(0.704556, 0.721744,
                                          c(0.576146, 0.628145, 0.625738, 0.735712))),
  tourism_services = list(
    digital_marketing = list(0.836801, 0.83699, c(0.784461, 0.766811, 0.769814)),
    service_quality = list(0.844026, 0.844301, c(0.804847, 0.763705, 0.780289)),
    sustainability = list(0.771543, 0.772754, c(0.58621, 0.676343)),
    satisfaction = list(0.816116, 0.816885, c(0.730559, 0.652549)),
    behavioural_intention = list(0.843869, 0.84388, c(0.725131, 0.734748))))

without_psych <- function(code) {
  local_mocked_bindings(sframe_psych_available = function() FALSE)
  code
}

test_that("with no psych, alpha matches the stored psych values", {
  for (nm in names(stored_alpha)) {
    d <- sframe_demo(nm)
    rr <- without_psych(sframe_reliability_results(d$responses, d$instrument, omega = FALSE))
    for (sc in names(stored_alpha[[nm]])) {
      want <- stored_alpha[[nm]][[sc]]
      got <- rr[[sc]]
      expect_equal(round(got$alpha, 3), round(want[[1]], 3), info = paste(nm, sc))
      expect_equal(round(got$alpha_std, 3), round(want[[2]], 3), info = paste(nm, sc))
      expect_equal(round(unname(got$alpha_if_deleted), 3), round(want[[3]], 3), info = paste(nm, sc))
      expect_length(got$alpha_ci, 2)
    }
  }
})

test_that("with no psych, omega is left out with a note and alpha still runs", {
  d <- sframe_demo("likert_scale")
  rr <- without_psych(sframe_reliability_results(d$responses, d$instrument))
  expect_null(rr$organisation$omega_t)
  expect_match(rr$organisation$omega_note, "psych", fixed = TRUE)
  expect_true(is.numeric(rr$organisation$alpha))
})

test_that("the base R alpha agrees with psych::alpha() where psych is installed", {
  skip_if_not_installed("psych")
  for (nm in names(stored_alpha)) {
    d <- sframe_demo(nm)
    for (sc in d$instrument$scales) {
      cols <- intersect(unlist(sc$items), names(d$responses))
      m <- surveyframe:::sframe_scale_matrix(d$responses, d$instrument, sc, cols)
      m <- m[stats::complete.cases(m), , drop = FALSE]
      ref <- suppressWarnings(psych::alpha(m, check.keys = FALSE, warnings = FALSE))
      own <- surveyframe:::sframe_alpha_plain(m)
      expect_equal(own$raw_alpha, ref$total$raw_alpha, tolerance = 1e-6, info = sc$id)
      expect_equal(own$std_alpha, ref$total$std.alpha, tolerance = 1e-6, info = sc$id)
      expect_equal(unname(own$alpha_drop), ref$alpha.drop$raw_alpha, tolerance = 1e-6, info = sc$id)
      expect_identical(names(own$alpha_drop), rownames(ref$alpha.drop))
    }
  }
})
