# R/zzz.R
# The message library(surveyframe) prints: how to start, a demo, the guide, the
# citation, and where to report a bug or get help. It prints in interactive sessions only,
# so scripts, Quarto renders and R CMD check stay quiet, and it goes through
# packageStartupMessage() so suppressPackageStartupMessages() silences it.

.onAttach <- function(libname, pkgname) {
  if (!sframe_is_interactive()) return(invisible())
  packageStartupMessage(sframe_startup_message())
}

# interactive() behind a helper, so a test can drive both answers.
sframe_is_interactive <- function() interactive()

# The commands are ones a new user can copy and run as they stand.
# preview_survey() strips the collector, so trying a demo sends nothing.
sframe_startup_message <- function() {
  paste0(
    "surveyframe ", utils::packageVersion("surveyframe"),
    ": plan the analysis before data collection. Run it as planned.\n\n",
    "Start your study:  launch_studio()\n",
    "Try a demo:        preview_survey(\"two_group\", where = \"studio\")\n",
    "Read the guide:    vignette(\"surveyframe\")\n\n",
    "Cite: citation(\"surveyframe\")\n\n",
    "surveyframe is under development and may carry bugs.\n",
    "Help us improve it by reporting any bug you find.\n",
    "Bugs:   https://github.com/MohammedAliSharafuddin/surveyframe/issues\n",
    "Help:   https://surveyframe.org/\n",
    "GitHub: https://github.com/MohammedAliSharafuddin/surveyframe"
  )
}
