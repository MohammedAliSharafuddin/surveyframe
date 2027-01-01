# surveyframe 0.5.0 (in development)

This release fits the measurement and structural models a questionnaire
declares. CFA and CB-SEM are fitted through lavaan, PLS-SEM through
seminr, and PCA and EFA through psych. All 3 stay in Suggests, so the rest
of a plan runs without them and a fit that needs one says which to
install. Every fit reports each value beside the cutoff it was judged
against, and a model that fails to converge or holds a negative variance
is reported as such, with its reason, in place of normal-looking numbers.

## Highlights

* `sframe_fit_cfa()`, `sframe_fit_sem()` and `sframe_fit_pls()` fit a
  model saved in the questionnaire. `sframe_pca()` and `sframe_efa()`
  explore the items, `sframe_invariance()` compares groups, and
  `sframe_cmv_diagnostics()` screens for common method variance.
* `sframe_model_data()` settles which columns are indicators, how they are
  coded and which rows are used, so every fit reads the same data and a
  reverse-coded item loads positively.
* The plan methods `pca`, `efa`, `cfa_fit`, `sem_fit`, `pls_sem_fit`,
  `invariance` and `cmv` run with the rest of a plan, in SurveyBuilder,
  SurveyStudio, the built-in report, the Quarto report and
  `sframe_format_result()`. The `*_syntax` methods keep their behaviour.
* A higher-order construct is declared with
  `sframe_construct(constructs = )`. lavaan fits it as a second-order
  factor, with omega at the higher order and a comparison with the
  constructs correlated, and seminr fits it in 2 stages. The field is
  written to the file only when it is used, so the hash of every existing
  `.sframe` file is unchanged.
* A fit warns about a model choice that can make its estimates hard to
  read, says why and what to check, and names its cutoff as a rule of
  thumb. No warning changes the model or stops the fit.
* `sframe_registration_answers()` states each fitted block's estimator,
  missing data rule, bootstrap with its seed and cutoffs in the
  statistical models section.
* Every planned method now names its source in the plan, on SurveyStudio's
  References screen and in the report, and all 3 read 1 list. The methods
  that gained a source include McNemar's test, Cochran's Q, the Friedman
  test, item diagnostics, missing data, data quality, EFA, CFA, CB-SEM,
  PLS-SEM and the topic models. A source tied to a choice is cited only when
  it applies, such as Little's test when it ran. Counts, percentages, means
  and standard deviations need no source.

## Models

* CB-SEM runs in 2 steps: the measurement model is checked under the CFA
  contract first, and a statement says whether its checks were met before
  the paths are read. Indirect effects carry percentile bootstrap
  intervals, and a fixed seed gives the same interval on a rerun.
* PLS-SEM estimates every construct as a composite: mode A for reflective
  and composite constructs and mode B for formative ones. surveyframe does
  not run consistent PLS, and the result says how each construct was
  estimated under its main table.
* The full collinearity VIF of 3.3 applies only to the common method
  check. Indicator and structural VIF keep their own cutoffs, and a plan
  may declare others.
* A second-order factor over 2 constructs is refused in a covariance
  model, since it fits exactly as the 2 correlated constructs do, and the
  message says to declare them correlated. A path at a lower-order
  construct is refused with the name of its higher-order construct.
* The HTMT of a PLS-SEM model is now read whatever order seminr keeps its
  constructs in.
* When the PLS-SEM bootstrap cannot run, as in browser SurveyStudio, a
  warning beside the result says that no interval or p value is reported
  and that R on a computer gives them. SurveyStudio now shows a fitted
  model's table note under its table, as the reports do.
* An EFA with an oblimin or varimax rotation runs the rotation to full
  convergence. At GPArotation's default stopping point a loading near 0
  differed by platform in its 5th decimal.
* 2 teaching demos give 1 model each to judge. `cb_sem` fits a CB-SEM whose
  fit is good and whose weakest item and 1 path fall short of the plan.
  `pls_sem` fits a PLS-SEM with a formative construct. The answers of both
  are made up, and `demo_cb_sem` and `demo_pls_sem` hold them as plain data
  frames.
* `demo_sem_pls` holds the `attendance` column of its demo.

## Collecting

* A survey can be shared with 1 link for each place, such as a class, a
  mailing list or a post. Collect takes the place, a short marker and about
  how many people get the link, and makes the link. The page sends the
  marker from its address in the new column `sframe_place`, and a marker
  that is not on the list is stored as `unknown`. A Google Sheet that holds
  responses gains the column at its right-hand end. In R, use
  `export_survey(places = )`.
* The Quality screen, `sframe_quality_results()` and the report give the
  count for each place, and a burst names the places it came from. Collect
  and Quality warn of a place with fewer than 10 people or responses, since
  its marker can help identify them. A forwarded link keeps its marker. The
  list of places stays on the researcher's computer, outside the `.sframe`
  file.
* A survey for a closed group can ask for an access code before its first
  question, on the Google Sheet route. Host has the switch, off by default.
  The code is kept in the researcher's Apps Script alone, and the collector
  stores only the answers that come after a right code. A wrong code is
  refused on the welcome page. 5 wrong tries stop a visit for 10 minutes.
  The page reads the collector's reply, so the respondent sees that the
  answers were saved, and a repeated send is stored once. A code does not
  show who answered, and a respondent can pass it on. In R, use
  `export_survey(ask_access_code = TRUE)`.
* Start a new questionnaire opens Design straight after you leave a demo. On a
  slow phone it warned of unsaved changes when there were none.

## SurveyBuilder

* The model builder declares a higher-order construct from the
  constructs of a saved model, refuses the same cases R refuses with the
  same reasons, and writes the higher order into the exported syntax.

## Tests

* Each fit is compared with a direct lavaan or seminr call on the same
  invented data, and omega at the higher order with semTools values
  recorded in the test.
# surveyframe 0.4.4

This release fixes saving in SurveyStudio, makes the first Report run
faster, and fits SurveyStudio to phones, tablets and large screens. It
gives every table 1 layout in every report format, sizes each chart from
what it draws, and connects surveyframe to REDCap, LimeSurvey and Kobo.
It also prints the plan on A4, writes a decision line above each block of
generated R code, and draws its charts correctly with ggplot2 versions
earlier than 3.5.2.

Versions 0.4.4 and 0.4.5 were built separately and ship together as
0.4.4. The number 0.4.5 is kept for a later release of fixes.

## Highlights

* You can date the plan with an outside time stamp service before the first
  response, and the report says which came first.
* Save to Studio now writes the questionnaire to disk, so closing
  SurveyStudio no longer loses a survey built in Design.
* SurveyStudio fits phones, tablets and large screens, and on a phone its
  6 stages, Design, Plan, Host, Collect, Responses and Report, sit in a bar
  at the bottom of the window.
* On a phone, SurveyStudio wraps a chart's title, result line and axis title to
  the width it is drawn at. Reliability and validity, Analyse and Interpret
  say when they are working out results, and a message no longer covers a
  dialog's buttons.
* A draft in Design saves itself to SurveyStudio, Save settings opens the
  questionnaire with a title alone, and unsaved work opens again after a
  refresh. A source added before the first question is kept.
* The note `library(surveyframe)` prints is shorter. It opens with
  `launch_studio()`, names the citation command, and asks for bug
  reports, with links to the issues page, the website and the repository.
* Checking a time stamp receipt no longer lists its certificates through
  openssl, a call that could crash R on macOS.
* The data quality question in Plan can leave a person out by an answer, such as
  No to a screening question. Before, only R could set it.
* Quality says when a study has written exclusion rules that its plan does not
  set, as Analyse and the report do. The amendment dialog takes a version
  number only, and the note beside Build preview no longer overlaps itself on
  a phone.
* Responses with no ID are named in Quality and stay in the analysis. They were
  read as 1 repeated ID, and the duplicate rule could leave them out.
* Percentages in the frequency, counts, term and n-gram tables, and Mode %
  in the descriptives table, are right to the 2 decimals they print. They
  were rounded to 1 decimal first, so 23 of 54 printed as 42.60 and now
  prints as 42.59.
* The figure width, height and resolution boxes on Report are empty until
  you fill them. They held the text NA, which the browser reported as not a
  number.
* Printing a sealed study in R shows its seal: the version, the date and
  any amendments since.
* The answers of 22 demos are datasets, such as `demo_two_group`, listed by
  `data(package = "surveyframe")`. `sframe_demo()` is unchanged and gives
  the same answers with their questionnaire and analysis plan. Each dataset
  has a help page that explains its columns.
* Keyword in context counts every match. Its table stops at 20 matches unless
  the plan says otherwise, and the sentence gave the rows of the table as the
  number found.
* ANP accepts a network whose goal nothing points back to. The goal gets a
  weight of 0 and the table note says so. A network that ends in separate
  groups is still refused.
* The pairs `sframe_posthoc_results()` tests after Cochran's Q follow the
  rule of a McNemar question: the exact test when fewer than 25 respondents
  changed, otherwise chi-square with no continuity correction. `p_method`
  names the one used.
* Remove a response refuses an ID that is on 2 rows, since it would leave out
  both, and names the rows.
* Analyse and the report say when a study states exclusion rules in words and
  its plan sets none of them.
* `write_sframe()` writes an edited draft with no amendment. Once an instrument
  is sealed or amended, each change still has to be recorded.
* Interpret says Saving until your text is in the saved file, then Written.
* Another study opens with its own Sheet address, report title and authors, and
  Analyse numbers the questions as Interpret and the report do.
* After a failed send, the survey page says that the answers are kept in the
  browser and sent again when the page is next opened.
* References can change a source's key and where it is used. Every citation of
  the old key changes with it.
