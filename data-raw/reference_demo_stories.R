# data-raw/reference_demo_stories.R
# The 2 reference datasets get the treatment the teaching demos get from
# demo_stories.R: the placeholder
# author, a research-style purpose, a study, and H0, H1 and a decision rule
# on each block that tests a hypothesis. No generator builds these 2 files,
# so this reads each committed file, applies its story and writes it again
# at version 1.0.0. Items, choices (the yes, no order among them), scales,
# models and responses are untouched. Running it again changes nothing.
#
# Run from the repository root:  Rscript data-raw/reference_demo_stories.R

devtools::load_all(quiet = TRUE)
source(file.path("data-raw", "demo_stories.R"))

diff2 <- function(what, groups) hyp(
  paste0(what, " does not differ between ", groups, "."),
  paste0(what, " differs between ", groups, "."))
diffk <- function(what, groups) hyp(
  paste0(what, " is the same across ", groups, "."),
  paste0(what, " differs for at least 1 of ", groups, "."))
within <- function(what) hyp(
  paste0("Respondents rate ", what, " the same."),
  paste0("Respondents rate ", what, " differently."))
assoc <- function(a, b) hyp(
  paste0(a, " and ", b, " are not associated."),
  paste0(a, " and ", b, " are associated."))
pred <- function(x, y) hyp(
  paste0(x, " do not predict ", y, "."),
  paste0(x, " predict ", y, "."))
fit <- hyp("The declared model reproduces the observed covariances.",
           "The declared model does not reproduce the observed covariances.")
# Every block in both files already has a decision rule, which is kept.

