# tests/testthat/test-dematel-influence-items.R
#
# DEMATEL from 1 matrix item per factor. A DEMATEL panel asks 1 question per
# factor ("how strongly does A influence each of the others?"), each an
# ordinary matrix item whose rows are the other factors. The `influence_items`
# role names those items, sframe_influence_matrix() builds each respondent's
# n x n matrix with a zero diagonal and averages them, and the DEMATEL step
# reads that matrix before it tries a `pairwise` item.

influence_set <- function() {
  sframe_choice_set("influence", 0:4,
                    c("No influence", "Low", "Medium", "High", "Very high"))
}

influence_item <- function(id, rows, label = id) {
  sframe_item(id, paste("Influence of", label, "on each factor"),
              type = "matrix", matrix_items = rows, choice_set = "influence")
}

# 3 factors with names that follow no pattern, so the own factor can only
# come from the key each item leaves out.
influence_instrument <- function(items = NULL, plan = TRUE) {
  items <- items %||% list(
    influence_item("q_cost", c("Speed", "Trust"), "Cost"),
    influence_item("q_speed", c("Cost", "Trust"), "Speed"),
    influence_item("q_trust", c("Cost", "Speed"), "Trust")
  )
  sframe_instrument(
    title = "Influence panel",
    version = "1.0.0",
    components = c(list(influence_set()), items),
    analysis_plan = if (plan) list(
      list(id = "RQ1", research_question = "Which factors drive the others?",
           family = "decision", method = "dematel",
           roles = list(influence_items = c("q_cost", "q_speed", "q_trust")))
    ) else list()
  )
}

# 2 respondents whose mean is the strictly upper triangular matrix
#   A = [[0, 2, 1], [0, 0, 3], [0, 0, 0]] over Cost, Speed, Trust.
# Respondent 1 gives [[0, 1, 1], [0, 0, 2], [0, 0, 0]] and respondent 2
# gives [[0, 3, 1], [0, 0, 4], [0, 0, 0]].
influence_responses <- function() {
  data.frame(
    q_cost__Speed  = c(1, 3),
    q_cost__Trust  = c(1, 1),
    q_speed__Cost  = c(0, 0),
    q_speed__Trust = c(2, 4),
    q_trust__Cost  = c(0, 0),
    q_trust__Speed = c(0, 0),
    check.names = FALSE
  )
}

hand_A <- matrix(c(0, 2, 1,
                   0, 0, 3,
                   0, 0, 0), nrow = 3, byrow = TRUE,
                 dimnames = list(c("Cost", "Speed", "Trust"),
                                 c("Cost", "Speed", "Trust")))

test_that("A, T, D and R match a 3 factor case worked by hand", {
  study <- influence_instrument()
  im <- sframe_influence_matrix(influence_responses(), study,
                                c("q_cost", "q_speed", "q_trust"))
  expect_equal(im$matrix, hand_A)
  expect_identical(im$n_respondents, 2L)
  expect_identical(im$n_dropped, 0L)
  expect_length(im$matrices, 2)
  expect_equal(unname(diag(im$matrices[[1]])), c(0, 0, 0))
  expect_identical(unname(im$items), c("q_cost", "q_speed", "q_trust"))

  # Row sums 3, 3, 0 and column sums 0, 2, 4, so N = A / 4:
  #   N   = [[0, 0.5, 0.25], [0, 0, 0.75], [0, 0, 0]]
  #   N^2 = [[0, 0, 0.375], [0, 0, 0], [0, 0, 0]], N^3 = 0
  #   T   = N + N^2 = [[0, 0.5, 0.625], [0, 0, 0.75], [0, 0, 0]]
  # D = (1.125, 0.75, 0), R = (0, 0.5, 1.375),
  # D + R = (1.125, 1.25, 1.375), D - R = (1.125, 0.25, -1.375),
  # threshold = (0.5 + 0.625 + 0.75) / 9 = 0.208333...
  res <- sframe_run_dematel(influence_responses(),
                            list(influence_items = c("q_cost", "q_speed",
                                                     "q_trust")),
                            list(), study)
  expect_null(res$error)
  expect_equal(unname(res$total_relation),
               matrix(c(0, 0.5, 0.625, 0, 0, 0.75, 0, 0, 0), nrow = 3,
                      byrow = TRUE))
  expect_equal(unname(res$D), c(1.125, 0.75, 0))
  expect_equal(unname(res$R), c(0, 0.5, 1.375))
  expect_equal(unname(res$prominence), c(1.125, 1.25, 1.375))
  expect_equal(unname(res$relation), c(1.125, 0.25, -1.375))
  expect_equal(res$threshold, 1.875 / 9)
  expect_identical(unname(res$role), c("cause", "cause", "effect"))
  expect_identical(res$matrix_source, "collected")
  expect_match(paste(res$notes, collapse = " "), "2 respondents", fixed = TRUE)
})

