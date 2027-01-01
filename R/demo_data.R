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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{attendee_type}}{Have you attended this event before?}
#'   \item{\code{age}}{How old are you?}
#'   \item{\code{attended_on}}{Which day did you attend? If you came on more than one day, choose the first.}
#'   \item{\code{attention}}{To show you are reading each question, please choose Agree.}
#'   \item{\code{suggestion}}{What should we do differently next year?}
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
#' head(demo_first_survey[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{org_1}}{The event ran to time.}
#'   \item{\code{org_2}}{It was easy to find my way around.}
#'   \item{\code{attention}}{To show you are reading each statement, please choose Disagree.}
#'   \item{\code{org_3}}{Staff were helpful when I had a question.}
#'   \item{\code{org_4}}{I struggled to work out where to go.}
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
#' head(demo_likert_scale[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{session__Lectures}}{How would you rate each part of the course? Part: Lectures.}
#'   \item{\code{session__Seminars}}{How would you rate each part of the course? Part: Seminars.}
#'   \item{\code{session__Assessment}}{How would you rate each part of the course? Part: Assessment.}
#'   \item{\code{session__reading}}{How would you rate each part of the course? Part: reading.}
#'   \item{\code{attention}}{To show you are reading each question, please choose Good.}
#'   \item{\code{format}}{How did you take the course?}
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
#' head(demo_matrix_likert[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{format}}{How did you attend?}
#'   \item{\code{sessions_attended}}{How many sessions did you attend?}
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
#' head(demo_two_group[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{confidence_before}}{Before the training, how confident were you applying this skill? (0 to 100)}
#'   \item{\code{confidence_after}}{After the training, how confident are you applying this skill? (0 to 100)}
#'   \item{\code{recommend_before}}{Before the training, would you have recommended it to a colleague?}
#'   \item{\code{recommend_after}}{After the training, would you recommend it to a colleague?}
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
#' head(demo_paired[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{attendee_role}}{Which best describes you?}
#'   \item{\code{format}}{How did you attend?}
#'   \item{\code{age}}{How old are you?}
#'   \item{\code{sessions_attended}}{How many sessions did you attend?}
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
#' head(demo_multi_group[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{day1_rating}}{How would you rate day 1 of the training?}
#'   \item{\code{day2_rating}}{How would you rate day 2 of the training?}
#'   \item{\code{day3_rating}}{How would you rate day 3 of the training?}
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
#' head(demo_repeated[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{format}}{How did you attend?}
#'   \item{\code{preferred_session_type}}{Which session type do you value most?}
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
#' head(demo_categorical[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{sessions_attended}}{How many times did you use the service in the last 12 months?}
#'   \item{\code{networking_minutes}}{In the last 12 months, roughly how many minutes did you spend with our staff?}
#'   \item{\code{overall_value}}{Overall, how much value did you get from the service? (0 to 100)}
#'   \item{\code{age}}{How old are you?}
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
#' head(demo_correlation_regression[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{sessions_attended}}{How many times did you use the service in the last 12 months?}
#'   \item{\code{will_return}}{Will you use the service again in the next 12 months?}
#'   \item{\code{satisfaction}}{I was satisfied with the service.}
#'   \item{\code{preferred_session_type}}{Which of our offers do you value most?}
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
#' head(demo_logistic[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{org_1}}{My work is planned well in advance.}
#'   \item{\code{org_2}}{I know where to find what I need to do my job.}
#'   \item{\code{org_3}}{My tasks are shared out fairly in my team.}
#'   \item{\code{org_4}}{My workplace suits the work I do.}
#'   \item{\code{con_1}}{My work is relevant to my goals.}
#'   \item{\code{con_2}}{My work challenges me enough.}
#'   \item{\code{con_3}}{My work makes good use of my skills.}
#'   \item{\code{con_4}}{My work is interesting.}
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
#' head(demo_factor_structure[1:6], 3)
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
#' @format A data frame with 150 rows and 14 columns:
#' \describe{
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{cq_1}}{The sessions were relevant.}
#'   \item{\code{cq_2}}{The material went deep enough.}
#'   \item{\code{cq_3}}{The speakers knew their subject.}
#'   \item{\code{sa_1}}{I was satisfied with the event.}
#'   \item{\code{sa_2}}{The event met my expectations.}
#'   \item{\code{sa_3}}{It was a good use of my time.}
#'   \item{\code{it_1}}{I will attend next year.}
#'   \item{\code{it_2}}{I would recommend it to a colleague.}
#'   \item{\code{it_3}}{I would pay to attend again.}
#'   \item{\code{attendance}}{Had you attended this programme before?}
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
#' head(demo_sem_pls[1:6], 3)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("sem_pls")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_sem_pls"

