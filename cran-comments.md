## Resubmission

This resubmits surveyframe 0.4.3 after the incoming pre-test of
6 December 2026, which gave 2 notes.

- Overall checktime 36 min > 10 min (r-devel-windows). The test suite grew
  with this release and took 29 minutes of that check. On CRAN, 200 of the
  405 test files now run. The other 205, which render whole reports, drive
  the survey builder under V8, fit models or compare results with reference
  packages, run only when NOT_CRAN is "true", and still run on GitHub
  Actions on Windows, macOS and Ubuntu. win-builder (R-devel) now reports a
  check time of [X] minutes.

- Possibly misspelled words in DESCRIPTION: Lehmann is part of the
  Hodges-Lehmann estimator, and codebooks is the standard term for a
  survey's variable documentation. Both are spelled correctly.

The rest of the submission comment of 6 December stands: API changes,
bundled CSL styles, test environments and the surveyframe.org URL check.