test_that("the result equals options$matrix given the same A", {
  study <- influence_instrument()
  from_items <- sframe_run_dematel(
    influence_responses(),
    list(influence_items = c("q_cost", "q_speed", "q_trust")), list(), study)
  from_matrix <- sframe_run_dematel(
    data.frame(), list(),
    list(matrix = unname(hand_A), criteria = c("Cost", "Speed", "Trust")),
    study)
  for (field in c("total_relation", "D", "R", "prominence", "relation",
                  "threshold", "role", "table")) {
    expect_equal(from_items[[field]], from_matrix[[field]], info = field)
  }
})

test_that("an incomplete or out of range respondent is dropped and counted", {
  study <- influence_instrument()
  d <- influence_responses()
  d <- rbind(d, d[1, ], d[1, ])
  d$q_speed__Trust[3] <- NA      # a missing cell
  d$q_cost__Trust[4] <- 7        # outside the 0 to 4 choice set
  im <- sframe_influence_matrix(d, study, c("q_cost", "q_speed", "q_trust"))
  expect_identical(im$n_respondents, 2L)
  expect_identical(im$n_dropped, 2L)
  expect_equal(im$matrix, hand_A)
  res <- sframe_run_dematel(d, list(influence_items = c("q_cost", "q_speed",
                                                        "q_trust")),
                            list(), study)
  expect_match(paste(res$notes, collapse = " "), "2 dropped", fixed = TRUE)
})

test_that("an item that lists every key is matched to the factor left over", {
  items <- list(
    influence_item("q_cost", c("Cost", "Speed", "Trust"), "Cost"),
    influence_item("q_speed", c("Cost", "Trust"), "Speed"),
    influence_item("q_trust", c("Cost", "Speed"), "Trust")
  )
  study <- influence_instrument(items, plan = FALSE)
  d <- influence_responses()
  d$q_cost__Cost <- c(4, 4)      # its own row, ignored
  im <- sframe_influence_matrix(d, study, c("q_cost", "q_speed", "q_trust"))
  expect_equal(im$matrix, hand_A)
})

test_that("a missing own row is detected", {
  # q_speed leaves out both Cost and Trust, so its own factor is unclear.
  items <- list(
    influence_item("q_cost", c("Speed", "Trust"), "Cost"),
    influence_item("q_speed", c("Speed"), "Speed"),
    influence_item("q_trust", c("Cost", "Speed"), "Trust")
  )
  study <- influence_instrument(items, plan = FALSE)
  expect_error(
    sframe_influence_matrix(influence_responses(), study,
                            c("q_cost", "q_speed", "q_trust")),
    class = "sframe_influence_keys_error")
  # 2 items leave out the same factor, so no item rates Speed.
  items <- list(
    influence_item("q_cost", c("Speed", "Trust"), "Cost"),
    influence_item("q_speed", c("Speed", "Trust"), "Speed"),
    influence_item("q_trust", c("Cost", "Speed"), "Trust")
  )
  study <- influence_instrument(items, plan = FALSE)
  expect_error(
    sframe_influence_matrix(influence_responses(), study,
                            c("q_cost", "q_speed", "q_trust")),
    "no item rates the influence of 'Speed'",
    class = "sframe_influence_keys_error")
})

