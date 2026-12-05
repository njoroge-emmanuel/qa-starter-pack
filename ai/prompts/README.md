# Prompt library for AI-assisted testing

Copy-paste prompts that work in any AI coding tool (Claude Code, Codex, Cursor and others) when run from the
repo folder. Each one points the agent at files in this repo, so the output follows your standards.
The agent reads `AGENTS.md` for the rules.

**Always review what the AI produces.** It can write tests that pass for the wrong reason, miss cases or
misread a requirement. You own the judgement; the AI saves you the typing.

| # | When | Prompt file |
| --- | --- | --- |
| 1 | A new story arrives | [review-requirement.md](review-requirement.md) |
| 2 | You have test cases and want them automated | [write-tests.md](write-tests.md) |
| 3 | You want the AI to explore the app and suggest tests | [explore-app.md](explore-app.md) |
| 4 | A test failed | [triage-failure.md](triage-failure.md) |
| 5 | You found a bug | [bug-report.md](bug-report.md) |
| 6 | Before a release | [release-report.md](release-report.md) |
