# Register your analysis plan on OSF

A preregistration fixes your plan before you see the data. surveyframe
writes 2 documents for it from your `.sframe` file: the **pre-analysis
plan**, and the **registration answers**, which put the same content in
the order of the registry’s own questions. You review both, complete
what is missing, and register. This walkthrough uses the `first_survey`
demo, a short event feedback survey with 4 research questions.

## 1. Open the study

In R, open SurveyStudio on the demo:

``` r

launch_studio(demo = "first_survey")
```

![The first_survey demo on SurveyStudio’s Design
screen.](figures/osf-1-design.png)

The first_survey demo on SurveyStudio’s Design screen.

## 2. Fill in the preregistration fields

Open **Survey settings** and choose the **Study** tab. Below the
problem, objectives and sampling plan are the preregistration fields,
grouped under Design, Sampling and data collection, Analysis and Other.
Each is optional, and each serves any registry. For this study, write 3:

- **Existing data:** No responses have been collected. The survey opens
  after this registration.
- **Data collection:** Every registered attendee receives the link by
  email the day after the event. The survey closes 14 days later.
- **Exclusion rules:** Responses that do not answer both attendee type
  and age are left out of RQ3.

![The Study tab’s preregistration fields, with Existing data written
in.](figures/osf-2-study.png)

The Study tab’s preregistration fields, with Existing data written in.

Your name goes under **Authors** on the General tab, with your ORCID iD
if you have one. The iD is optional, and the plan and the answers print
it as a link. Click **Save settings**.

## 3. Check the hypotheses

Open **Plan** and choose RQ3, which compares the age of first-time and
returning attendees with a t test. Its null and alternative hypotheses,
its significance level and what happens if an assumption fails are all
declared here, before the data.

![RQ3’s plan, with its hypotheses.](figures/osf-3-hypotheses.png)

RQ3’s plan, with its hypotheses.

Click **Save to Studio** at the top of the Design screen when you are
done.

## 4. Export the plan and the answers

On the **Report** screen, click **Export pre-analysis plan**. (Before
responses are loaded, the main button writes the plan.) The plan names
the file’s hash and states only what you planned. Anything a
preregistration also asks for that is still to be written is listed
under **Before you register** on the **Reproduce and register** tab.

Then choose the **Reproduce and register** tab, pick **OSF
Preregistration** under Registration answers, and click **Download
answers**.

![The Registration answers card on the Report
screen.](figures/osf-4-answers.png)

The Registration answers card on the Report screen.

The answers follow OSF’s questions in OSF’s order. A question the file
can answer is answered from it, and any other reads “Not specified” and
names where to add it. A few of them:

``` r

ins <- sframe_demo("first_survey", preview = FALSE)$instrument
ins$study$preregistration <- list(
  existing_data = "No responses have been collected. The survey opens after this registration.",
  data_collection = "Every registered attendee receives the link by email the day after the event. The survey closes 14 days later.",
  exclusion_rules = "Responses that do not answer both attendee type and age are left out of RQ3.")
osf <- sframe_registration_answers(ins, "osf")
cat(paste0(osf$question, ":\n", osf$answer)[c(8, 23, 26)], sep = "\n\n")
#> Foreknowledge of data or evidence:
#> The questionnaire says: No responses have been collected. The survey opens after this registration.
#> 
#> Statistical models:
#> RQ 1: Frequencies and percentages. Variables: attendee_type (Have you attended this event before?).
#> 
#> RQ 2: Descriptive statistics. Variables: age (How old are you?).
#> 
#> RQ 3: Welch's t test (independent samples). Group: attendee_type (Have you attended this event before?). Outcome: age (How old are you?).
#> 
#> RQ 4: Response quality checks.
#> 
#> Data inclusion and exclusion:
#> Responses that do not answer both attendee type and age are left out of RQ3.
#> 
#> A respondent who takes less than a third of the median completion time is excluded. A respondent who leaves more than 20% of the questions shown unanswered is excluded. A respondent who gives the same answer to every item of a scale or grid of 4 or more items is flagged, and kept. A repeated respondent id, or a submission with the same answers as an earlier one started within 60 minutes of it, is excluded, keeping the first.
#> 
#> Attention check read_check on attention: a respondent who fails it is flagged, and kept.
```

The same in R, with the plan:

``` r

render_report(ins, output_file = "plan.pdf", format = "pdf")
sframe_registration_answers(ins, "osf", output_file = "osf_answers.docx")
```

## 5. Register on OSF

OSF takes preregistrations through OSF Registries. Since November 2026 a
registration starts in Registries, outside any OSF project.

1.  Sign in at [osf.io](https://osf.io), open **Registries** and choose
    **Add New Registration**.
2.  Confirm that you are submitting a research plan. Answer **No** to
    “Do you have content for registration in an existing OSF project?”,
    choose **OSF Preregistration** and select **Create draft**. OSF
    saves the draft as you go and emails you its link.
3.  Fill in the metadata (title, description, contributors, licence,
    subjects), then paste each answer into its question, section by
    section. For the questions OSF answers with a choice, such as study
    type and foreknowledge of the data, choose the option that fits what
    the answer says.
4.  Attach the pre-analysis plan and the `.sframe` file where the
    template asks for files, so a reader can check the hash.
5.  On **Review**, read every answer, then select **Register**. Choose
    to make the registration public now or to embargo it for up to 4
    years.

OSF keeps a submitted registration as it is and allows only an update
with a reason or a withdrawal, so check the draft before you register.
OSF’s [registration
guide](https://help.osf.io/article/330-welcome-to-registrations)
explains each step on its side. Once registered, anyone can check at
[surveyframe.org/verify](https://surveyframe.org/verify/) that the
questionnaire you analyse later is the one you registered, by its hash.

## Other registries

The `.sframe` file stays the same whichever registry you use. For
[AsPredicted](https://aspredicted.org), choose **AsPredicted** in step
4, or `sframe_registration_answers(ins, "aspredicted")`: its 8
questions, in its order. For any other registry, or an ethics
application, **Any other registry** gives every field under
surveyframe’s own headings. PROSPERO registers systematic reviews, so a
survey goes to one of the others. For a registry that asks for a
protocol document, such as ClinicalTrials.gov or ISRCTN, the
pre-analysis plan is that document.

## After registering

Make every later change to the questionnaire or the plan as an
amendment. surveyframe records it with its reason, the top of the report
counts the amendments, and the report lists each one after the study
with its reason and its deviation from the plan.