test_that("keys that do not resolve give a named error", {
  # A misspelt key makes 4 factors for 3 items.
  items <- list(
    influence_item("q_cost", c("Speed", "Trust"), "Cost"),
    influence_item("q_speed", c("Cost", "Trust"), "Speed"),
    influence_item("q_trust", c("Cost", "Sped"), "Trust")
  )
  study <- influence_instrument(items, plan = FALSE)
  err <- expect_error(
    sframe_influence_matrix(influence_responses(), study,
                            c("q_cost", "q_speed", "q_trust")),
    class = "sframe_influence_keys_error")
  expect_match(conditionMessage(err), "3 matrix items list 4 factors",
               fixed = TRUE)
  # The same problem stops the plan at design time.
  study$analysis_plan <- list(list(
    id = "RQ1", research_question = "Which factors drive the others?",
    family = "decision", method = "dematel",
    roles = list(influence_items = c("q_cost", "q_speed", "q_trust"))))
  log <- validate_sframe(study, strict = FALSE)
  expect_true(any(grepl("influence items", unlist(log$problems))))
  # An item that is not a matrix item is refused.
  expect_error(
    sframe_influence_matrix(influence_responses(), influence_instrument(),
                            c("q_cost", "q_speed", "missing")),
    class = "sframe_validation_error")
})

test_that("a plan with influence_items survives write_sframe() and read_sframe()", {
  study <- influence_instrument()
  expect_silent(validate_sframe(study))
  path <- tempfile(fileext = ".sframe")
  on.exit(unlink(path))
  write_sframe(study, path)
  back <- read_sframe(path)
  expect_identical(unlist(back$analysis_plan[[1]]$roles$influence_items),
                   c("q_cost", "q_speed", "q_trust"))
  expect_silent(validate_sframe(back))
  res <- run_analysis_plan(influence_responses(), back, scored = FALSE)[["RQ1"]]
  expect_null(res$error)
  expect_equal(unname(res$D), c(1.125, 0.75, 0))
})

test_that("a bare variable list of matrix items defaults to influence_items", {
  study <- influence_instrument()
  block <- list(id = "RQ1", method = "dematel",
                variables = c("q_cost", "q_speed", "q_trust"))
  expect_identical(
    sframe_analysis_roles(block, study),
    list(influence_items = c("q_cost", "q_speed", "q_trust")))
  expect_identical(
    sframe_analysis_roles(list(method = "dematel", variables = "pw")),
    list(pairwise = "pw"))
  study$analysis_plan <- list(block)
  res <- run_analysis_plan(influence_responses(), study, scored = FALSE)[["RQ1"]]
  expect_null(res$error)
  expect_equal(unname(res$R), c(0, 0.5, 1.375))
})

test_that("the builder offers DEMATEL 2 routes and takes exactly 1", {
  ctx <- builder_context()
  builder_open(ctx, influence_instrument(plan = FALSE))
  reg <- jsonlite::fromJSON(ctx$eval(
    "JSON.stringify({roles: ANALYSIS_REGISTRY.dematel.roles.map(function(r){return [r.id, r.label, r.max];}), oneOf: ANALYSIS_REGISTRY.dematel.oneOf})"))
  expect_identical(reg$roles[, 1], c("pairwise", "influence_items"))
  expect_identical(reg$roles[, 2],
                   c("Influence comparison item", "One matrix item per factor"))
  expect_true(as.numeric(reg$roles[2, 3]) > 1)
  expect_identical(reg$oneOf, c("pairwise", "influence_items"))

  one_of <- function(roles_js) {
    ctx$eval(paste0("String(oneOfFilled(ANALYSIS_REGISTRY.dematel, ",
                    roles_js, "))"))
  }
  expect_identical(one_of("{pairwise:'', influence_items:[]}"), "false")
  expect_identical(one_of("{pairwise:'pw', influence_items:[]}"), "true")
  expect_identical(
    one_of("{pairwise:'', influence_items:['q_cost','q_speed','q_trust']}"),
    "true")
  expect_identical(
    one_of("{pairwise:'pw', influence_items:['q_cost']}"), "false")

  # The second route lists the matrix items, and several can be picked.
  html <- ctx$eval("roleOptions(ANALYSIS_REGISTRY.dematel.roles[1], ['q_cost','q_speed'])")
  for (id in c("q_cost", "q_speed", "q_trust")) {
    expect_match(html, paste0("value=\"", id, "\""), fixed = TRUE)
  }
  expect_match(html, "value=\"q_cost\" selected", fixed = TRUE)
  expect_match(html, "value=\"q_speed\" selected", fixed = TRUE)
  expect_false(grepl("Choose a variable", html, fixed = TRUE))
})