* The planned sample size says at once when a number cannot be used, and notes
  a sample under 30. "Presentation mode" in Survey settings is now "Question
  layout".
* The Codebook screen and the report's codebook name each method in words, and
  on a phone a long question in a report table or in Analyse's assumption
  checks keeps a readable width.
* `validate_sframe()` notes a branch rule with no value, a check with no ID, an
  analysis family it does not know, and question IDs that read as a value
  (`NA`, `TRUE`) or differ only by capitals. The file still opens.
* The plan and the References screen name the sources for mediation and
  cross-tabulation, as the report does.
* Host is a new stage that connects your Google Sheet and sends a test
  answer, and Collect shares the survey's link only once that test passes.
* Host and Collect remember the web app address, the Google Sheet link, the
  passed test and the link you share. The web app address is saved in the
  `.sframe` file with its date, in a new `collection` field outside the content
  hash. The Sheet link stays on your computer and is never put in the file. A
  new question asks for a new test and names its column.
* Seal survey, on Host and in More actions, fixes a version of the questions,
  scales and analysis plan. A draft is edited, saved, exported and shared
  freely, and its exported plan is marked Draft. After the seal each change is
  an amendment. The seal is stored in the `.sframe` file and needs no account.
  In R, use `seal_sframe()`. Exporting a plan no longer fixes it.
* The study can say where the answers are stored, who can see them and how
  long they are kept (`study$storage`). This is part of the seal.
* surveyframe 0.4.3 opens a file that holds a web app address. It refuses a
  file that holds `study$storage` and names the field, and it does not show or
  keep a seal. Use 0.4.4 or later for sealed files.
* SurveyStudio shows Draft, Sealed or Plan fixed beside the title and says why. In the
  browser it shows when your work was last saved and whether a downloaded copy
  holds it. Download a copy names each file by its version, state and time.
* Opening a file over an open study lists what differs and asks first.
* Responses opens your Google Sheet and fills the ID and time columns from the
  file you choose.
* Each MCDA result now shows its calculation steps in SurveyStudio and in
  a report appendix, and DEMATEL reads one matrix question per factor.
* `read_responses()` reads a Qualtrics CSV export as it comes, and reads
  Arabic and other UTF-8 text correctly in a C or Windows-1252 locale.
* A survey page follows the questionnaire's first language, reading right
  to left where that language is written that way, with Arabic as the
  first wording set beside English.
* The plan and the registration answers print on A4, and the first Report
  run is faster.
* `sframe_demo_qmd()`, `sframe_analysis_qmd()` and `export_google_sheet()`
  now need their folder argument, as Upgrading from 0.4.3 explains.
* Every table is laid out from 1 spec and drawn by 1 renderer for HTML, 1
  for Typst and 1 for Markdown, so the built-in report, the Quarto report,
  `render_results()` and SurveyStudio show the same headings, spanning
  groups, decimals and notes. A Typst PDF now sets an interval's bounds
  under 1 spanning heading, with APA rules above and below the header and
  below the last row. Decimals line up in a column whose cells carry
  different numbers of decimals.
* A result can declare its table's layout: decimals for each column, a
  column's kind, spanning groups, rows set in under the row above,
  footnote marks, and general, specific and probability notes.
* Charts take a size worked out from what they draw: wider for many
  categories, taller for many horizontal bars or wrapped labels. A size you
  state still wins, and `sframe_save_figures()` now sizes each chart this
  way when `width` and `height` are left out.
* `export_redcap()` writes a REDCap data dictionary and
  `export_limesurvey()` a LimeSurvey survey file. Each names the questions
  the platform cannot hold and those it holds in a simpler form.
  `read_redcap_dictionary()` and `read_limesurvey()` read such files back
  as an instrument, and `read_platform_responses()` reads a REDCap,
  LimeSurvey or Kobo response export against the instrument. Branching
  rules are written in each platform's logic with its own choice codes,
  a rule on a multiple-choice or matrix question reads each option or row,
  and 2 rules on 1 question read back as 2 rules. A show rule needs an
  answer, as on the survey page, so a follow-up stays hidden while the
  question it depends on is blank. Scales keep their scoring
  method, minimum valid count and label. The returned list names every
  question, rule and part of the instrument the file leaves out, such as
  the analysis plan and the models. The package's tests read the files
  back with surveyframe. During development a LimeSurvey file was imported
  into LimeSurvey 6, answered and exported, and read back, and its
  follow-up questions were checked hidden while their sources were blank.
  On 23 December 2026, in a REDCap 17.6.7 trial, the blank-rules,
  input_types and branching files imported with 0 errors. Follow-up
  questions stayed hidden on blank answers and showed when they should on
  the data entry form, and 1 made-up record from each project was exported
  and read back correctly. REDCap's public survey page was not tested.
  REDCap's CSV export turns a line break inside an answer into spaces.
* A new article answers where a survey runs and where its responses are
  stored, for each way of collecting.

## Dating the plan

* `sframe_date_plan()` sends the SHA-256 of the questionnaire's plan note,
  and a random number, to an RFC 3161 time stamp service, FreeTSA unless
  you give another's address, and saves its reply as a receipt (`.tsr`).
  Nothing else leaves the computer, and nothing is sent unless you ask.
  `sframe_plan_note()` writes the note itself, 2 lines built from the
  content fingerprint, so any time stamp service, an OSF registration or
  an e-mail can date it too. curl joins Suggests for the request.
* `sframe_check_plan_date()` checks a receipt offline: that it dates this
  plan, that its signature matches, that the certificate is for time
  stamping only, that it chains to a known root and that the date falls
  inside the certificate's validity. The certificates are judged by the
  receipt's date, so a receipt still passes after they expire. A receipt
  dated before an amendment still matches through the amendment log.
* `render_report(plan_receipt = )` says under the questionnaire's hash when
  the plan was dated and whether it came before the first response, and
  lists the receipt's checks in Provenance. A receipt shows that the plan
  existed by its date. It does not show that no other plan was dated.
* On Host, SurveyStudio offers Date the plan, Save the plan note and Add a
  receipt. The browser version offers the manual routes: OSF, an e-mail to a
  supervisor, or a time stamp website.
* The website's verify page checks a receipt beside its questionnaire, in
  the browser, and says when the plan was dated.
* Each response collected by a surveyframe survey page or the Shiny route
  carries the plan's fingerprint, `sframe_plan_fingerprint`, and its
  arrival time, `sframe_received_at`. The Apps Script collector sets the
  arrival time from Google's clock and adds both columns to an existing
  Sheet. The report says how many responses carry the dated plan's
  fingerprint. A preview sends neither. Responses without them read as
  before. surveyframe 0.4.3 reading strictly refuses a Sheet that has the
  new columns, so read such a Sheet with this version.

## Who holds the answers

* The Google Sheet that receives the answers can belong to a supervisor.
  Host, the `export_google_sheet()` help and the guides say how: the
  supervisor deploys the collector, and the student collects with the web
  app address alone. They also say what this cannot stop: a person sending
  invented answers through the survey.
* The guide for supervisors gains 2 sections. During collection gives a
  weekly check of the answers. Handing over the data says how to pass on
  a dated CSV copy and compare its plan fingerprint with the version the
  supervisor kept.
* When the responses came through a surveyframe collector, the report says
  after the sample sentence that respondents' identity was not verified. It
  gives how many responses carry an arrival time, and the first and last
  date. Both the standard and the full report print it.
* The standard report says beside the sample sentence what the quality
  checks flagged and how many the plan excluded, with the numbers the
  Quality screen shows. The full report keeps its Data Quality section.
* `sframe_quality_results()` looks for bursts: any stretch in which 20 or
  more responses arrived within 10 minutes, by the arrival time a
  surveyframe collector writes. `burst_count` and `burst_minutes` change
  the size, and `burst_count = NULL` turns it off. A burst never excludes
  anyone and does not count as a flag. The print method, the Quality
  screen and both reports say when it happened.

## Upgrading from 0.4.3

Code written for 0.4.3 may stop running, or read a column differently,
after these changes.

* `sframe_demo_qmd()`, `sframe_analysis_qmd()` and `export_google_sheet()`
  now need their folder argument, `dir` or `output_dir`. In 0.4.3 each
  wrote to the working directory when the folder was left out. A call
  with no folder now stops and names the argument. Add `dir = "."` or
  `output_dir = "."` to keep writing to the working directory, or use
  `tempdir()` for a temporary folder.
* `read_responses()` now reads the column of a numeric, slider or rating
  item as numbers when a word such as "ten" stands among them. The word
  is read as missing and listed with its row in
  `attr(responses, "sframe_problems")`, in the codebook warning and on the
  Quality screen. In 0.4.3 the whole column stayed text. A column where no
  value reads as a number stays text with a warning, as before. With
  `values = "error"` the read stops and names the row, column and value.
* `sframe_survey_server()` gives `on_submit` the response as a 1-row data
  frame, as `run_survey()` does, so `DBI::dbAppendTable()` takes it. In
  0.4.3 it was a named list, which `dbAppendTable()` refused. Code that
  reads `response$q1` or calls `as.data.frame(response)` works as before.
  The module's returned reactive still holds a named list.
* The RStudio add-in "Build a new questionnaire" now calls
  `addin_build_questionnaire()`, and `addin_launch_builder()` stays as an
  alias.
* `sframe_syntax_pls()` now writes a formative construct with
  `weights = mode_B`. In 0.4.3 it left the weights out, and seminr then
  estimated the construct in mode A, as a reflective composite. Fitting
  syntax generated by 0.4.3 for a model with a formative construct gave
  that construct correlation weights in place of regression weights, so
  its weights, its scores, the paths to and from it and the R squared of
  the constructs it predicts differ from the declared model. Regenerate
  the syntax and refit. Reflective, composite and single-item constructs
  are written as before. The seminr syntax that SurveyBuilder writes
  for a model changes the same way.

