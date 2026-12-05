# Prompt: let the AI explore the app in a real browser

Needs the Playwright MCP server (set up in `.mcp.json` for Claude Code; see `docs/walkthrough.md`,
Stage 10, for other tools).

```
Use the Playwright browser tools to explore <URL> as a new user.
Log in with the test account from .env (TEST_USER / TEST_PASSWORD) if asked.

1. Map the main screens and the actions on each.
2. Try edge cases: empty forms, very long input, back button, double clicks, refresh mid-flow.
3. List anything that looks broken or confusing, with steps to reproduce.
4. Propose the 10 most valuable automated tests, ranked by risk.
Don't write test code yet.
```