reference_stories <- list(
  tourism_services = list(
    file = "tourism_services_demo.sframe",
    # Each model by what it fits, where its label repeated its id, which
    # the plan, the report and SurveyStudio's Analyse screen showed.
    model_labels = c(tourism_cfa = "Measurement model of the 5 scales",
                     tourism_sem = "Paths to satisfaction and intention",
                     tourism_pls = "The same paths, as PLS-SEM syntax"),
    description = "A tourism services study of how digital marketing, service quality and sustainability communication relate to visitor satisfaction and the intention to return or recommend. The construct names come from a 2024 article on tourism services in Thailand (doi:10.3390/admsci14110273). The wording and the answers were written for this demo and are not a validated scale.",
    study = list(
      problem = "Tourism providers invest in digital marketing and sustainability messages without knowing how far these, beside service quality, shape satisfaction and return intention.",
      objectives = obj(O1 = "Describe the visitors and check the quality of their answers.",
                       O2 = "Check that the 5 scales are reliable and hold their structure.",
                       O3 = "Relate perceptions of digital marketing, service quality and sustainability to satisfaction and to one another.",
                       O4 = "Relate satisfaction and those perceptions to behavioural intention.",
                       O5 = "Compare first-time and repeat visitors."),
      sampling = list(population = "Visitors to tourism services at one destination", method = "convenience", planned_n = 120L)),
    title = "Tourism services experience survey",
    welcome = list(title = "Tourism services experience survey",
                   intro_text = "Thank you for taking part. We are asking visitors about the online information, the service and the sustainability messages they met on this visit. The survey takes about 10 minutes.",
                   consent_text = "I agree to take part, and for my answers to be used for this study.",
                   start_label = "Start"),
    labels = c(visit_type = "Is this your first visit, or have you visited before?"),
    serves = c(RQ4 = "O1", RQ5 = "O1", RQ6 = "O1", RQ7 = "O1", RQ8 = "O1", RQ17 = "O1",
               RQ9 = "O2", RQ10 = "O2", RQ11 = "O2", RQ12 = "O2", RQ13 = "O2", RQ14 = "O2",
               RQ21 = "O2", RQ22 = "O2", RQ26 = "O2", RQ27 = "O2",
               RQ1 = "O3", RQ2 = "O3", RQ28 = "O3", RQ32 = "O3", RQ33 = "O3",
               RQ15 = "O4", RQ16 = "O4", RQ29 = "O4", RQ30 = "O4", RQ34 = "O4",
               RQ3 = "O5", RQ18 = "O5", RQ19 = "O5", RQ20 = "O5", RQ23 = "O5", RQ24 = "O5",
               RQ25 = "O5", RQ31 = "O5"),
    rq = c(RQ33 = "Does service quality change the link between digital marketing and satisfaction?"),
    hyp = list(
      RQ1 = assoc("Perceived digital marketing", "satisfaction"),
      RQ2 = pred("Digital marketing, service quality and sustainability perceptions", "satisfaction"),
      RQ3 = diff2("Behavioural intention", "first-time and repeat visitors"),
      RQ15 = fit,
      RQ17 = assoc("Visitor type", "the attention check response"),
      RQ19 = assoc("Visitor type", "the behavioural intention rating"),
      RQ20 = diff2("Mean satisfaction", "first-time and repeat visitors"),
      RQ21 = within("the 2 satisfaction items"),
      RQ22 = within("the first 2 service quality items"),
      RQ23 = diffk("Satisfaction", "the visitor types"),
      RQ24 = diffk("Mean behavioural intention", "the visitor types"),
      RQ25 = diffk("Satisfaction, adjusted for service quality,", "the visitor types"),
      RQ26 = within("the 3 digital marketing items"),
      RQ27 = within("the 3 service quality items"),
      RQ28 = assoc("Service quality", "sustainability perceptions"),
      RQ29 = assoc("Sustainability perception", "behavioural intention"),
      RQ30 = assoc("Digital marketing, with satisfaction held constant,", "behavioural intention"),
      RQ31 = pred("Digital marketing and service quality perceptions", "visitor type"),
      RQ32 = pred("Digital marketing and sustainability perceptions", "the ordered satisfaction rating"),
      RQ33 = hyp("The effect of digital marketing on satisfaction does not depend on service quality.",
                          "The effect of digital marketing on satisfaction depends on service quality."),
      RQ34 = hyp("Satisfaction does not carry the effect of digital marketing to behavioural intention.",
                         "Satisfaction carries part of the effect of digital marketing to behavioural intention."))
  ),

  input_types = list(
    file = "surveyframe_input_types_demo.sframe",
    title = "Visitor experience survey",
    model_labels = c(input_types_cfa = "Measurement model of digital experience and intention",
                     input_types_sem = "Digital experience to intention",
                     input_types_pls = "The same path, as PLS-SEM syntax"),
    # The text block read as a placeholder in SurveyStudio's list, so it
    # says what a text block does for a respondent.
    labels = c(info_block = "A text block gives respondents information, such as an instruction or a consent statement. It collects no answer.",
               service_matrix = "How far do you agree that each part of the service was good?",
               overall_rating = "Overall, how would you rate your visit?"),
    description = "A visitor experience study of how online information, service and value relate to overall rating and the intention to recommend or reuse a service, asked with every kind of question a survey can hold. The construct names come from a 2024 article on tourism services in Thailand (doi:10.3390/admsci14110273). The wording and the answers were written for this demo and are not a validated scale.",
    study = list(
      problem = "A service wants to know how the online information visitors use before a visit relates to how they rate the visit and whether they would come back.",
      objectives = obj(O1 = "Describe the visitors and check the quality and reliability of their answers.",
                       O2 = "Relate digital experience and length of stay to how visitors rate the visit and what they intend to do next.",
                       O3 = "Compare first-time and repeat visitors.",
                       O4 = "Compare visits made for different purposes."),
      sampling = list(population = "Visitors who booked through the service this season", method = "simple_random", planned_n = 120L)),
    welcome = list(title = "Visitor experience survey",
                   intro_text = "Thank you for taking part. We are asking visitors about the information they used before their visit and how they rate the visit. The survey takes about 10 minutes.",
                   consent_text = "I agree to take part, and for my answers to be used for this study.",
                   start_label = "Start"),
    serves = c(RQ3 = "O1", RQ4 = "O1", RQ5 = "O1", RQ6 = "O1", RQ7 = "O1", RQ8 = "O1",
               RQ9 = "O1", RQ10 = "O1", RQ11 = "O1", RQ12 = "O1", RQ13 = "O1", RQ16 = "O1",
               RQ17 = "O1", RQ20 = "O1", RQ21 = "O1", RQ26 = "O1", RQ27 = "O1",
               RQ1 = "O2", RQ14 = "O2", RQ15 = "O2", RQ28 = "O2", RQ29 = "O2", RQ30 = "O2",
               RQ31 = "O2", RQ32 = "O2", RQ33 = "O2", RQ35 = "O2", RQ36 = "O2",
               RQ2 = "O3", RQ18 = "O3", RQ19 = "O3", RQ25 = "O3",
               RQ22 = "O4", RQ23 = "O4", RQ24 = "O4", RQ34 = "O4"),
    rq = c(RQ35 = "Does behavioural intention change the link between digital experience and overall rating?"),
    hyp = list(
      RQ1 = NULL, RQ2 = NULL,
      RQ14 = fit,
      RQ16 = assoc("Visitor type", "the attention check response"),
      RQ18 = assoc("Visitor type", "follow-up permission"),
      RQ19 = diff2("Mean digital experience", "first-time and repeat visitors"),
      RQ20 = within("the recommend and reuse items"),
      RQ21 = within("digital ease and digital trust"),
      RQ22 = diffk("Overall rating", "the visit purposes"),
      RQ23 = diffk("Mean digital experience", "the visit purposes"),
      RQ24 = hyp("Visitor type and visit purpose do not interact in overall rating.",
                      "Visitor type and visit purpose interact in overall rating."),
      RQ25 = diffk("Overall rating, adjusted for nights stayed,", "the visitor types"),
      RQ26 = within("the 3 digital experience items"),
      RQ27 = within("the 3 digital experience items, on ranks,"),
      RQ28 = assoc("Digital experience", "overall rating"),
      RQ29 = assoc("Nights stayed", "overall rating"),
      RQ30 = assoc("Digital experience, with overall rating held constant,", "behavioural intention"),
      RQ31 = pred("Digital experience and nights stayed", "overall rating"),
      RQ32 = pred("Digital experience and overall rating", "follow-up permission"),
      RQ33 = pred("Digital experience and nights stayed", "the ordered overall rating"),
      RQ34 = pred("Digital experience and overall rating", "the visit purpose"),
      RQ35 = hyp("The effect of digital experience on overall rating does not depend on behavioural intention.",
                          "The effect of digital experience on overall rating depends on behavioural intention."),
      RQ36 = hyp("Overall rating does not carry the effect of digital experience to behavioural intention.",
                         "Overall rating carries part of the effect of digital experience to behavioural intention."))
  )
)

