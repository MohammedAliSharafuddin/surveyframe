# R/demo_data.R
# Written by data-raw/build_demo_data.R. Edit that script, then run it.

#' Demo answers: Event feedback
#'
#' The answers of the `first_survey` demo, as a plain data frame.
#' Design, export, collect, describe.
#' The answers are made up for teaching.
#'
#'
#' These demos use the same answers: `branded_survey`, `conversational_survey`, `instrument_revision`, `verification`.
#'
#' @format A data frame with 55 rows and 9 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`attendee_type`}{Have you attended this event before?}
#'   \item{`age`}{How old are you?}
#'   \item{`attended_on`}{Which day did you attend? If you came on more than one day, choose the first.}
#'   \item{`attention`}{To show you are reading each question, please choose Agree.}
#'   \item{`suggestion`}{What should we do differently next year?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_first_survey` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("first_survey")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_first_survey)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("first_survey")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_first_survey"

#' Demo answers: Was the event well organised?
#'
#' The answers of the `likert_scale` demo, as a plain data frame.
#' A scale and whether it holds together.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 55 rows and 9 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`org_1`}{The event ran to time.}
#'   \item{`org_2`}{It was easy to find my way around.}
#'   \item{`attention`}{To show you are reading each statement, please choose Disagree.}
#'   \item{`org_3`}{Staff were helpful when I had a question.}
#'   \item{`org_4`}{I struggled to work out where to go.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_likert_scale` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("likert_scale")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_likert_scale)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("likert_scale")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_likert_scale"

#' Demo answers: Rate each part of the course
#'
#' The answers of the `matrix_likert` demo, as a plain data frame.
#' A matrix item and the columns it expands into.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 55 rows and 10 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`session__Lectures`}{How would you rate each part of the course? Part: Lectures.}
#'   \item{`session__Seminars`}{How would you rate each part of the course? Part: Seminars.}
#'   \item{`session__Assessment`}{How would you rate each part of the course? Part: Assessment.}
#'   \item{`session__reading`}{How would you rate each part of the course? Part: reading.}
#'   \item{`attention`}{To show you are reading each question, please choose Good.}
#'   \item{`format`}{How did you take the course?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_matrix_likert` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("matrix_likert")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_matrix_likert)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("matrix_likert")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_matrix_likert"

#' Demo answers: In person or online?
#'
#' The answers of the `two_group` demo, as a plain data frame.
#' Two groups on one outcome.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 60 rows and 6 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`format`}{How did you attend?}
#'   \item{`sessions_attended`}{How many sessions did you attend?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_two_group` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("two_group")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_two_group)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("two_group")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_two_group"

#' Demo answers: Before and after the workshop
#'
#' The answers of the `paired` demo, as a plain data frame.
#' The same people measured twice.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 50 rows and 8 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`confidence_before`}{Before the training, how confident were you applying this skill? (0 to 100)}
#'   \item{`confidence_after`}{After the training, how confident are you applying this skill? (0 to 100)}
#'   \item{`recommend_before`}{Before the training, would you have recommended it to a colleague?}
#'   \item{`recommend_after`}{After the training, would you recommend it to a colleague?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_paired` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("paired")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_paired)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("paired")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_paired"

#' Demo answers: Who attends the most?
#'
#' The answers of the `multi_group` demo, as a plain data frame.
#' Three groups, a second factor, a covariate.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 75 rows and 8 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`attendee_role`}{Which best describes you?}
#'   \item{`format`}{How did you attend?}
#'   \item{`age`}{How old are you?}
#'   \item{`sessions_attended`}{How many sessions did you attend?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_multi_group` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("multi_group")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_multi_group)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("multi_group")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_multi_group"

#' Demo answers: Rating each day of a 3-day course
#'
#' The answers of the `repeated` demo, as a plain data frame.
#' Three measurements on the same people.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 50 rows and 7 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`day1_rating`}{How would you rate day 1 of the training?}
#'   \item{`day2_rating`}{How would you rate day 2 of the training?}
#'   \item{`day3_rating`}{How would you rate day 3 of the training?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_repeated` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("repeated")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_repeated)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("repeated")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_repeated"