* Quality's missing-answer flag counts only the questions the instrument
  marks required, where it marks some, since a respondent may skip the
  others. A respondent who left only optional questions blank was flagged.
  That rate is `$missing$respondent_miss_required`, the optional blanks
  are counted apart in `$missing$optional_skipped`, and
  `$missing$respondent_miss` stays the rate over every question. A
  respondent who answered none of the
  optional questions is still flagged when that old rate passes the
  threshold, since they may have stopped early. An instrument that marks no
  question required counts every question, as before.

## Saving in SurveyStudio

* Save to Studio from the editor in its own tab now asks for the amendment
  in that tab as well, when the questionnaire has a history. The answer
  given there is recorded in SurveyStudio, so the user no longer has to go
  back to SurveyStudio's tab to finish the save.

* Save to Studio now writes the questionnaire to disk. In 0.4.3 it handed
  the survey to the running SurveyStudio only, so closing SurveyStudio
  lost a survey built in Design. The save writes `<title>.sframe` into the
  folder given by the new `path` argument of `launch_studio()`, which
  defaults to the working directory, reads the file back and shows its
  full path on the Design screen. A save replaces the file it wrote
  earlier in the same session, and a file of the same name from elsewhere
  keeps its content while the save takes the name `<title> (2).sframe`.
  Under webR, or when the folder takes no writes, the Design screen reads
  "Saved in this session" and its Download a copy button writes the file.
* A questionnaire built from a blank start in Design saves again. In 0.4.3
  the second save failed, because the builder leaves the creation time
  empty and SurveyStudio stamped a new one on every rebuild, so the content
  moved away from the hash it was read with. SurveyStudio now stamps the
  creation time once, on the first save.
* A draft saves freely until the survey is sealed or responses are loaded.
  Seal survey or the first load of responses fixes the questionnaire, and
  each later change goes through the amendment dialog. A file opened with a
  seal, an amendment log or responses is fixed from the start.
* Download a copy names the file after the questionnaire's title, version,
  state and time, as in `Visit study_v0.1.0_draft_2027-01-15_1015.sframe`,
  and replaces only the characters that file systems
  refuse. In 0.4.3 an unrecorded change made the download fail, and Chrome
  saved an error page as `download_sframe_btn.html`. The button now shows
  only when the file can be written, and the Design screen has the same
  button beside Save to Studio.
* SurveyStudio asks before the page closes or reloads while changes are
  still unwritten. Quit SurveyStudio, under More actions in the head row,
  stops R serving the app, and SurveyStudio also stops 5 seconds after its
  last browser tab closes. Option `surveyframe.studio_grace` sets that
  period in seconds.

## SurveyStudio

* SurveyStudio runs the declared plan when Analyse or Report first opens.
  Earlier it started as soon as a questionnaire and its responses were
  open, so a slow block, such as a model fit with bootstrap intervals, held
  every other screen until it finished.

* Design fits a short laptop window, such as one at 125% display scaling.
  Its heading showed twice, the save state was cut to "No chang...", the
  closed property panel kept an empty column a third of the builder wide,
  and the builder ran past the window, so the page scrolled around it. The
  head row now names the screen, the save state shows whole, the canvas
  takes the panel's space while it is closed, and the builder ends at the
  window's foot.

* A result card is headed "RQ 1". A research question made in SurveyBuilder
  carries a made-up code such as 00iknzg, and the card read "RQ 1: 00iknzg".
  When a block with such a code fails in a plan run, its message opens with
  "RQ 1" and the method, in R too. An id the researcher wrote, such as H2a,
  is still shown in both.

* On a phone, the button that saves Design and Plan reads Save. With a wide
  system font, Save to Studio ran off a window 360 px wide.

* A chart that was open stays open when the window changes width. The
  charts are drawn again at the new width, and only those in view came
  back.

* In the browser version of SurveyStudio, a method that needs a package the
  browser cannot load says in the plan and in its result that it needs R on
  a computer. The preview now bundles the packages Firth logistic
  regression needs, and tidytext for sentiment, where webR has them.

* From 900 px wide, and on Design at any width, the icon menu scrolls when
  the window is too short for its 15 icons, and an icon's name shows beside
  it on hover or focus. In a window about 550 px tall the last 5 icons could
  not be reached.

* Under each MCDA result, Analyse and Report show a closed "Calculation
  steps" panel with one tab per step and a "Download steps (.csv)" button.
  The file is long, with the columns step, row, column and value. An
  "About this method" hint carries a one-line explanation and a link to the
  method's page.

* Explore's Items view now shows a matrix question's answers, as a chart
  and a table of counts for each row. It showed "No data for this item"
  before. The chart's legend now sits in one row above the bars. Before,
  it covered the first bar.

* Quality and Missing data say they are working while they draw, which takes
  a minute or two the first time in the browser version. The screens were
  blank meanwhile.

* In the browser version, Missing data says Little's MCAR test runs in
  SurveyStudio installed in R. It asked for `install.packages("naniar")`,
  which the browser cannot do.

* Quality's summary counts "Answer columns", where it said "Items". A matrix
  question gives 1 answer column per row, so the count differed from the
  Items on Explore and Open Questionnaire.

* The Codebook screen and the report's codebook list each matrix row under
  its question, with the data column it fills, and give Reverse and Required
  as Yes or No. `sframe_codebook()` returns the rows as `matrix_rows`. The
  Quarto report now gives Yes or No too, where it used to print NA.

* A download link that is not ready yet looks disabled, and Host's Download
  Apps Script (.gs) is ready as soon as Host opens. It kept the look of an
  active button while it could not be pressed.

* At laptop width the chosen file's name on Open Questionnaire sits under
  the Browse button, Explore's item list shows a long question whole and a
  date in the amendment log stays on 1 line. Each was cut short or broken
  at 1366 px.

* At 1366 by 768 the editor on Design keeps at least 420 px of height, and
  the bar above a question's preview keeps Desktop and Mobile on its first
  row. That row was cut off at the foot of a short editor. A shorter
  window, 573 px high on a laptop, keeps the editor inside it, so the page
  does not scroll.

* SurveyStudio has a Missing data screen and a Codebook screen in the
  Responses stage. Missing data shows each item's missingness, the
  respondents by how many items they left unanswered, the missing-data
  patterns, how many respondents listwise deletion keeps and Little's MCAR
  test, or a note that the test needs the naniar package. It uses the
  respondents Analyse and Report use. Codebook shows the items, the scales,
  the plan and the models as the report's Codebook section prints them.
  Quality had given 1 line on missingness, and the rest was only in R or
  the report. `launch_studio(screen = "missing")` and
  `launch_studio(screen = "codebook")` open them.
* In the browser version of SurveyStudio, every download button now gives
  its file. The browser had cancelled each pressed download, so no file
  arrived. Studio now fetches the file itself and saves it from memory.
* On a phone, notifications sit above the bottom bar and the screen's main
  button. A notice had covered both for up to 10 seconds, so a press on
  Download right after exporting the plan landed on the notice.
* A blank start in SurveyStudio now says "No questionnaire open" and
  points to Survey settings with a short outline cue. The cue plays 3
  times and ends for good after the first tap on Survey settings. It is a
  still outline for people who turn off motion.
* The first Report run is faster. The rank effect size interval of the
  Mann-Whitney test and the Cohen's d interval of the t test now compute
  their bootstrap resamples by column, from the same draws in the same
  order, so every number stays as it was. The `two_group` demo's plan runs
  in 0.14 s, down from 0.78 s, on the same computer.
* SurveyStudio shows each result as its research question finishes. The
  Run and Report screens show "Running research question 2 of 5" while the
  plan runs, and each result card fills in on its own. A chart is drawn
  when its card is opened or scrolled into view, with a Show chart button
  in its place until then. The HTML and document reports still include
  every chart.
* SurveyStudio opens on a first screen with 3 ways to start: open a saved
  file, start a new questionnaire or try a demo. The demo list is filled
  from `sframe_list_demos()`, with `two_group` first. A demo shows the line
  "You are in a demo. Changes are not saved." with a Leave demo link back
  to the first screen, and its saves stay in the session. The `?demo=`
  link of the web version still opens a demo. While a demo or a file
  loads, the screen reads "Loading the demo" or "Opening your file".
* SurveyStudio fits phones, tablets and large screens. Below 900 px the
  6 stages Design, Plan, Host, Collect, Responses and Report sit in a bar
  at the bottom of the window, each name in full down to 360 px, and the
  screens of a stage show as tabs under the head row, which shortens a long
  stage name or title to fit the window. From 900 to 1279 px, and on Design and Plan at any width from
  900 px, the side menu is a strip of icons with a label on hover and
  focus. From 1280 px it shows its labels. Text scales with the window,
  dialogs keep their buttons in view, and on a touch screen every button
  is at least 44 px. SurveyBuilder follows the size of the SurveyStudio
  window, and its left panel is wider, so its contents fit at 1366 px. On
  a laptop window under 820 px tall the builder ends at the foot of the
  window, also when Design opens from the start screen, and the note on
  exporting the plan gives its line to the builder. On a phone the builder
  spans the whole width of the window.
* On a phone the builder runs the full width of the window, and Survey
  Settings and the other builder dialogs fill it. Their tabs scroll in 1
  row, an objective's id sits above its text, and the footer buttons wrap
  in place of running past the edge.
* On a phone each SurveyStudio screen after the start screen keeps its 1
  primary action at the foot of the window, above the bar of stages and in reach of a thumb. A
  table of 5 columns or fewer reads as a stack of cards, each value under
  its column's name, and a wider table scrolls inside its own box. An
  address field takes the full width with its Copy link under it, and a row
  of screen tabs scrolls with no scroll bar.
