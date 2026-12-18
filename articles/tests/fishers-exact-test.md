# Fisher's exact test

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ Fisher’s exact test

**When do I use Fisher’s exact test?** Use Fisher’s exact test when your
research question and data follow this path on the method chooser:
Difference → Nominal → Independent samples → Chi-squared → Yes, expected
count below 5 → Fisher’s exact.

## Is it the right method?

Check the path on the [Difference between groups or conditions
chart](https://surveyframe.org/articles/docs/methods/choose-a-method.html#which-test-compares-groups-or-conditions).

## How do I plan it?

In SurveyStudio, open the **Plan** stage, tap **+ Add research
question**, then use **Help me choose a method** or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with Fisher’s exact test
planned.](../../docs/methods/fisher_exact.png)

SurveyStudio’s Plan dialog with Fisher’s exact test planned.

In R, the same plan, after `demo <- sframe_demo("categorical")`,
`instrument <- demo$instrument` and `responses <- demo$responses`:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ3",
  research_question = "Are format and preference associated, on an exact test for the small cell?",
  method = "fisher_exact",
  roles = list(row = "format", column = "preferred_session_type")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

surveyframe has no built-in sample-size calculation for Fisher’s exact
test. Use G\*Power or the pwr package, and enter the planned size in
Survey settings, under Study.

## What if the assumptions fail?

surveyframe checks this method’s assumptions when the responses arrive
and lists each check in the result’s notes.

## What if my sample is small?

Small sample (N = 20): Fisher’s exact test suits a sample this size, and
its power is low, so read the effect size and its interval beside the p
value.

## How do I read and report it?

From the `categorical` demo, in APA 7 style:

> Fisher’s exact test, *p* \< .001, Cramér’s *V* = .53 (demonstration
> data)

| How did you attend? | Workshops | Keynotes | Panel discussions |
|---------------------|-----------|----------|-------------------|
| In person           | 19        | 7        | 4                 |
| Online              | 4         | 21       | 5                 |

## FAQ

### How do I report Fisher’s exact test?

In APA 7 style, for example: Fisher’s exact test, *p* \< .001, Cramér’s
*V* = .53.
