# Run a study in SurveyStudio

SurveyStudio takes a study through 6 stages without any code: Design,
Plan, Host, Collect, Responses and Report. On a phone they sit in a bar
at the foot of the window. On a wider screen the side menu groups the
same screens under Design and Plan, Host and Collect, Responses, and
Report. Everything you make is saved in 1 `.sframe` file. This page is
for readers who prefer to point and click. Its sections follow the side
menu’s 4 groups.

The screenshots show the training evaluation template, measured before
and after the training. Its answers are demonstration data, made up for
teaching, and every output made from them says so.

## To open SurveyStudio

1.  Install R, RStudio and surveyframe, as the [Get
    started](https://surveyframe.org/articles/start.html) page shows.
2.  In RStudio, open the **Addins** menu and choose **surveyframe: Try a
    demo**.
3.  Pick **paired** to follow this page, or any template that is close
    to your own study.

To start a study of your own, choose **surveyframe: Build a new
questionnaire** from the same menu. To carry on with a saved one, choose
**surveyframe: Open a questionnaire** and select your `.sframe` file.

## 1. Design and Plan

### Design the questionnaire

![SurveyStudio’s Design screen with the training evaluation
open.](figures/two-ways-design.png)

SurveyStudio’s Design screen with the training evaluation open.

The Design screen holds the questions, the answer options, the welcome
and thank-you pages, and the study the questionnaire serves. When you
finish, press **Save to Studio**.

### Plan the analysis

![SurveyStudio’s Plan dialog with the training evaluation’s first
research question open: the question, the objective it serves and the 2
measures it compares.](figures/two-ways-plan.png)

SurveyStudio’s Plan dialog with the training evaluation’s first research
question open: the question, the objective it serves and the 2 measures
it compares.

Choose **Plan** in the left menu and add each research question before
any answer arrives. The Plan dialog records the question, the objective
it serves, the variables in their roles, the method, the hypotheses and
the decision rule. **Help me choose a method** asks about your question
and your answers, then sets the test. The plan is saved in the
questionnaire file. The file carries a hash, a code calculated from its
contents, so any change to the plan gives the file a new hash. A change
after collection starts can be recorded as an amendment with its reason,
so a reader can tell the planned analyses from any added later.

When the plan is complete, go to the **Report** screen and press
**Export pre-analysis plan**. It writes a document, as HTML, PDF, Word
or OpenDocument, that you can submit to OSF, Zenodo or your ethics
committee before you collect any answers. [The analysis
plan](https://surveyframe.org/articles/learn/analysis-plan.html)
explains each part.

## 2. Host and Collect

![SurveyStudio’s Collect screen.](figures/two-ways-collect.png)

SurveyStudio’s Collect screen.

The **Host** stage connects a Google Sheet. It gives you the Apps Script
collector and the steps to deploy it, then sends a test answer to check
the link. Once the test passes, the **Collect** screen downloads your
survey as 1 web page that respondents open in any browser. When the
answers arrive, load them on the **Responses** screen.

## 3. Responses

### Check the answers

![SurveyStudio’s Quality screen.](figures/two-ways-check.png)

SurveyStudio’s Quality screen.

The **Quality** screen shows who failed an attention check, who answered
too fast, who gave the same answer to every item of a scale, and how
much is missing. **Explore** summarises each question, and **Reliability
and validity** reports how well each scale holds together.

### Run the plan

![SurveyStudio’s Analyse screen, showing the declared
plan.](figures/two-ways-analyse.png)

SurveyStudio’s Analyse screen, showing the declared plan.

The Analyse screen runs your plan exactly as you declared it. If you
change the plan after the answers arrive, SurveyStudio records the
change as an amendment, so readers can see what changed and when.

## 4. Report

![SurveyStudio’s Report screen.](figures/two-ways-report.png)

SurveyStudio’s Report screen.

The Report screen lets you write an interpretation for each result. Each
research question’s section in the report prints the hypotheses and
decision rule you declared, then the result, then your interpretation.
Then press **Export report** for an APA 7 report in HTML, Word, PDF or
OpenDocument.

The report names your questionnaire’s hash, so a reader can check at
[surveyframe.org/verify](https://surveyframe.org/verify/) that the
questionnaire analysed is the one you planned.

### References and amendments

The **References** screen keeps the sources your questionnaire and plan
cite, and the report lists them in APA 7. The **Amendments** screen
lists each recorded change to the questionnaire or the plan, with its
reason and date. Both travel inside the `.sframe` file, so the record
stays with the study.

## Prefer to write code?

Every stage above can also be run in R, on the same `.sframe` file. See
[Run a study in
R](https://surveyframe.org/articles/run-a-study-in-r.md).

To practise on a study close to yours, [Learn by
example](https://surveyframe.org/articles/learn-by-example.md) walks
through 25 teaching demos, from a first survey to models and provenance.