* The Google Sheets collector takes a test answer. Sent with the survey's
  columns, it writes the header while the Sheet holds no responses, files
  the answer on a Test tab and replies with the columns the header lacks
  and whether answers are stored literally. A copy of a template Sheet can
  therefore carry the collector with an empty column list, and a response
  that reaches such a Sheet before its test is refused with a reason.
* Host is a stage of its own, between Plan and Collect. It holds the 7
  steps that connect a Google Sheet through its Apps Script collector, and
  Collect keeps the survey file and the link to share. Until a web app
  address is in, Collect points to Host. `launch_studio(screen = "host")`
  opens it.
* The last Host step sends 1 test answer to the web app and says in plain
  words what came back: a pass, an unreachable address, a missing Google
  Sheets API service or columns the header lacks. Collect shows the link
  to share once a test has passed for the address in Host. The pass holds
  for the session and never enters the .sframe file.
* The head row of every screen names the stage, the open questionnaire and
  its save state in words: "No questionnaire open", "Not yet saved to
  Studio", "Saved in this session" or "Saved to file". The browser tab
  shows the questionnaire's title. More actions in the head row holds Open
  Questionnaire, New questionnaire, References, Amendments and Quit
  SurveyStudio.
* The Collect screen sets out the Google Sheet route as 6 numbered steps.
  The sheet address, the Apps Script file and the web app address each
  have a Copy button. Once the web app address is filled in, a field for
  the survey link to share appears with its own Copy button, since
  respondents open the page where the survey file is hosted.
* In SurveyStudio on the web (webR), the Responses screen leaves out the
  Google Sheet card, which needs the googlesheets4 package. CSV upload
  comes first there, with a line on downloading the sheet as a CSV file.
  SurveyStudio on a computer keeps the Google Sheet card.

* The Open Questionnaire screen names an open demo, as "Demo:" and its
  name, where it said "Loaded from R". In the browser version, saved work
  from an earlier visit is labelled as such, and a demo opened again from
  that saved work keeps its demo line and its lock. Leave demo clears the
  badge along with the demo.
* Quality places a chart only when the chart has something to draw. At a
  browser zoom under 100%, the empty chart had stopped the screen with
  "invalid 'height' argument".
* The save state shows once, in the head row. The sidebar no longer
  repeats it, and Design's hint now says only "Download the .sframe to
  keep it." With nothing open, "No questionnaire open" shows in the head
  row alone. After a save, Design's own state reads "Saved", and the head
  row says where.
* A demo reads "Demo, not saved" in the head row, as its banner says that
  changes are not saved. On a narrow phone the tag shows "Demo", so the
  title has room beside it. Design no longer shows "Saved" beside it in a
  demo.
* A response file without a question's column no longer loads in silence.
  With the strict column check on, Responses refuses the file and names the
  missing columns, as the check's label says. With it off, and for a Google
  Sheet, the file loads and Quality names them. The reason for a refusal now
  sits under Load responses and names the tick box, where it named arguments
  of `read_responses()`.
* A .sframe file that fails its check no longer marks the questionnaire
  already open as "Not verified". A card names the refused file and says
  which questionnaire is still open.
* In Record an amendment, the reason and the deviation report take the
  dialog's full width, and the amendment log gives the reason room to read.
* Open the demo, and Or load the bundled demo on Responses, now ask first
  when the open questionnaire has changes in no file yet or a saved study
  is open. Keep working leaves it open. With a blank start, or a demo with
  no changes, the demo still opens straight away.
* New questionnaire and Start a new questionnaire ask first on the same
  terms. Design then starts blank. Before, the builder kept the questions
  of the questionnaire Studio had dropped, and Leave demo did the same.
* On a phone the Design save state reads No changes for a new
  questionnaire with nothing in it. Before, it read Saved for work never
  saved.
* Role pickers list a variable by its label, with its id in brackets, such
  as "Perceived Usefulness (pu)". In 0.4.3 they read "pu - Perceived
  Usefulness".
* Host now has 8 steps. The new step 6 says what Google's warning that the
  app is not verified means and how to go on: Advanced, then Go to the
  project, then Allow. Host, the builder's Google Sheets tab and the .gs
  file's header also say that a computer is easiest for these steps. The
  getting started vignette's collector steps now include the same warning.
* The Interpret help no longer speaks of a right-hand column, which a phone
  does not have. It now reads "The box beside or below it shows how the
  report reads it."
* Before any responses are loaded, the Report screen opens on Reproduce
  and register, and Interpret says it needs response data, with links to
  Collect and Responses. Report had opened on Interpret and asked for an
  interpretation of results that did not exist. Report moves to
  Interpret when responses load. Each Interpret card is now headed by the
  plan's own label, "RQ 1" or "Check 1", as the plan and the report name
  it. It had shown the block's internal id, as in "RQ 1: mvws81x".
* The Questionnaire summary on Explore puts the title, the version and the
  layout each on its own line. In 0.4.3 they were joined with pipes.
* Explore's Overview shows the responses so far against the study's
  planned sample size, as a count, a percentage and a bar, and the
  stopping rule the preregistration declares. The count holds every
  response received, before the plan's exclusions and the filters. When
  either is missing, it says to set it in Survey settings under Study.
  In 0.4.3 the stopping rule lived only in the preregistration fields.
* The Google Sheet URL on Host has no Copy button, since it only copied
  back the address just pasted.
* The sample size message reads "f² = 0.15, power .80, alpha .05", as the
  Plan dialog shows them. In 0.4.3 it read "f2 = 0.15, power 0.8, alpha
  0.05".
* The Quality screen gives an attention check's type in words, such as
  "Instructional", and so does Design's table of checks. In 0.4.3 it
  showed the stored id, "instructional".
* The Quality screen's 2 duplicate lines now say what each compared. "No
  respondent ID appears on more than one row." sits beside "1 submission
  repeats the answers of an earlier one", where 0.4.3 read "No duplicate
  response rows." beside it.
* Record a change to the data opens with a plain note that the
  questionnaire stays as it is and that the log records the change to the
  data. In 0.4.3 it opened with a yellow warning, "Nothing recorded in the
  questionnaire has changed", which read as an error.
* The amendment dialog suggests the next version in a sentence, as in
  "Suggested version 1.1.0, for a design amendment." In 0.4.3 it read
  "Suggested, Design amendment: 1.1.0."
* The amendment log on the Amendments screen and in the report names what
  changed in words, such as "Version number and questionnaire details". In
  0.4.3 it printed the field names, "version, meta". The file keeps the
  field names, so `sframe_get_amendments()` returns them as before.
* The Quality screen has a Remove a response card. Removing a response
  leaves that respondent out of Quality, Reliability, Analyse and Report,
  and records a correction that names the respondent and the reason. Put
  back undoes it with its own amendment. The response file is not changed.
  The removal is held on the plan's data quality question as
  `options = list(exclude_respondents = "DEMO-051")`, which
  `sframe_quality_results()` also takes as `exclude_respondents`, so it
  needs no deviation report. In 0.4.3 Record a change to the
  data recorded words only, so the respondent stayed in every analysis.
* A flagged item under a result is named by its label, and so is its
  scale, in the flag line, in Drop from scale, in Put back and in the
  amendment text they fill in. In 0.4.3 they read "org_4" and
  "organisation". The deviation report keeps the item's id in brackets.
* A reliability result table shows each scale's label once. In 0.4.3 the
  label also stood in a first column with a blank heading.
* Open Questionnaire's summary counts research questions and checks apart,
  as the plan labels them. A study with 2 research questions and 3
  reliability checks read "Research questions 5".
* Studio's amendment log labels its columns "Content fingerprint before" and
  "Content fingerprint after", and says why a fingerprint never equals the
  file hash. The verifier page no longer calls them the file's hash.
* Studio's amendment log shows each amendment's author and, under "Signed
  off by", the second reviewer's sign-off typed in the amendment dialog, as
  the verifier page does. In 0.4.3 Studio recorded both but showed
  neither. An amendment with no sign-off reads "none".
* The Quality screen now says that `sframe_plan_quality()` gives its
  numbers in R. `sframe_quality_results()` on its own ignores the plan, so
  on the `likert_scale` demo it flagged 5 respondents and excluded none,
  where the screen, with the plan's speed cut-off of a third of the median
  time and its exclusions, flagged 6 and excluded 6. The help for both
  functions says so, and a printed `sframe_quality_results()` report notes
  when the plan sets cut-offs or exclusions it did not apply.
* Collect no longer offers the survey file as its main button before Host
  is set up and tested, and no longer suggests sending the file itself. A
  survey file from before the test had no web app address and stored
  nothing, so the Host test could be walked round. The download is now a
  secondary button, locked until a test answer passes on Host, as the link
  to share is, and the server refuses it until then. Collect says the file
  is for hosting the survey yourself or for an offline preview. Open Host
  is the screen's main button until the test passes, and Read from Google
  Sheet after it.
* On a phone, Design's head row shows the save state as a dot and 1 word,
  Saved or Unsaved, so Save to Studio gives a sign it worked. It was
  hidden. Screen readers and wider screens keep the full text.
* On a phone, a row of tabs brings its open tab into view and fades at an
  edge where more tabs lie. The Report tab "Reproduce and register" had
  opened off screen, and the stage tab "Analyse" sat cut at the edge.
* On a phone, the docked button of a screen, such as Export or Download
  CSV, no longer covers the end of the content. The page keeps space below
  its content as tall as the button reaches. Explore's figure tiles sit 2 to a row in
  place of 1.