#' Demo answers: What do attendees prefer?
#'
#' The answers of the `categorical` demo, as a plain data frame.
#' Two categorical items and their association.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 60 rows and 6 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`format`}{How did you attend?}
#'   \item{`preferred_session_type`}{Which session type do you value most?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_categorical` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("categorical")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_categorical)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("categorical")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_categorical"

#' Demo answers: What goes with getting value from the service?
#'
#' The answers of the `correlation_regression` demo, as a plain data frame.
#' What goes with what, and how much it explains.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 60 rows and 8 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`sessions_attended`}{How many times did you use the service in the last 12 months?}
#'   \item{`networking_minutes`}{In the last 12 months, roughly how many minutes did you spend with our staff?}
#'   \item{`overall_value`}{Overall, how much value did you get from the service? (0 to 100)}
#'   \item{`age`}{How old are you?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_correlation_regression` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("correlation_regression")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_correlation_regression)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("correlation_regression")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_correlation_regression"

#' Demo answers: Will they come back?
#'
#' The answers of the `logistic` demo, as a plain data frame.
#' One predictor against 3 outcome shapes.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 80 rows and 8 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`sessions_attended`}{How many times did you use the service in the last 12 months?}
#'   \item{`will_return`}{Will you use the service again in the next 12 months?}
#'   \item{`satisfaction`}{I was satisfied with the service.}
#'   \item{`preferred_session_type`}{Which of our offers do you value most?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_logistic` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("logistic")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_logistic)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("logistic")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_logistic"

#' Demo answers: Employee engagement at work
#'
#' The answers of the `factor_structure` demo, as a plain data frame.
#' Whether the data supports the factors you assumed.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 120 rows and 12 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`org_1`}{My work is planned well in advance.}
#'   \item{`org_2`}{I know where to find what I need to do my job.}
#'   \item{`org_3`}{My tasks are shared out fairly in my team.}
#'   \item{`org_4`}{My workplace suits the work I do.}
#'   \item{`con_1`}{My work is relevant to my goals.}
#'   \item{`con_2`}{My work challenges me enough.}
#'   \item{`con_3`}{My work makes good use of my skills.}
#'   \item{`con_4`}{My work is interesting.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_factor_structure` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("factor_structure")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_factor_structure)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("factor_structure")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_factor_structure"

#' Demo answers: Does content quality bring people back?
#'
#' The answers of the `sem_pls` demo, as a plain data frame.
#' A declared path model, and the syntax it generates.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 150 rows and 13 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`cq_1`}{The sessions were relevant.}
#'   \item{`cq_2`}{The material went deep enough.}
#'   \item{`cq_3`}{The speakers knew their subject.}
#'   \item{`sa_1`}{I was satisfied with the event.}
#'   \item{`sa_2`}{The event met my expectations.}
#'   \item{`sa_3`}{It was a good use of my time.}
#'   \item{`it_1`}{I will attend next year.}
#'   \item{`it_2`}{I would recommend it to a colleague.}
#'   \item{`it_3`}{I would pay to attend again.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_sem_pls` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("sem_pls")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_sem_pls)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("sem_pls")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_sem_pls"

#' Demo answers: Questions that depend on who you are
#'
#' The answers of the `branching` demo, as a plain data frame.
#' Skip logic, and why a skipped question differs from a missing answer.
#' The answers are made up for teaching.
#'
#'
#' These demos use the same answers: `conversational_branching`.
#'
#' @format A data frame with 50 rows and 7 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`attendee_type`}{In what role did you attend?}
#'   \item{`sessions_attended`}{How many sessions did you attend?}
#'   \item{`comment`}{Anything you would change about the programme?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_branching` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("branching")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_branching)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("branching")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_branching"

#' Demo answers: What worked, and what to change
#'
#' The answers of the `open_text` demo, as a plain data frame.
#' What surveyframe can do with free text.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 60 rows and 7 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`format`}{How did you attend?}
#'   \item{`what_worked`}{What worked well?}
#'   \item{`what_to_improve`}{What should we change?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_open_text` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("open_text")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_open_text)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("open_text")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_open_text"

