# tests/testthat/helper-studio-save.R
#
# Helpers for the SurveyStudio save tests. They drive the app's server
# function with shiny::testServer() and send the text the survey builder
# posts on Save to Studio.

# The .sframe text the survey builder posts for an instrument it built: a
# hashed payload with no created_at, since the builder writes none.
studio_save_builder_text <- function(instrument) {
  instrument <- as_sframe(validate_sframe(instrument, strict = TRUE))
  payload <- sframe_serialization_payload(instrument)
  payload$meta$created_at <- NULL
  payload$hash$value <- ""
  payload$hash$value <- sframe_hash_payload(payload)
  sframe_payload_json(payload, pretty = TRUE)
}

# A 1-question survey as a blank start in Design would build it.
studio_save_one_question <- function(title = "Study one", wording = "How was your visit?",
                                     extra = NULL) {
  comps <- list(
    sframe_choice_set("agree5", values = 1:5,
                      labels = c("Very poor", "Poor", "Fair", "Good", "Very good")),
    sframe_item("q1", wording, type = "likert", choice_set = "agree5"))
  if (!is.null(extra)) comps <- c(comps, extra)
  ins <- sframe_instrument(title, components = comps)
  ins$meta$created_at <- NULL
  ins
}

# Runs `code` inside testServer() against SurveyStudio, with the save
# folder, the starting instrument and responses set as launch_studio() sets
# them. In `code`, `session`, `input` and `output` are the test session's,
# `srv` is the server function's environment, and `sent(type)` lists the
# custom messages of 1 type the server sent the page, in order. Each call
# has a store of its own, so a test passed in one is not remembered in the
# next. A test of the remembering sets the option itself.
studio_save_server <- function(code, path = tempfile("studio-save-"),
                               instrument = NULL, responses = NULL,
                               screen = "design", create = TRUE,
                               demo = NULL, env = parent.frame()) {
  if (create) dir.create(path, showWarnings = FALSE, recursive = TRUE)
  if (is.null(getOption("surveyframe.interp_store_dir"))) {
    old_store <- options(surveyframe.interp_store_dir = tempfile("studio-store-"))
    on.exit(options(old_store), add = TRUE)
  }
  on.exit(shiny::shinyOptions(surveyframe_instrument = NULL,
    surveyframe_responses = NULL, surveyframe_initial_screen = NULL,
    surveyframe_path = NULL, surveyframe_demo = NULL), add = TRUE)
  shiny::shinyOptions(surveyframe_instrument = instrument,
                      surveyframe_responses = responses,
                      surveyframe_initial_screen = screen,
                      surveyframe_path = path,
                      surveyframe_demo = demo)
  app <- sframe_studio_app()
  code <- substitute(code)
  box <- new.env()
  box$msgs <- list()
  shiny::testServer(app, {
    session$sendCustomMessage <- function(type, message) {
      box$msgs[[length(box$msgs) + 1L]] <- list(type = type, message = message)
    }
    session$flushReact()
    eval(code, list2env(list(
      session = session, input = input, output = output, srv = session$env,
      sent = function(type) {
        Filter(function(m) identical(m$type, type), box$msgs)
      }), parent = env))
  })
  invisible(path)
}