* SurveyStudio's result tables never break a number inside itself. At
  1440 px the descriptives and regression tables had set "3.2" over "2"
  and "<.00" over "1". A table too wide for its box scrolls sideways in
  it. On a phone a result table keeps its rows and scrolls, with its note
  at the full width, where it had shrunk to a column about 90 px wide with
  the note 1 word to a line.
* On a phone, a result table such as the moderation table breaks only
  between words, where its first column had read "Beha viour al inten
  tion". The Declared plan table on Analyse scrolls sideways in its card
  with room for a long list of variables, where its fourth column had
  been cut at "Perce". A greyed button in the bottom bar is opaque, so the
  page no longer shows through it, and Browse CSV file on Responses stays
  on 1 line. The Responses help names Open Questionnaire as an entry in
  the More actions menu, and a line under Or load the bundled demo says it
  opens the Visitor experience survey demo with its responses.
* Each card under Run results in SurveyStudio now lists the assumption
  checks the plan ran, with the check, where it was run, its statistic,
  p and verdict, and how equal variances were handled. When a check fails
  and the plan declares an alternative, the card gives the reason and
  sets the reported and the planned results side by side. Before, a card
  showed no checks, and a t test that switched to the Mann-Whitney test
  carried a Mann-Whitney badge with no reason and no t test result.
* In the browser build of SurveyStudio, the Finished report now offers
  Word (.docx) beside HTML and PDF. surveyframe writes the Word file
  itself from the built-in report, with its headings, APA tables and
  charts, since Quarto cannot run in the browser. A PDF choice builds a
  print view of the report on A4, with each section on a new page and no
  buttons or folded code, and a dialog opens it in a new tab with the
  browser's print dialog, where Save as PDF writes the file. The pane
  lists the steps. Before, the PDF choice failed every time with an R
  error naming pagedown, and a student on a phone could export HTML only.
  `render_report(format = "docx")` writes the same Word file under webR.
* Export report and the PDF print view show a progress note while they
  build. In the browser the print view takes about a minute, and before
  nothing showed that it was under way.

* The Plan dialog's How many respondents? sizes a plan declared one-sided
  for a one-sided test. It gave the two-sided number, 128 where a
  one-sided t test with d = 0.5 needs 102. An F test has no direction, so
  ANOVA and regression keep their numbers.
* After a reload, the browser version says your saved work is open again
  only when a questionnaire came back. It said so with none open.
* In the browser version, Report and Plan download after a text analysis.
  Once the text analysis packages were loaded, the browser could not load
  commonmark, which both downloads need, so they failed. It now loads when
  the session starts.

## SurveyBuilder

* In the plan editor, DEMATEL's 2 sources of judgements are now one
  choice, "Where the influence judgements come from", each option with a
  sentence, and only the chosen option's picker shows.

* After a save, the editor clears its own autosaved copy, so a reload or
  the editor in its own tab no longer offers "Autosaved session found from
  0 min ago" for work that was just saved.

* The "Autosaved session found" banner sits under an open dialog, so it no
  longer covers the dialog's Cancel and Save buttons.

* Every SurveyBuilder control has an accessible name, so a screen reader
  or a browser automation tool finds each field by what it is. The
  Survey settings dialog, the Add question menu and the question editor
  also give each control a stable `id` or `data-testid`. A question's
  Move, Duplicate and Delete buttons name the question, "Move lik_1 up",
  where every row read "Move question up". The file pickers and the model
  syntax box gain names they lacked, and Studio titles the Design frame
  "SurveyBuilder: questionnaire editor". A test reads Chrome's
  accessibility tree of a fresh Studio Design screen and fails on any
  control without a name.
* SurveyStudio's Design head has "Open in own tab", which opens the
  SurveyBuilder as a page of its own. Browser automation tools such as
  Claude in Chrome read a frame as 1 empty element, so this is the route
  by which they list and fill the fields by name. Save to Studio in that
  tab updates the questionnaire Studio has open, and "Back to
  SurveyStudio" closes it. While it is open, the Design screen shows a
  note in place of the frame, and the frame returns with the saved
  questionnaire when the tab closes. The button waits until the frame's
  edits are saved, and a phone keeps the 1-row Design head without it. If
  Studio's own tab closes first, Save in the editor tab downloads the
  `.sframe` file.
* A question's text, section introduction, help text and placeholder
  update the preview as they are typed, after a short pause. Each pause is
  1 undo step. They applied only when the field lost focus.
* Plan hides the question panel at every width. Variables and model already
  lists the questions, and survey settings open from the Preregistration
  fields tab, so the plans take the panel's width.
* The scale dialog has a Source field that cites the work a scale was
  adapted from, for example Davis (1989), from the questionnaire's
  references. The link is the reference's `scale:<id>` target, which the
  .sframe format already holds, so files keep their schema. The plan's
  table of scales gains a Source column when a scale cites one, and the
  report already prints it with the scale.
* The scale dialog lists the scales already defined, each with Edit. Edit
  fills the dialog with the scale's label, items, reverse-coded items,
  minimum valid items and source. Saving a new scale under an ID already
  in use asks before replacing that scale. In 0.4.3 the dialog always
  opened blank, and such a save replaced the scale without a word.
* Each author row has a Fetch button beside the ORCID iD. It reads the
  author's public ORCID record and fills the name and the current
  employer as the affiliation, keeping anything already typed. Pasting a
  valid iD into a row with no name fetches on its own. A request goes to
  ORCID only then. A wrong iD is named under its box as it is typed.
* Each author can tick their CRediT roles (Contributor Roles Taxonomy,
  ANSI/NISO Z39.104-2022), such as Conceptualization or Methodology.
  `sframe_author()` takes them as `credit_roles`, the plan and the
  report print them, and the .sframe file holds them as an optional
  `credit_roles` array in each author entry. This is the one schema
  change in 0.4.4, made in sframe-schema v0.4-draft. Files without roles
  are written and hashed as before.
* A survey page reads right to left when the questionnaire's first
  language is written that way: Arabic, Central Kurdish, Dhivehi, Hebrew,
  Pashto, Persian, Sindhi, Uyghur, Urdu or Yiddish. The page takes its
  `lang` and `dir` from `meta$languages` in `export_survey()` and in
  SurveyBuilder's Preview, and its borders, ticks and text alignment
  follow the direction.
* A survey page's own wording follows the questionnaire's first language
  too, with Arabic as the first set beside English: the consent box, the
  buttons, the progress line, every error message and the thank-you
  screen. Any other language reads English, as before. Wording the
  researcher set, such as a submit label or a thank-you message, is shown
  as written. A new survey in SurveyBuilder stores a button label only
  when the researcher types one, so an Arabic survey shows Arabic
  buttons. `export_survey()` writes the page as UTF-8 whatever the R
  session's locale.
* SurveyBuilder leaves the boxes for the submit label, the start label,
  the welcome page's wording and the thank-you message empty when nothing
  is set. Each shows as its placeholder the wording respondents will see,
  in the survey's language, and the placeholders change with the Language
  setting. The boxes had shown "Submit", "Start Survey" and "Thank you for
  participating." in English. A new survey stores none of this wording
  until the researcher types it, so it opens at its first question until
  an introduction or a consent statement is added. It had started with an
  English welcome title, introduction and consent statement. Wording a
  saved survey holds is kept.
* Plan cards show a plan's status in words, such as "Valid plan". In 0.4.3
  a card read "Valid_plan".
* The Survey settings row now reads "Title, authors, study, header and
  references", and "Title, authors, study and header" inside SurveyStudio.
  In 0.4.3 it named pages, which are not set there. Its first step no
  longer offers a welcome page or a thank-you page, and inside SurveyStudio
  the References tab says that references are added and edited on the
  References screen.
* The effect box in the Plan dialog shows f² for a regression.
* The sample size calculator in the Plan dialog starts with an empty effect
  size each time a plan opens or its method changes. It kept the value from
  the last plan, so a d of 0.5 from a t test plan was read as f squared in a
  regression plan. A result now goes as soon as the effect or the power
  changes, and a result that arrives after a change is not shown. The effect
  field is labelled "Expected effect size" under the heading "How many
  respondents?".
* On a phone, the Survey settings dialog's tabs show in 1 row that scrolls
  sideways, each tab full height, and the open tab scrolls into view. The
  row had shrunk to a bar about 6 px high, so Study and the other tabs
  could not be reached.
* On Survey settings each author is a card of labelled fields, Name,
  ORCID iD with Fetch, and Affiliation, styled like the dialog's other
  fields, with the CRediT roles under them. An objective's id and text sit
  in the same field boxes, and the text wraps in its box. On a phone the
  author fields and roles stack, where the objective text had sat on 1
  cut-off line. The Name box, the ORCID iD box and Fetch share one top
  edge and one 44 px height. The ORCID iD box had sat about 8 px below
  the Name box.
* On a phone the question list has its own Try it, so the whole survey can
  be tried without opening a question. Try it now takes the full height of
  the pane, with the survey's own page as the 1 scroll, and Questions
  returns to the list. It had sat in a short box under a question's editor.

* Renaming or removing a matrix row in SurveyBuilder drops that row's
  label. The label stayed under the old row, and R then refused the saved
  file.

## Survey pages

* A Shiny survey keeps 1 identifier for each respondent's response across
  every press of Submit, in `response_id` and `respondent_id`. Each press
  made new identifiers, so a save that reached the database and then
  reported an error was stored twice when the respondent pressed Submit
  again. A store that keys on the identifier now keeps 1 row. A press of
  Submit after the survey is complete, such as a double click, submits
  nothing.

* A respondent whose answers could not be saved reads a plain message that
  says so and that they can try again. The error itself, which can name a
  database host, a table or a user, is no longer shown to them. It goes to
  the R console as a warning. This holds for `sframe_survey_server()` and
  for `run_survey()`.

