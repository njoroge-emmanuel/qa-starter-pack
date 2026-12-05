# Prompt: triage a failing test

```
The <workflow or command> run failed. Look at reports/ (Playwright traces, screenshots, JUnit XML,
Maestro output) and the test code.

For each failure:
1. Classify it: product bug, test bug, flaky test or environment problem.
2. Show the evidence for that classification.
3. Suggest the fix. For a flaky test, find the root cause - don't just add retries or longer timeouts.
4. If it's a product bug, draft a bug report using docs/templates/bug-report.md.
```

For a CI failure, download the run's report artifact into `reports/` first
(`gh run download <run-id> -D reports`).