#' Demo answers: What makes attendees recommend an event?
#'
#' The answers of the `cb_sem` demo, as a plain data frame.
#' A CB-SEM model that fits without fitting perfectly, and how to read it.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 300 rows and 18 columns:
#' \describe{
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{pq_1}}{The sessions covered what I came for.}
#'   \item{\code{pq_2}}{The speakers explained things clearly.}
#'   \item{\code{pq_3}}{The programme was well put together.}
#'   \item{\code{pq_4}}{The timetable left room for questions.}
#'   \item{\code{ss_1}}{Staff were easy to find.}
#'   \item{\code{ss_2}}{Staff answered my questions.}
#'   \item{\code{ss_3}}{Staff treated me with respect.}
#'   \item{\code{tr_1}}{The organiser keeps its promises.}
#'   \item{\code{tr_2}}{I can rely on the organiser.}
#'   \item{\code{tr_3}}{The organiser is honest about what it offers.}
#'   \item{\code{tr_4}}{The organiser is honest about its prices.}
#'   \item{\code{re_1}}{I would recommend the event to a colleague.}
#'   \item{\code{re_2}}{I would speak well of the event.}
#'   \item{\code{re_3}}{I have posted about the event online.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_cb_sem` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("cb_sem")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_cb_sem[1:6], 3)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("cb_sem")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_cb_sem"