* A number question also takes the digits of Devanagari, Bengali, Tamil,
  Thai and the other scripts with their own digits. The Hindi digits for 25
  typed on a Hindi keyboard were dropped and now store 25.

* On a right-to-left page with no interface strings of its own, such as
  Persian or Dhivehi, the English progress line reads in order. It read
  "of 5 answered 3".

* A number question takes Arabic-Indic and Persian digits, and the Arabic
  decimal separator, typed on the exported page, in SurveyBuilder's Preview
  and in `run_survey()`, and stores them as 0 to 9. A browser set to English
  refused them, so the field stayed empty and the question could not be
  answered from that keyboard.
* On a right-to-left page in a language with no wording of its own, such as
  Persian or Dhivehi, an English message keeps its full stop at the end.
* The help for `sframe_instrument()`, `run_survey()` and the survey module,
  and the Language box in SurveyBuilder, say that the page's own buttons
  and messages have English and Arabic wording only, and that only the first
  language code counts.

* A matrix item takes `row_labels`, keyed by the row as `matrix_items` names
  it, so a row shows in the survey's language and keeps its key, and so its
  column. A row's text was also its column name, so translating a row renamed
  its column, and 2 language versions of 1 instrument stored different
  columns. `validate_sframe()` names a label for a row the matrix does not
  have.
* A matrix question can take a compact layout: `render$matrix_style = "compact"`
  for the survey, or `matrix_style` on 1 matrix item, which wins. Each row shows
  a number button per answer in place of a radio column, and on a phone the row
  label spans the card with the buttons beneath it and a legend of the numbers
  stays in view. The radio stays in the page, so keyboard use, screen readers
  and required questions work as before. The numbers show in the page's own
  digits (Arabic-Indic for Arabic, Persian for Persian and Urdu) and the stored
  answers stay the plain codes. A research team chose this layout in a
  2-language field test of a 10-factor DEMATEL panel: one factor page on a
  phone is 1,667 px tall against 3,112 px in the standard layout. The standard
  layout is the default and draws as before. Set it in SurveyBuilder's Survey
  settings (Matrix layout) or on a matrix question.
* The DEMATEL influence strip shows the study's own anchors when the item
  names a choice set with the values 0 to 4. It showed the built-in None to
  Very high whatever the study had declared.
* The response CSV a respondent downloads ends with a line break, so every
  reader takes its last row as a complete line.

* The thank-you page heading reads "Thank you" in sentence case, in the
  static survey, `run_survey()` and the Shiny module.
* Respondents now see the survey's respondent title only: the welcome
  page title, or the survey title when no welcome title is set. The pages
  showed the survey title, often the study's working title, above the
  questions under another title from the welcome page, with the study's
  research description and its citations below it. This holds for
  `run_survey()`, the survey module, `export_survey()` and SurveyBuilder's
  preview and exported survey. The description is no longer written into
  the survey page at all. SurveyBuilder's settings now say which title
  respondents see and that they never see the description.
* The welcome page shows 1 consent statement. When the study sets its own
  statement and consent is required, that statement labels the checkbox.
  The page had shown the statement in a box and a fixed checkbox "I have
  read and consent to participate." under it. With no statement the
  checkbox carries that default wording, in the page's language in the
  exported survey. A survey that requires consent with no introduction
  and no statement now shows the welcome page with its checkbox. The
  exported survey had opened on an empty page, and `run_survey()` had
  skipped consent. This holds for `run_survey()`, the survey module,
  `export_survey()` and SurveyBuilder's preview and exported survey.
* `run_survey()` and the Shiny survey module show their own wording in the
  questionnaire's first language, from the wording table the exported
  page uses: the start button, the consent checkbox, the progress line,
  Back, Next and Submit, the ranking, slider and comparison controls,
  every message and the thank-you screen. An Arabic survey reads in
  Arabic, right to left, with `lang` and `dir` set on the page. Any other
  language reads English, and wording the researcher set is shown as
  written. A few English lines now read as on the exported page, such as
  "2 of 5 answered" for the progress line, "Thank you for participating."
  as `run_survey()`'s default message and "9 (Price)" to "Equal" for the
  steps of a pairwise comparison.
* `run_survey(save_responses = "csv")` reads the response file's header
  as UTF-8 from the file's bytes and writes each row as UTF-8, whatever
  the R session's locale. In a session that is not UTF-8, such as
  `LC_ALL=C` or an older Windows R, an Arabic column name failed its check
  against the instrument and stopped the survey, and an Arabic answer
  reached the file as `<U+0646>` codes. "Download my response (CSV)"
  writes UTF-8 too.

* `row_labels` given as a named character vector now survives
  `write_sframe()`. `validate_sframe()` accepted it, the names were lost in
  the file, and `read_sframe()` refused it.

## Reading responses

* The `matrix_likert` demo keys its fourth row `reading`, so its column is
  `session__reading` and R users no longer quote it with backticks. The
  item's `row_labels` shows the row as Reading materials, and the R survey,
  the codebook, the item labels, SurveyStudio's Explore counts and the matrix
  chart now show a matrix row's `row_labels` text as the builder already did.

* The Google Sheets collector writes to the Sheet in `TARGET_SHEET_URL` when
  its script is standalone. A script made at script.google.com in place of the
  Sheet's Extensions > Apps Script has no Sheet of its own, so every response
  was lost while the page still thanked the respondent. A script bound to its
  Sheet writes there as before, and a standalone script with no URL replies
  with an error that says what to do. `export_google_sheet()` fills the URL
  from `sheet_url`.
* `export_google_sheet()` makes `output_dir` when it does not exist yet, as
  `export_survey()` does.

* `read_responses()` reads a Qualtrics CSV export as it comes, and so does
  the Responses screen in SurveyStudio. The 2 rows Qualtrics puts under the
  column names had been read as 2 respondents. They are now dropped with a
  message, and Qualtrics's own columns, such as `StartDate` and
  `ResponseId`, count as metadata in a strict read.
* `read_responses()` reads Arabic and any other UTF-8 text correctly in an R
  session with a C or Windows-1252 locale, such as `LC_ALL=C` on Linux or an
  older Windows R. The encoding now comes from the file's bytes. Those
  answers had come back silently as raw bytes, and an Arabic choice answer
  was listed as an undeclared code.
* `read_responses()` reads a Windows-1252 file, as Excel saves "CSV" on
  Windows, and converts it to UTF-8 with a message naming the encoding. A
  file with an accented letter in a column name had stopped with "invalid
  multibyte string", and accented answers came back as raw bytes. A file
  whose bytes Windows-1252 cannot decode is read as Latin-1. A UTF-8 file
  reads as before, with no message.
* A response file whose last line ends at its last character, as the survey
  page's own "Download my response (CSV)" file does, now reads quietly. Base
  R's "incomplete final line" warning about it is dropped.

## Analysis

* In the declared plan and the codebook, a scale method declared with no
  variables names the scales it runs on, "Every scale: organisation". The
  Variables cell was blank.

* DEMATEL reads 1 matrix question per factor. A panel that asks how
  strongly each factor influences the others, 1 matrix question per factor
  with the other factors as its rows, names those questions in the new
  `influence_items` role. `sframe_influence_matrix()` builds each
  respondent's influence matrix with a zero diagonal, drops and counts a
  respondent with a missing or out of range answer, and averages the rest.
  The DEMATEL step tries this role before a `pairwise` item, and its note
  names the respondent count. `validate_sframe()` refuses rows that do not
  resolve to 1 question per factor, and SurveyBuilder's plan editor offers
  DEMATEL's 2 routes, of which exactly 1 is filled.

* Each of the 10 MCDA methods returns its calculation steps as
  `result$steps`, an ordered list of steps that each hold an id, a title,
  a table of numbers and a one-line note built from the data. The steps come
  from what the method already computed, so they always agree with the
  result. TOPSIS shows its normalised and weighted matrices, the ideal and
  anti-ideal, both distances and the closeness. VIKOR shows S, R and Q and
  its 2 acceptance conditions. MOORA, SMART, WASPAS, PROMETHEE II, ELECTRE
  I, AHP, ANP and DEMATEL show theirs in the order they compute them.
  DEMATEL adds the MMDE threshold of Li and Tzeng (2009) as a sensitivity
  check, marks the links that pass only 1 of the 2 thresholds and leaves
  out one respondent at a time, giving Kendall's tau on prominence and the
  number of factors whose role changes. The DEMATEL total relation matrix
  and the ELECTRE pairs table move into the steps, so each shows once.

* An MCDA result's sentence cites the method's original source, and its
  table and figure notes keep only the abbreviations, the threshold and the
  notes on the data, with each range read from the results. The generic
  explanation of each method moves to its page on surveyframe.org, which
  the steps appendix links. The results page no longer shows an MCDA
  method's interpretation prompt, and no report ever exported it.

* A scale now scores the rows of a matrix question. Each row answers with
  1 number in its own column, `<matrix id>__<row>`, so a scale lists the
  rows it scores by those names, such as `"session__Lectures"`.
  `score_scales()`, `sframe_reliability_results()` and
  `sframe_item_results()` read each row on the matrix's choice set, and
  `reverse_items` reverses a row on it. In 0.4.3 a scale could not list a
  matrix at all. A scale that lists the matrix's own ID is still refused,
  and the message now names the rows to list. SurveyBuilder's scale dialog
  and SurveyStudio's scale editor offer each row of a matrix in place of
  the matrix, and a row taken off the matrix, or the matrix deleted,
  leaves the scale. The .sframe format already held these names, so files
  keep their schema.
