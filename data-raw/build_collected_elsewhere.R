# data-raw/build_collected_elsewhere.R
# The "data collected elsewhere" demo: the 25 Big Five items of the
# International Personality Item Pool (public domain) as an instrument, for
# responses collected outside surveyframe. Its responses are psych::bfi
# (Revelle), loaded when the demo is opened and never shipped. Writes
# inst/extdata/collected_elsewhere.sframe only.
#
# Run from the repository root:  Rscript data-raw/build_collected_elsewhere.R

devtools::load_all(quiet = TRUE)
stopifnot(requireNamespace("psych", quietly = TRUE))
dict <- psych::bfi.dictionary
keys <- psych::bfi.keys

traits <- c(agree = "Agreeableness", conscientious = "Conscientiousness",
            extraversion = "Extraversion", neuroticism = "Neuroticism",
            openness = "Openness")
accuracy <- sframe_choice_set("accuracy", 1:6,
  c("Very inaccurate", "Moderately inaccurate", "Slightly inaccurate",
    "Slightly accurate", "Moderately accurate", "Very accurate"))
items <- list()
scales <- list()
for (k in names(traits)) {
  keyed <- keys[[k]]
  ids <- sub("^-", "", keyed)
  reversed <- ids[startsWith(keyed, "-")]
  for (id in ids) {
    items[[length(items) + 1L]] <- sframe_item(
      id, as.character(dict[id, "Item"]), type = "likert", choice_set = "accuracy",
      scale_id = k, reverse = id %in% reversed, required = FALSE)
  }
  scales[[length(scales) + 1L]] <- sframe_scale(k, traits[[k]], items = ids,
                                                reverse_items = reversed)
}
demographics <- list(
  sframe_choice_set("gender", 1:2, c("Male", "Female")),
  sframe_choice_set("education", 1:5, c("Some high school", "High school graduate",
                                         "Some college", "College graduate", "Graduate degree")),
  sframe_item("gender", "Gender", type = "single_choice", choice_set = "gender", required = FALSE),
  sframe_item("education", "Highest education", type = "single_choice",
              choice_set = "education", required = FALSE),
  # Age declares no accepted range (slider_min, slider_max). psych::bfi is
  # published data, and its ages run from 3 to 86, so a limit of 18 would
  # flag respondents the dataset reports as they are. Left as published.
  sframe_item("age", "Age in years", type = "numeric", required = FALSE))

all_items <- unlist(lapply(keys[names(traits)], function(k) sub("^-", "", k)), use.names = FALSE)
ins <- sframe_instrument(
  "Big Five personality items (data collected elsewhere)",
  version = "1.0.0",
  description = paste("25 International Personality Item Pool items for the Big Five, analysed",
                      "from responses collected outside surveyframe: psych::bfi, 2,800 people.",
                      "Age declares no accepted range, since the published data include ages",
                      "from 3 to 86, and a limit would flag respondents as the data report them."),
  components = c(list(accuracy), items, scales, demographics),
  analysis_plan = list(
    list(id = "RQ1", research_question = "Is each Big Five scale internally consistent?",
         family = "reliability", method = "reliability_alpha", roles = list()),
    list(id = "RQ2", research_question = "How reliable is each scale by McDonald's omega?",
         family = "reliability", method = "reliability_omega", roles = list()),
    list(id = "RQ3", research_question = "Are the 25 items suitable for factor analysis?",
         family = "measurement", method = "efa_readiness", roles = list(items = all_items)),
    list(id = "RQ4", research_question = "Do the 25 items form the 5 expected factors?",
         family = "measurement", method = "efa_solution", roles = list(items = all_items),
         options = list(nfactors = 5L)))
)
ins$meta$authors <- "Demo author"
ins$study <- list(
  problem = paste("Researchers often analyse data another tool collected. Here the responses",
                  "come from a published dataset, and surveyframe checks and analyses them",
                  "with the instrument they were collected with."),
  objectives = list(list(id = "O1", text = "Check that each Big Five scale is reliable."),
                    list(id = "O2", text = "Check that the items form the 5 expected factors.")),
  sampling = list(population = "Adults who took part in the SAPA project's web survey",
                  method = "convenience", planned_n = 2800L))
for (k in seq_along(ins$analysis_plan)) {
  ins$analysis_plan[[k]]$objective <- if (k <= 2) "O1" else "O2"
}
ins <- sframe_add_references(ins, list(
  sframe_reference("goldberg_1999",
    "A broad-bandwidth, public domain, personality inventory measuring the lower-level facets of several five-factor models",
    author = "Goldberg, L. R.", year = 1999, type = "chapter",
    container = "Personality psychology in Europe", volume = "7", pages = "7-28",
    publisher = "Tilburg University Press", cited_by = c("instrument", "study")),
  sframe_reference("revelle_psych",
    "psych: Procedures for psychological, psychometric, and personality research",
    author = "Revelle, W.",
    year = as.integer(substr(utils::packageDescription("psych")$`Date/Publication` %||%
                             utils::packageDescription("psych")$Date, 1, 4)),
    version = as.character(utils::packageVersion("psych")), type = "software",
    url = "https://CRAN.R-project.org/package=psych", cited_by = "study")))
out <- file.path("inst", "extdata", "collected_elsewhere.sframe")
write_sframe(ins, out, overwrite = TRUE)
cat("Wrote", out, "\n")