#' Demo answers: What makes an event worth coming back to?
#'
#' The answers of the `pls_sem` demo, as a plain data frame.
#' A PLS-SEM model with a formative construct, and how to read it.
#' The answers are made up for teaching.
#'
#'
#' @format A data frame with 200 rows and 17 columns:
#' \describe{
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{og_1}}{Registration was quick.}
#'   \item{\code{og_2}}{The signs made it easy to find each room.}
#'   \item{\code{og_3}}{The sessions started on time.}
#'   \item{\code{og_4}}{The catering suited my needs.}
#'   \item{\code{co_1}}{The content was useful to my work.}
#'   \item{\code{co_2}}{The content was up to date.}
#'   \item{\code{co_3}}{The content went deep enough.}
#'   \item{\code{va_1}}{The event was worth its price.}
#'   \item{\code{va_2}}{The event was worth my time.}
#'   \item{\code{va_3}}{I got more from the event than I paid for.}
#'   \item{\code{it_1}}{I intend to come next year.}
#'   \item{\code{it_2}}{I have next year's dates in mind.}
#'   \item{\code{it_3}}{I would come even if it cost more.}
#' }
#' @section 2 ways to load this demo:
#' **The answers only:** `demo_pls_sem` is a plain data frame, ready for any R
#' function.
#'
#' **The whole demo:** `demo <- sframe_demo("pls_sem")` loads the
#' questionnaire with its analysis plan (`demo$instrument`) and the same answers
#' (`demo$responses`), with files for the codebook (`demo$codebook_path`) and
#' the results to expect (`demo$results_path`).
#' `run_analysis_plan(demo$responses, demo$instrument)` works out the results.
#' @source Made up by the surveyframe authors.
#' @examples
#' head(demo_pls_sem[1:6], 3)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("pls_sem")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_pls_sem"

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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{attendee_type}}{In what role did you attend?}
#'   \item{\code{sessions_attended}}{How many sessions did you attend?}
#'   \item{\code{comment}}{Anything you would change about the programme?}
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
#' head(demo_branching[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{format}}{How did you attend?}
#'   \item{\code{what_worked}}{What worked well?}
#'   \item{\code{what_to_improve}}{What should we change?}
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
#' head(demo_open_text[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{crit_pairs__cost__vs__capacity}}{Compare the importance of each pair of criteria. Part: cost vs capacity.}
#'   \item{\code{crit_pairs__cost__vs__transport}}{Compare the importance of each pair of criteria. Part: cost vs transport.}
#'   \item{\code{crit_pairs__cost__vs__catering}}{Compare the importance of each pair of criteria. Part: cost vs catering.}
#'   \item{\code{crit_pairs__capacity__vs__transport}}{Compare the importance of each pair of criteria. Part: capacity vs transport.}
#'   \item{\code{crit_pairs__capacity__vs__catering}}{Compare the importance of each pair of criteria. Part: capacity vs catering.}
#'   \item{\code{crit_pairs__transport__vs__catering}}{Compare the importance of each pair of criteria. Part: transport vs catering.}
#'   \item{\code{crit_points__cost}}{Divide 100 points across the criteria. Part: cost.}
#'   \item{\code{crit_points__capacity}}{Divide 100 points across the criteria. Part: capacity.}
#'   \item{\code{crit_points__transport}}{Divide 100 points across the criteria. Part: transport.}
#'   \item{\code{crit_points__catering}}{Divide 100 points across the criteria. Part: catering.}
#'   \item{\code{crit_influence__cost__to__capacity}}{How strongly does each criterion influence the others? Part: cost to capacity.}
#'   \item{\code{crit_influence__cost__to__transport}}{How strongly does each criterion influence the others? Part: cost to transport.}
#'   \item{\code{crit_influence__cost__to__catering}}{How strongly does each criterion influence the others? Part: cost to catering.}
#'   \item{\code{crit_influence__capacity__to__cost}}{How strongly does each criterion influence the others? Part: capacity to cost.}
#'   \item{\code{crit_influence__capacity__to__transport}}{How strongly does each criterion influence the others? Part: capacity to transport.}
#'   \item{\code{crit_influence__capacity__to__catering}}{How strongly does each criterion influence the others? Part: capacity to catering.}
#'   \item{\code{crit_influence__transport__to__cost}}{How strongly does each criterion influence the others? Part: transport to cost.}
#'   \item{\code{crit_influence__transport__to__capacity}}{How strongly does each criterion influence the others? Part: transport to capacity.}
#'   \item{\code{crit_influence__transport__to__catering}}{How strongly does each criterion influence the others? Part: transport to catering.}
#'   \item{\code{crit_influence__catering__to__cost}}{How strongly does each criterion influence the others? Part: catering to cost.}
#'   \item{\code{crit_influence__catering__to__capacity}}{How strongly does each criterion influence the others? Part: catering to capacity.}
#'   \item{\code{crit_influence__catering__to__transport}}{How strongly does each criterion influence the others? Part: catering to transport.}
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
#' head(demo_mcdm_choice[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{format}}{How did you attend?}
#'   \item{\code{sessions_attended}}{How many sessions did you attend?}
#'   \item{\code{will_return}}{Will you attend next year?}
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
#' head(demo_small_sample[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{sessions_chosen__keynote}}{Which did you attend? Choose any. Part: keynote.}
#'   \item{\code{sessions_chosen__workshop}}{Which did you attend? Choose any. Part: workshop.}
#'   \item{\code{sessions_chosen__panel}}{Which did you attend? Choose any. Part: panel.}
#'   \item{\code{sessions_chosen__poster}}{Which did you attend? Choose any. Part: poster.}
#'   \item{\code{sessions_chosen__social}}{Which did you attend? Choose any. Part: social.}
#'   \item{\code{rank_priorities__content}}{Rank your reasons for attending. Part: content.}
#'   \item{\code{rank_priorities__networking}}{Rank your reasons for attending. Part: networking.}
#'   \item{\code{rank_priorities__location}}{Rank your reasons for attending. Part: location.}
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
#' head(demo_multi_response[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{survey_weight}}{The design weight of each respondent.}
#'   \item{\code{region}}{Which region do you live in?}
#'   \item{\code{satisfied}}{I am satisfied with the service in my area.}
#'   \item{\code{recommend}}{Would you recommend the service to a neighbour?}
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
#' head(demo_weighted_survey[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{workload}}{How heavy has your workload been this month? (0 to 100)}
#'   \item{\code{support}}{How much support does your manager give you? (0 to 100)}
#'   \item{\code{stress}}{How stressed have you felt at work this month? (0 to 100)}
#'   \item{\code{wellbeing}}{How would you rate your wellbeing this month? (0 to 100)}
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
#' head(demo_mediation_moderation[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{tenure}}{How long have you worked in this team?}
#'   \item{\code{trust_1}}{My team leader keeps the promises they make.}
#'   \item{\code{trust_2}}{My team leader looks out for what matters to me.}
#'   \item{\code{trust_3}}{My team leader has the skills the job needs.}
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
#' head(demo_citing_sources[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{visit_type}}{Is this your first visit, or have you visited before?}
#'   \item{\code{dm_1}}{Digital content helped me discover tourism services.}
#'   \item{\code{dm_2}}{Social media information was useful for planning my visit.}
#'   \item{\code{dm_3}}{Online promotions improved my interest in the destination.}
#'   \item{\code{sq_1}}{Tourism staff provided reliable service.}
#'   \item{\code{sq_2}}{The service environment was easy to navigate.}
#'   \item{\code{sq_3}}{The tourism service met my expectations.}
#'   \item{\code{sus_1}}{The tourism provider communicated sustainability practices clearly.}
#'   \item{\code{sus_2}}{The visit encouraged responsible tourism behaviour.}
#'   \item{\code{sat_1}}{Overall, I was satisfied with the tourism experience.}
#'   \item{\code{sat_2}}{The experience was worth the time and cost.}
#'   \item{\code{bi_1}}{I would recommend this tourism service to others.}
#'   \item{\code{bi_2}}{I intend to use similar tourism services again.}
#'   \item{\code{attention}}{For quality control, please select Agree.}
#'   \item{\code{comments}}{Optional comments about the tourism experience.}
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
#' head(demo_tourism_services[1:6], 3)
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
#'   \item{\code{respondent_id}}{An ID for each respondent.}
#'   \item{\code{submitted_at}}{When the answers were sent.}
#'   \item{\code{started_at}}{When the respondent opened the survey.}
#'   \item{\code{data_status}}{The same note on every row: demonstration data, not collected from participants.}
#'   \item{\code{respondent_name}}{Respondent display name}
#'   \item{\code{visit_type}}{Was this your first visit?}
#'   \item{\code{visit_purpose}}{What was the main purpose of your visit?}
#'   \item{\code{other_purpose}}{Please specify the other purpose.}
#'   \item{\code{information_channels__search_engine}}{Which channels helped you before the visit? Part: search_engine.}
#'   \item{\code{information_channels__instagram}}{Which channels helped you before the visit? Part: instagram.}
#'   \item{\code{information_channels__facebook}}{Which channels helped you before the visit? Part: facebook.}
#'   \item{\code{information_channels__youtube}}{Which channels helped you before the visit? Part: youtube.}
#'   \item{\code{information_channels__travel_blog}}{Which channels helped you before the visit? Part: travel_blog.}
#'   \item{\code{information_channels__friend}}{Which channels helped you before the visit? Part: friend.}
#'   \item{\code{booking_date}}{When did you make the booking?}
#'   \item{\code{nights_stayed}}{How many nights did you stay?}
#'   \item{\code{digital_ease}}{Online information made the visit easier to plan.}
#'   \item{\code{digital_trust}}{The online information appeared trustworthy.}
#'   \item{\code{digital_confusion}}{Online information made the planning process confusing.}
#'   \item{\code{service_matrix__Cleanliness}}{How far do you agree that each part of the service was good? Part: Cleanliness.}
#'   \item{\code{service_matrix__Staff helpfulness}}{How far do you agree that each part of the service was good? Part: Staff helpfulness.}
#'   \item{\code{service_matrix__Food quality}}{How far do you agree that each part of the service was good? Part: Food quality.}
#'   \item{\code{service_matrix__Transport support}}{How far do you agree that each part of the service was good? Part: Transport support.}
#'   \item{\code{value_slider}}{How would you rate value for money?}
#'   \item{\code{feature_ranking__service_quality}}{Rank the following features by importance. Part: service_quality.}
#'   \item{\code{feature_ranking__price}}{Rank the following features by importance. Part: price.}
#'   \item{\code{feature_ranking__sustainability}}{Rank the following features by importance. Part: sustainability.}
#'   \item{\code{feature_ranking__location}}{Rank the following features by importance. Part: location.}
#'   \item{\code{feature_ranking__digital_information}}{Rank the following features by importance. Part: digital_information.}
#'   \item{\code{feature_pairs__price__vs__location}}{Which of each pair matters more to you when choosing where to stay, and by how much? Part: price vs location.}
#'   \item{\code{feature_pairs__price__vs__service}}{Which of each pair matters more to you when choosing where to stay, and by how much? Part: price vs service.}
#'   \item{\code{feature_pairs__location__vs__service}}{Which of each pair matters more to you when choosing where to stay, and by how much? Part: location vs service.}
#'   \item{\code{feature_points__price}}{Divide 100 points across price, location and service by how much each matters to you. Part: price.}
#'   \item{\code{feature_points__location}}{Divide 100 points across price, location and service by how much each matters to you. Part: location.}
#'   \item{\code{feature_points__service}}{Divide 100 points across price, location and service by how much each matters to you. Part: service.}
#'   \item{\code{feature_influence__price__to__location}}{How strongly does each of these influence the others for you? Part: price to location.}
#'   \item{\code{feature_influence__price__to__service}}{How strongly does each of these influence the others for you? Part: price to service.}
#'   \item{\code{feature_influence__location__to__price}}{How strongly does each of these influence the others for you? Part: location to price.}
#'   \item{\code{feature_influence__location__to__service}}{How strongly does each of these influence the others for you? Part: location to service.}
#'   \item{\code{feature_influence__service__to__price}}{How strongly does each of these influence the others for you? Part: service to price.}
#'   \item{\code{feature_influence__service__to__location}}{How strongly does each of these influence the others for you? Part: service to location.}
#'   \item{\code{overall_rating}}{Overall, how would you rate your visit?}
#'   \item{\code{recommend}}{I would recommend this service to others.}
#'   \item{\code{reuse}}{I would use a similar service again.}
#'   \item{\code{attention}}{For quality control, please select Agree.}
#'   \item{\code{follow_up_permission}}{May the research team contact you for clarification?}
#'   \item{\code{open_comment}}{Please add any comments about your visit.}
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
#' head(demo_input_types[1:6], 3)
#' # The same answers with their questionnaire and plan
#' demo <- sframe_demo("input_types")
#' demo$instrument
#' @seealso [sframe_demo()], [sframe_list_demos()]
#' @keywords datasets
"demo_input_types"