#' Demo answers: Choosing next year's venue
#'
#' The answers of the `mcdm_choice` demo, as a plain data frame.
#' One decision, 10 methods, and whether they agree.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 12 rows and 26 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`crit_pairs__cost__vs__capacity`}{Compare the importance of each pair of criteria. Part: cost vs capacity.}
#'   \item{`crit_pairs__cost__vs__transport`}{Compare the importance of each pair of criteria. Part: cost vs transport.}
#'   \item{`crit_pairs__cost__vs__catering`}{Compare the importance of each pair of criteria. Part: cost vs catering.}
#'   \item{`crit_pairs__capacity__vs__transport`}{Compare the importance of each pair of criteria. Part: capacity vs transport.}
#'   \item{`crit_pairs__capacity__vs__catering`}{Compare the importance of each pair of criteria. Part: capacity vs catering.}
#'   \item{`crit_pairs__transport__vs__catering`}{Compare the importance of each pair of criteria. Part: transport vs catering.}
#'   \item{`crit_points__cost`}{Divide 100 points across the criteria. Part: cost.}
#'   \item{`crit_points__capacity`}{Divide 100 points across the criteria. Part: capacity.}
#'   \item{`crit_points__transport`}{Divide 100 points across the criteria. Part: transport.}
#'   \item{`crit_points__catering`}{Divide 100 points across the criteria. Part: catering.}
#'   \item{`crit_influence__cost__to__capacity`}{How strongly does each criterion influence the others? Part: cost to capacity.}
#'   \item{`crit_influence__cost__to__transport`}{How strongly does each criterion influence the others? Part: cost to transport.}
#'   \item{`crit_influence__cost__to__catering`}{How strongly does each criterion influence the others? Part: cost to catering.}
#'   \item{`crit_influence__capacity__to__cost`}{How strongly does each criterion influence the others? Part: capacity to cost.}
#'   \item{`crit_influence__capacity__to__transport`}{How strongly does each criterion influence the others? Part: capacity to transport.}
#'   \item{`crit_influence__capacity__to__catering`}{How strongly does each criterion influence the others? Part: capacity to catering.}
#'   \item{`crit_influence__transport__to__cost`}{How strongly does each criterion influence the others? Part: transport to cost.}
#'   \item{`crit_influence__transport__to__capacity`}{How strongly does each criterion influence the others? Part: transport to capacity.}
#'   \item{`crit_influence__transport__to__catering`}{How strongly does each criterion influence the others? Part: transport to catering.}
#'   \item{`crit_influence__catering__to__cost`}{How strongly does each criterion influence the others? Part: catering to cost.}
#'   \item{`crit_influence__catering__to__capacity`}{How strongly does each criterion influence the others? Part: catering to capacity.}
#'   \item{`crit_influence__catering__to__transport`}{How strongly does each criterion influence the others? Part: catering to transport.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_mcdm_choice` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("mcdm_choice")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_mcdm_choice)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("mcdm_choice")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_mcdm_choice"

#' Demo answers: A pilot with 18 attendees
#'
#' The answers of the `small_sample` demo, as a plain data frame.
#' A defensible answer when n is below 30.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 18 rows and 7 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`format`}{How did you attend?}
#'   \item{`sessions_attended`}{How many sessions did you attend?}
#'   \item{`will_return`}{Will you attend next year?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_small_sample` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("small_sample")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_small_sample)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("small_sample")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_small_sample"

#' Demo answers: Which sessions, and why come at all?
#'
#' The answers of the `multi_response` demo, as a plain data frame.
#' Items that expand into one column per option.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 60 rows and 12 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`sessions_chosen__keynote`}{Which did you attend? Choose any. Part: keynote.}
#'   \item{`sessions_chosen__workshop`}{Which did you attend? Choose any. Part: workshop.}
#'   \item{`sessions_chosen__panel`}{Which did you attend? Choose any. Part: panel.}
#'   \item{`sessions_chosen__poster`}{Which did you attend? Choose any. Part: poster.}
#'   \item{`sessions_chosen__social`}{Which did you attend? Choose any. Part: social.}
#'   \item{`rank_priorities__content`}{Rank your reasons for attending. Part: content.}
#'   \item{`rank_priorities__networking`}{Rank your reasons for attending. Part: networking.}
#'   \item{`rank_priorities__location`}{Rank your reasons for attending. Part: location.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_multi_response` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("multi_response")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_multi_response)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("multi_response")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_multi_response"