* `sframe_reliability_results()` gives Cronbach's alpha and alpha with
  each item left out when psych is not installed, from the same formulas
  in base R, so reliability runs in the browser build, which installs
  psych only when the app names it. The numbers match `psych::alpha()` on
  the bundled demos. Omega still needs psych, and without it the result
  carries a note that says so.
* An attention check on an item that branching hides from some
  respondents now counts only the respondents who saw it. The rest are
  counted as not shown in `sframe_quality_results()`, the report and the
  Quality screen, and the pass rate is taken over the respondents who saw
  the item.
* A group comparison with fewer than 2 respondents in a group now names
  the group and its n, for example "Too few responses in group 'Never'
  (n = 1) for this test. Each group needs at least 2." The 2-group tests,
  one-way ANOVA and the Kruskal-Wallis test give this message.
* An assumption check no longer calls normality "met" beside a
  Shapiro-Wilk p under .05. Where the skewness is under 1 the check still
  keeps the planned test, and the sentence now says so: "Normality is not
  met in In person (W = .93, skewness = 0.54, p = .040) and Online (W =
  .92, skewness = -0.61, p = .023), but with a skewness under 1 the
  departure is mild, so the planned test stands." The decision line above the generated R code leaves normality
  out of what was met.
* The reason a plan switched to its declared alternative joins its parts
  with "and", where 0.4.3 used a semicolon.
* A linear regression's APA line gives each predictor after R², F and p,
  for example "For "How many times did you use the service in the last 12
  months?", β = 0.52, 95% CI [0.33, 0.71], t(57) = 5.39, p < .001." A
  categorical predictor gives B with its 95% CI for each indicator term.
  β's 95% CI comes from the model refitted on the standardised outcome and
  numeric predictors, which equals B's interval times SD(x) / SD(y), and
  the result keeps it in the `beta_ci_low` and `beta_ci_high` columns of
  `coefficients`. In 0.4.3 the line gave only R², F and p, and no result
  gave an interval for β, though a decision rule asked for the effect size
  with its CI.
* A linear regression's assumption check adds VIF for each numeric
  predictor, met under 10, and Cook's distance, met when no case is over 1,
  beside residual normality. Its note gives the values, for example "VIF
  is 1.00. The largest Cook's distance is 0.14, with 1 case of 60 above
  4/n = .067." The method registry listed both checks, and 0.4.3 ran only
  residual normality. SurveyStudio now shows each result's assumption
  check under its table, as the report does.
* A significant t test or Mann-Whitney result names each group as a group,
  "higher in the In person group (M = 6.80, SD = 2.14) than the Online
  group (M = 4.90, SD = 2.23)". In 0.4.3 it read "higher in In person",
  with the label's capital in the middle of the sentence. A paired result
  names its measures as before. The shipped results of `two_group` and
  `small_sample` and the 2 method pages carry the new wording.
* The item-rest r and the corrected item-total r drop their leading zero
  in result tables, as APA 7 sets a correlation. In 0.4.3 they printed
  "0.62" beside floor and ceiling proportions printed ".34".
* `sframe_reliability_results()` checks for GPArotation before it runs
  omega. Without it, omega is left out with a note that names the package
  and how to install it, and the APA line no longer carries psych's own
  message, "I am sorry, you need to have the GPArotation package
  installed". GPArotation is now in Suggests.
* Little's MCAR test says why it did not run. Without naniar the message
  names the package and how to install it. In 0.4.3 it said only that "an
  optional package" was needed, and gave the same words when the items had
  nothing missing to test.
* The plan's data quality question can state a preregistration's
  exclusions in full. `straightline_scope = "survey"` flags a respondent who
  gave the same answer to every rating question in the survey, and
  `"both"` runs that check beside the check within each scale and grid.
  `exclude_answers` names a question and the answers that exclude, such as
  `list(student = "no")`, and a respondent who gave one is excluded whatever
  else they answered. Both are options of the quality question and
  arguments of `sframe_quality_results()`, and `validate_sframe()` checks
  the question ids and codes. SurveyBuilder's Plan dialog sets the
  straight-lining scope.
* The plan and the registration answers state the quality question's
  rules as the Quality screen runs them, with which exclude and which only
  flag: the speed cut-off, missing answers, straight-lining, duplicate
  submissions and the screening answers. In 0.4.3 they named the method
  only.
* Drop from scale says beside the flagged items, and in the amendment
  dialog, that the items were flagged after the data were collected, so a
  drop departs from the plan and is recorded as a design amendment with a
  deviation report.

## Text analysis in other languages

These changes alter some counts the text methods give, so a result run on
0.4.3 may differ. Each change makes the same word count once however it
was typed.

* A web or email address in an open answer is removed before the text is
  split into words. It became words such as "https", "www" and "com",
  which then led a term frequency table. An answer that is only an address
  has no words left, so it counts as blank.
* A curly apostrophe (U+2019 or U+2018) or a modifier letter apostrophe
  (U+02BC) inside a word now counts as a straight one. "don’t" was
  split into "don" and "t", and it now counts as "don't", which the
  English stop-word list removes.
* An accented letter typed as 1 character and the same letter typed as a
  base letter with a combining accent now count as the same word. "café"
  typed 2 ways counted as 2 terms. Text is put in Unicode normalisation
  form C with tables built into surveyframe, so the counts do not depend
  on which optional packages are installed.
* The zero-width non-joiner (U+200C) and joiner (U+200D) are kept inside
  a word. A Persian word written with a non-joiner was split in 2.
* Sentiment gives no scores for a questionnaire whose language is not
  English, or for answers that mostly use another script, and says why.
  The Bing word list holds English words only, so German "die" scored
  negative and 15 Arabic answers came out 0.0% positive. An English result
  now says how many answers contained no word from the list.
* The sentiment note and the help page for `sframe_plot_sentiment()` say
  that negation is not taken into account, and the note counts the
  answers with a negating word just before a scored word.
* `sframe_term_context()` finds a phrase of 2 or more words, such as
  "pool area". It found nothing for a phrase before.
* The LDA and STM topic models give a plain message when the answers hold
  no more distinct words than the topics asked for, or are all the same
  once cleaned. STM stopped with an internal error, and LDA returned 4
  identical topics from 15 identical answers.
* The note under a text table says when the English stop-word list is
  applied to answers in another language, and points to the
  `stop_words` option. The top Arabic term had been the word for "in".
* STM gives a plain message when too few words are shared between answers,
  as in Thai, Chinese or Japanese answers, which are not split into words,
  and in Tamil. It stopped with an internal error about spectral
  initialisation.
* An emoji's variation selector is no longer counted as a word, and blank
  answers no longer decide the language a result is read in.
* A term or n-gram result with nothing to show says so. It named a top term
  "none".

## Reports

* A PDF report made through Typst, used where no LaTeX is installed,
  prints each table's note once. Earlier the note followed the table twice.

* A report printed to PDF from the browser keeps every number and short
  heading whole. Earlier every table cell could break anywhere, so 50
  printed as "5" above "0". Only a cell holding a long unbroken string,
  such as a hash or a link, breaks inside it, and a table still wider than
  the page is shrunk to fit. A figure caption prints on the page of its
  chart.

* A report with an MCDA result ends with an appendix of calculation steps,
  with 1 section per result headed by its research question, such as
  "Calculation steps for RQ1". The HTML report puts each step in a
  closed block that opens on a click, and Word and PDF number the step
  tables in APA style. Each section gives the method's equations in 1
  block and links its page on surveyframe.org.

* A result table that carries its labels as row names, such as a cross
  table, now prints them as its first column in the browser report and the
  Studio result, headed by the row question. The browser report dropped
  them.

* A frequency table names its missing answers "Missing", and its chart
  still shows the answers alone. The last row showed a count with no label.

* Skewness and kurtosis keep 2 decimals. A kurtosis near 0 widened the
  column to 4 decimals.

* A plan whose measurement checks serve no objective numbered its first
  research question after them, so it printed as "RQ 4: RQ1: To what extent" in the
  plan, the report and the registration answers. When the study links
  blocks to objectives, a reliability, item diagnostics or data quality
  block linked to none is now labelled "Check 1", "Check 2", and the
  research questions are counted among the other blocks. A research
  question left unlinked stays an RQ, and the report still names it as
  serving no objective. A number typed in front of a question prints once. The registration answers list
  the checks under the analyses and leave them out of the hypotheses. A plan
  with no objective links keeps "RQ 1", "RQ 2" by place.
* `sframe_registration_answers()` sets the answers as a document. A cover
  table carries the study, the authors, the version and the full hash. The
  questions the registry's form answers from its own lists (licence,
  subject, study type, blinding) are gathered in one box, each with the
  option to pick. Each question carries the registry's number, such as Q21
  on OSF, with the registry's prompt under it in place of an "Asks" line.
  The questionnaire, the indices, the models and the inference criteria
  are tables, with a rating scale's labels named once in a note, and each
  research question lists its hypotheses under it. A citation typed as
  plain text, such as "(Davis, 1989)", now reaches the reference list.
  Word and PDF copies follow the same order.

* The plan prints the questionnaire as a respondent meets it. Each
  question is its own list item with its item id and type, and its answer
  options follow 1 per line. Section breaks are headings, and a run of
  Likert items that share 1 answer set prints the set once above the run.
  A citation in a question's wording or options resolves as it does in
  the rest of the plan. The other bullet lists of the HTML plan are
  escaped 1 entry at a time in the same way.
* The plan and the registration answers now print on A4 with 20 mm and
  18 mm margins. Each page carries the questionnaire title, its short hash
  and the page number in the footer. "The questionnaire" and "Pre-declared
  analysis plan" each start a new page, a heading stays with the text that
  follows it, each research question keeps to 1 page where it fits, and a
  table keeps its caption and header row with its first rows. A "Print or
  save as PDF" link sits at the top of both documents on screen, because
  the browser build has no Quarto and its HTML is the copy people print.
  In the registration answers each registry question prints as a small
  grey heading, and an entry the registrant picks on the registry's own
  form is marked with a rule at its left.