for (name in names(reference_stories)) {
  st <- reference_stories[[name]]
  path <- file.path("inst", "extdata", st$file)
  ins <- read_sframe(path)
  # Written again as the same instrument at 1.0.0, not amended: the
  # reference datasets were never a published instrument.
  attr(ins, "sframe_origin") <- NULL
  st$hyp <- Filter(Negate(is.null), st$hyp)
  ins <- apply_story(ins, st)
  # A study title in place of the builder's placeholder,
  # which the Docs screenshots show in SurveyStudio's header.
  if (!is.null(st$title)) ins$meta$title <- st$title
  for (id in names(st$labels)) {
    k <- which(vapply(ins$items, function(it) identical(it$id, id), logical(1)))
    stopifnot(length(k) == 1L)
    ins$items[[k]]$label <- st$labels[[id]]
  }
  for (id in names(st$model_labels)) {
    k <- which(vapply(ins$models, function(md) identical(md$id, id), logical(1)))
    stopifnot(length(k) == 1L)
    ins$models[[k]]$label <- st$model_labels[[id]]
  }
  # Every research question names the objective it serves, in the story.
  ids <- vapply(ins$analysis_plan, function(b) b$id, character(1))
  stopifnot(setequal(ids, names(st$serves)))
  for (f in names(st$welcome)) ins$render$welcome[[f]] <- st$welcome[[f]]
  write_sframe(ins, path, overwrite = TRUE)
  cat(sprintf("%-18s %s\n", name, jsonlite::fromJSON(path)$hash$value))
}