#' Demo answers: Satisfaction across regions
#'
#' The answers of the `weighted_survey` demo, as a plain data frame.
#' Design weights that bring a sample back to its population.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 120 rows and 8 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`survey_weight`}{The design weight of each respondent.}
#'   \item{`region`}{Which region do you live in?}
#'   \item{`satisfied`}{I am satisfied with the service in my area.}
#'   \item{`recommend`}{Would you recommend the service to a neighbour?}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_weighted_survey` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("weighted_survey")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_weighted_survey)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("weighted_survey")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_weighted_survey"

#' Demo answers: Workload, stress and wellbeing
#'
#' The answers of the `mediation_moderation` demo, as a plain data frame.
#' A mediator that carries an effect and a moderator that changes it.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 200 rows and 8 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`workload`}{How heavy has your workload been this month? (0 to 100)}
#'   \item{`support`}{How much support does your manager give you? (0 to 100)}
#'   \item{`stress`}{How stressed have you felt at work this month? (0 to 100)}
#'   \item{`wellbeing`}{How would you rate your wellbeing this month? (0 to 100)}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_mediation_moderation` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("mediation_moderation")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_mediation_moderation)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("mediation_moderation")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_mediation_moderation"

#' Demo answers: Trust in a new team leader
#'
#' The answers of the `citing_sources` demo, as a plain data frame.
#' Citing the sources of a scale and a method where they are used.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 90 rows and 8 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`tenure`}{How long have you worked in this team?}
#'   \item{`trust_1`}{My team leader keeps the promises they make.}
#'   \item{`trust_2`}{My team leader looks out for what matters to me.}
#'   \item{`trust_3`}{My team leader has the skills the job needs.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_citing_sources` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("citing_sources")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_citing_sources)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("citing_sources")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_citing_sources"

#' Demo answers: Tourism services experience survey
#'
#' The answers of the `tourism_services` demo, as a plain data frame.
#' A realistic multi-scale instrument with 120 responses.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 120 rows and 19 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`visit_type`}{Is this your first visit, or have you visited before?}
#'   \item{`dm_1`}{Digital content helped me discover tourism services.}
#'   \item{`dm_2`}{Social media information was useful for planning my visit.}
#'   \item{`dm_3`}{Online promotions improved my interest in the destination.}
#'   \item{`sq_1`}{Tourism staff provided reliable service.}
#'   \item{`sq_2`}{The service environment was easy to navigate.}
#'   \item{`sq_3`}{The tourism service met my expectations.}
#'   \item{`sus_1`}{The tourism provider communicated sustainability practices clearly.}
#'   \item{`sus_2`}{The visit encouraged responsible tourism behaviour.}
#'   \item{`sat_1`}{Overall, I was satisfied with the tourism experience.}
#'   \item{`sat_2`}{The experience was worth the time and cost.}
#'   \item{`bi_1`}{I would recommend this tourism service to others.}
#'   \item{`bi_2`}{I intend to use similar tourism services again.}
#'   \item{`attention`}{For quality control, please select Agree.}
#'   \item{`comments`}{Optional comments about the tourism experience.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_tourism_services` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("tourism_services")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_tourism_services)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("tourism_services")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_tourism_services"

