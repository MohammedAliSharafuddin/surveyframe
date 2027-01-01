# tests/testthat/setup-studio-store.R
#
# SurveyStudio remembers a study's addresses, passed Host test and
# interpretations in the user's data folder. The tests keep theirs in a
# temporary folder, so no test writes to the user's own.
if (!nzchar(Sys.getenv("SURVEYFRAME_INTERP_STORE_DIR"))) {
  Sys.setenv(SURVEYFRAME_INTERP_STORE_DIR = tempfile("studio-store-"))
  options(sframe.test_studio_store = TRUE)
}