* Each block of R code that surveyframe writes for a result, in a report
  and in SurveyStudio, opens with 1 comment line that names the decision it
  carries out: the research question's id, the method, and the reason
  surveyframe gives where it holds one, such as "# RQ1: Independent t test,
  because normality and n >= 30 are met". The code and its numbers are
  otherwise unchanged.
* `render_report()` now stops at once with a clear message when
  `output_file` names an existing folder. The message shows the same call
  with a file name inside that folder. The qmd source is itself a folder,
  so `format = "qmd"` writes into an empty folder and stops on one that
  already holds files, as in 0.4.3.

* A report or plan written in the browser, where Quarto cannot run, now
  says so at its top and names the way to the full document: render the
  reproducible source in RStudio or Positron. The Export report note on
  SurveyStudio's Report screen says the same. Before, both asked the
  reader to install Quarto, which the browser version cannot use.
* With Quarto installed and no copy of surveyframe its R session could
  load, as after `devtools::load_all()` alone, `render_report()` quietly
  wrote the short built-in page, whose banner asked the reader to install
  Quarto. Word and PDF stopped with Quarto's raw error. The HTML page and a
  warning now say that Quarto is installed and could not load the
  surveyframe package, and Word, OpenDocument and PDF stop with the same
  message. Install the package and render again for the full report.

* The reproducible source of a plan with a design weight reads its
  responses back with the weight column. The weighted_survey demo's
  Download source stopped with "1 undeclared column found in response
  data: survey_weight". The R setup printed above each result declares
  the weight column too.
* `render_report()` writes the file named in `output_file` into the folder
  given in `output_path`, as its documentation describes `output_path`. In
  0.4.3 that pair stopped with "`output_path` names a folder". A folder
  named alone still stops with that message.
* Tied modes in the descriptives table are joined with "and", as in "In
  person and Online", and the codebook lists a question's options with
  commas and "and", as in "in_person = In person and online = Online". In
  0.4.3 both used semicolons, and so did the table's note.
* The 2 CRediT writing roles read "Writing (original draft)" and "Writing
  (review and editing)", in reports and in the builder's author list. In
  0.4.3 they read "Writing - original draft" and "Writing - review &
  editing". The ids in the file are unchanged.
* The report's provenance says "verified by read_sframe()" only while the
  instrument still hashes to the content `read_sframe()` verified. An
  instrument changed in memory after it was read now reads "changed since
  it was read, so this content is not verified".
* Every research question with a planned decision rule now says what its
  result means for that rule, in the HTML report, the Word, OpenDocument
  and PDF reports and the Interpret card in SurveyStudio: "H0 rejected:
  p = .001 is below .05." or "H0 kept: p = .210 is not below .05." A
  regression, a factorial ANOVA or an ANCOVA says it for the whole model
  and for each predictor or effect. A rule with no p threshold, such as a
  confidence interval or a reliability cut-off, says to judge the result
  against the rule as written. Before, the report printed the rule and the
  result and never said which way the rule went.
* Every report lists each amendment in its main text, in an Amendments
  section after the study: its kind, its date, its reason, what it changed
  and its deviation from the plan, with the version the latest amendment
  left. A preregistered study reports these in the main text. The standard
  report gave only the number of amendments and sent the reader to the full
  report. The top of the report still counts them.
* The full report's missing-data section counts the respondents who left 0,
  1, 2 or more items unanswered and says how many listwise deletion keeps.
  It printed a row for every respondent, 3 pages of zeros for the two_group
  demo. `sframe_missing_data_results()` still returns that row for each
  respondent in `respondent_missing`.
* The PDF report draws its charts 6.2 by 4.5 inches, the text width of an
  A4 page. Quarto's own 5.5 by 3.5 inches squeezed them, so the axis title
  was cut off and the line above the chart lost its start. A size given in
  `render_report(figures = )` still wins.
* `render_results()` no longer prints a significance legend under each
  table. The tables give each p value and mark none with stars.
* On a phone, the built-in and Quarto HTML reports stay as wide as the
  screen. A wide table and the R code scroll in their own boxes, and a long
  link in the references breaks onto the next line. Both pages scrolled
  sideways at 390 px before.

## Charts

* Charts fit to the export width with ggplot2 versions before 3.5.2, which
  lack `get_labs()`. surveyframe reads the chart labels from the plot
  there, and a legend hidden with `guides()` stays hidden.
* The chart of a group comparison (t test, Mann-Whitney, one-way ANOVA,
  Kruskal-Wallis, ANCOVA) and of a paired comparison no longer shows a
  legend titled "group" or "condition" that repeated the x axis. Where a
  legend shows, its title is the question's wording.
* The title of a chart's upright axis now wraps to the figure's height, so
  a long question no longer runs past the plot and over the subtitle.
* A chart of counts marks whole numbers only. With 1 or 2 answers its axis
  read 0.00, 0.25, 0.50. Weighted counts keep their decimals.

## Validation

* `validate_sframe()` checks `render$matrix_style` and an item's
  `matrix_style`, and names a value other than "standard" or "compact".
* `write_sframe(new_instrument = TRUE)` writes a file built or edited by hand
  and read with `verify = FALSE`, under its own title and version and with a
  fresh hash. It was refused both ways: unverified without the flag, and
  "Nothing changed" with it.

* Messages call an analysis-plan entry a research question, as the help
  and the vignettes do. A plan entry that names an undeclared objective now
  reads "Research question P1 names objective 'O1', which the study does
  not declare." The validator, the amendment dialog, `sframe_drop_items()`
  and the reference checks use the same term.
* A scale of 2 items reads "both items needed" in the plan and "both items"
  in the registration answers. In 0.4.3 they read "all 2 items needed" and
  "all 2 items".
* The registration answers write each scale's missing-answer rule, each
  analysis role and each model's constructs without semicolons. A model now
  lists each construct with its items in brackets, such as "intention
  (it_1, it_2 and it_3)".
* `validate_sframe()` no longer notes a reliability, item diagnostic or data
  quality check as a research question that names no objective. A check
  serves no objective by design.
* The error for an edited .sframe file now names "Hash of the content now"
  and "Hash stored in the file". In 0.4.3 it read "Expected hash" and
  "Stored hash".
* The plan, SurveyBuilder's plan cards, Analyse's Declared plan table and
  the registration answers name Welch's t test for an independent samples
  t test, as it runs unless the plan sets `var_equal`. The Plan dialog no
  longer lists equal variances as an assumption of Welch's t test. A
  declared fallback, such as the Mann-Whitney U test, prints with the rule
  that switches to it in the plan, on the plan cards and in the
  registration answers.
* Before you register no longer says the plan states everything a
  preregistration asks for. With every field filled it says a registry may
  ask for more.
* `validate_sframe()` notes exclusion rules written in the preregistration
  when the plan has no data quality question to apply them, since the
  Quality screen then excludes no one. Before you register lists the missing
  question too.
* `validate_sframe()` notes an instrument with no required question, since
  a respondent could then submit a blank response, and an optional
  screening question, one whose answer a branching rule reads. SurveyStudio's
  Design screen shows the same notes under its head row once the survey is
  saved to Studio. In 0.4.3 nothing said so.
* `validate_sframe()` notes a scale whose own rule for missing answers
  disagrees with the preregistration's missing data answer, such as "all 3
  items needed" for the scale and "at least 2 answered items" in the text.
  The note names the scale and both rules, and Before you register lists
  it. A text that states no clear number of items gives no note.
* An amendment that leaves a field empty, such as `variables =
  character(0)` on a plan question, no longer breaks the saved file. The
  amendment log recorded the empty field, while the file read back
  without it, so the file warned that its log "does not end at the
  content the file holds" and the next `write_sframe()` refused. An empty
  field now counts as the file reads it back, so the file reads without
  the warning and writes again.

## Documentation

* The help pages, the reference index and `?surveyframe` now group the
  functions in 5 families that follow SurveyStudio's stages: Design, Plan,
  Collect, Analyse and Report. Preview and amendment functions sit under Design, the
  reference functions under Plan, and the response functions under Collect.
  The chart pages now link to 3 smaller families, item and scale charts,
  model and decision charts, and text charts, so their link lists fit the
  page of the PDF manual.
* The examples of `launch_studio()`, `sframe_survey_ui()` and
  `read_sheet_responses()` now run inside `if (interactive())`, so
  `example()` shows them and an R CMD check parses them.
* `sframe_apa_cells()` and `sframe_apa_col_labels()` have a public help
  page in the Report family, with an example of each, for code that writes
  its own tables in the report's APA 7 style. The page says that a column
  bounded by 1 drops its leading zero, as the function does.
* The method chooser starts with a front chart, "What does your research
  question ask?", which leads to the 8 charts and opens the README and the
  Choose a method page. The level boxes give examples, such as "Scale (a
  score from several items, age)". Decisions read as plain questions:
  "What kind of answer is the outcome?", "3 or more groups" and "Any
  expected cell count below 5?". A scale box points to the Measurement
  chart to check the score's reliability first, and the Relationship chart
  sends 1 grouping variable and 1 score to the Difference chart. The test
  boxes name what surveyframe runs, Welch's t test and one-way ANOVA with
  Tukey or Games-Howell, and a grey box names the mixed-effects model for
  panel waves or nested respondents, which surveyframe does not run. Help
  me choose in SurveyBuilder asks the same questions.

## Older releases

* The entries for 0.4.3 and older are in `NEWS-archive.md` in the
  [GitHub repository](https://github.com/MohammedAliSharafuddin/surveyframe).