#' Demo answers: Visitor experience survey
#'
#' The answers of the `input_types` demo, as a plain data frame.
#' Every input type SurveyBuilder and SurveyStudio support.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 120 rows and 47 columns:
#' \describe{
#'   \item{`respondent_id`}{An ID for each respondent.}
#'   \item{`submitted_at`}{When the answers were sent.}
#'   \item{`started_at`}{When the respondent opened the survey.}
#'   \item{`data_status`}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{`respondent_name`}{Respondent display name}
#'   \item{`visit_type`}{Was this your first visit?}
#'   \item{`visit_purpose`}{What was the main purpose of your visit?}
#'   \item{`other_purpose`}{Please specify the other purpose.}
#'   \item{`information_channels__search_engine`}{Which channels helped you before the visit? Part: search_engine.}
#'   \item{`information_channels__instagram`}{Which channels helped you before the visit? Part: instagram.}
#'   \item{`information_channels__facebook`}{Which channels helped you before the visit? Part: facebook.}
#'   \item{`information_channels__youtube`}{Which channels helped you before the visit? Part: youtube.}
#'   \item{`information_channels__travel_blog`}{Which channels helped you before the visit? Part: travel_blog.}
#'   \item{`information_channels__friend`}{Which channels helped you before the visit? Part: friend.}
#'   \item{`booking_date`}{When did you make the booking?}
#'   \item{`nights_stayed`}{How many nights did you stay?}
#'   \item{`digital_ease`}{Online information made the visit easier to plan.}
#'   \item{`digital_trust`}{The online information appeared trustworthy.}
#'   \item{`digital_confusion`}{Online information made the planning process confusing.}
#'   \item{`service_matrix__Cleanliness`}{How far do you agree that each part of the service was good? Part: Cleanliness.}
#'   \item{`service_matrix__Staff helpfulness`}{How far do you agree that each part of the service was good? Part: Staff helpfulness.}
#'   \item{`service_matrix__Food quality`}{How far do you agree that each part of the service was good? Part: Food quality.}
#'   \item{`service_matrix__Transport support`}{How far do you agree that each part of the service was good? Part: Transport support.}
#'   \item{`value_slider`}{How would you rate value for money?}
#'   \item{`feature_ranking__service_quality`}{Rank the following features by importance. Part: service_quality.}
#'   \item{`feature_ranking__price`}{Rank the following features by importance. Part: price.}
#'   \item{`feature_ranking__sustainability`}{Rank the following features by importance. Part: sustainability.}
#'   \item{`feature_ranking__location`}{Rank the following features by importance. Part: location.}
#'   \item{`feature_ranking__digital_information`}{Rank the following features by importance. Part: digital_information.}
#'   \item{`feature_pairs__price__vs__location`}{Which of each pair matters more to you when choosing where to stay, and by how much? Part: price vs location.}
#'   \item{`feature_pairs__price__vs__service`}{Which of each pair matters more to you when choosing where to stay, and by how much? Part: price vs service.}
#'   \item{`feature_pairs__location__vs__service`}{Which of each pair matters more to you when choosing where to stay, and by how much? Part: location vs service.}
#'   \item{`feature_points__price`}{Divide 100 points across price, location and service by how much each matters to you. Part: price.}
#'   \item{`feature_points__location`}{Divide 100 points across price, location and service by how much each matters to you. Part: location.}
#'   \item{`feature_points__service`}{Divide 100 points across price, location and service by how much each matters to you. Part: service.}
#'   \item{`feature_influence__price__to__location`}{How strongly does each of these influence the others for you? Part: price to location.}
#'   \item{`feature_influence__price__to__service`}{How strongly does each of these influence the others for you? Part: price to service.}
#'   \item{`feature_influence__location__to__price`}{How strongly does each of these influence the others for you? Part: location to price.}
#'   \item{`feature_influence__location__to__service`}{How strongly does each of these influence the others for you? Part: location to service.}
#'   \item{`feature_influence__service__to__price`}{How strongly does each of these influence the others for you? Part: service to price.}
#'   \item{`feature_influence__service__to__location`}{How strongly does each of these influence the others for you? Part: service to location.}
#'   \item{`overall_rating`}{Overall, how would you rate your visit?}
#'   \item{`recommend`}{I would recommend this service to others.}
#'   \item{`reuse`}{I would use a similar service again.}
#'   \item{`attention`}{For quality control, please select Agree.}
#'   \item{`follow_up_permission`}{May the research team contact you for clarification?}
#'   \item{`open_comment`}{Please add any comments about your visit.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_input_types` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("input_types")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_input_types)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("input_types")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_input_types"

