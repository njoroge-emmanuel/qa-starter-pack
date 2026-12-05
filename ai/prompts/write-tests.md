# Prompt: write automated tests

Pick the line that matches the test type, then add your test cases.

```
Write <TYPE> tests for the cases below, following AGENTS.md.

<paste test cases, or point to a file like docs/test-cases/login.md>

Then run them and tell me exactly what you ran and which passed or failed.
If a failure looks like a real product bug, stop and draft a bug report instead of changing the test.
```

| TYPE | Where the agent should put them |
| --- | --- |
| Go unit tests for `<function>` | next to the code, `*_test.go`, table-driven |
| Go backend tests for `<endpoint>` | `*_test.go` using `httptest` |
| API tests for `<endpoint>` | `tests/api/<resource>.api.spec.ts` |
| Web tests for `<page>` | Page Object in `tests/web/pages`, spec in `tests/web/specs` |
| An end-to-end test for `<journey>` | `tests/e2e/<journey>.e2e.spec.ts`, using `test.step` per stage |
| Maestro flows for `<screen>` | `mobile/maestro/flows/regression/<screen>.yaml` |
| A k6 scenario for `<endpoint>` | `performance/k6/` |
| promptfoo test cases for `<AI feature>` | `ai/evals/promptfooconfig.yaml` |
