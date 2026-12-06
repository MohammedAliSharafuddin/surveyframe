# VIKOR

[Documentation](https://surveyframe.org/articles/docs.md) / [Choose a
method](https://surveyframe.org/articles/docs/methods/choose-a-method.md)
/ VIKOR

**When do I use the VIKOR?** Use the VIKOR when your research question
and data follow this path on the method chooser: Rank the alternatives →
Compensatory → Distance to reference → compromise → VIKOR.

## Is it the right test?

Check the path on the [chart for rank the
alternatives](https://surveyframe.org/articles/docs/methods/choose-a-method.md).
Alternatives on the same branch:
[TOPSIS](https://surveyframe.org/articles/tests/topsis.md).

## How do I plan it?

In SurveyStudio, open **Plan** on the Design screen, add a research
question and use **Help me choose a method**, or pick the method from
the list. Then set each role to its question.

![SurveyStudio’s Plan dialog with the VIKOR
planned.](../../docs/methods/vikor.png)

SurveyStudio’s Plan dialog with the VIKOR planned.

In R, the same plan:

``` r

sframe_plan(instrument) <- list(list(
  id = "RQ5",
  research_question = "Which venue ranks highest by compromise ranking?",
  method = "vikor",
  roles = list(weights_item = "crit_pairs")
))
results <- run_analysis_plan(responses, instrument)
```

## How many respondents do I need?

No sample-size calculation is built in for vikor. Use G\*Power or the
pwr package, and enter the planned size in Study settings.

## What if the assumptions fail?

surveyframe reports the result with its advisory. The result’s notes
name each assumption it checked.

## How do I read and report it?

From the `mcdm_choice` demo, in APA 7 style:

> VIKOR ranked 5 alternatives on 4 criteria (v = 0.50). Harbour Suite
> ranked first with the lowest Q of .000. Both acceptance conditions
> held, so it is the compromise solution. (demonstration data)

| Alternative   | S         | R         | Q         | Rank |
|---------------|-----------|-----------|-----------|------|
| Harbour Suite | 0.3896532 | 0.1530600 | 0.0000000 | 1    |
| Civic Hall    | 0.4594086 | 0.2489511 | 0.3956962 | 2    |
| Parkview      | 0.5045655 | 0.2947911 | 0.6180285 | 3    |
| Riverside     | 0.5676744 | 0.2292820 | 0.6587993 | 4    |
| Old Mill      | 0.5242206 | 0.3930548 | 0.8779533 | 5    |

VIKOR ranks by Q, which blends group utility S and individual regret R
with v = 0.5 by default, and checks Opricovic and Tzeng’s (2004) 2
acceptance conditions: acceptable advantage and acceptable stability. A
lower Q ranks higher.

## FAQ

### How do I report the VIKOR?

In APA 7 style, for example: VIKOR ranked 5 alternatives on 4 criteria
(v = 0.50). Harbour Suite ranked first with the lowest Q of .000. Both
acceptance conditions held, so it is the compromise solution.
