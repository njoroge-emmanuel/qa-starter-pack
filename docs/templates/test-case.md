# Test case template

Write one file per feature, then ask your AI coding tool to automate it (see ai/prompts/write-tests.md).

**Feature:** [name]  **Story:** [ticket link]  **Platforms:** [Web / iOS / Android]

| ID | Scenario | Preconditions | Steps | Expected result | Priority | Tags | Automated |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-01 | Valid user logs in | Account exists | 1. Open app 2. Enter valid details 3. Tap Log in | Home screen shows | P1 | @smoke | Yes |
| TC-02 | Wrong password | Account exists | 1. Enter wrong password 2. Tap Log in | Clear error; stays on login | P1 | @regression | Yes |
| TC-03 | | | | | | | |

## Given / When / Then form (optional)
```gherkin
Scenario: Valid user logs in
  Given a registered user is on the login screen
  When they enter a valid email and password and tap "Log in"
  Then they see the home screen
```

**AI prompt (any AI tool):** "Write Playwright tests (or Maestro flows) for the cases in this file, following AGENTS.md.
Run them and tell me which pass."
