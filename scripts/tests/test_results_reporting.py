"""Tests for scripts/test_summary.py and scripts/go_test_junit.py: errors and missing reports are never a pass."""
import json
import subprocess
import sys
from pathlib import Path

import pytest

SCRIPTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SCRIPTS))

import go_test_junit  # noqa: E402
import test_summary  # noqa: E402


def junit(path: Path, cases: str) -> None:
    path.write_text(f'<?xml version="1.0"?><testsuites><testsuite name="s">{cases}</testsuite></testsuites>')


def run_summary(folder: Path, *expect: str) -> subprocess.CompletedProcess:
    args = [sys.executable, str(SCRIPTS / "test_summary.py"), "--dir", str(folder)]
    if expect:
        args += ["--expect", *expect]
    return subprocess.run(args, capture_output=True, text=True)


def test_all_passed_is_a_pass(tmp_path):
    junit(tmp_path / "unit.xml", '<testcase name="a"/><testcase name="b"/>')
    res = run_summary(tmp_path, "unit")
    assert res.returncode == 0, res.stdout
    assert "| unit | 2 | 0 | 0 | 0 | 0 | passed |" in res.stdout


def test_errors_with_zero_failures_are_not_a_pass(tmp_path):
    # The reviewer's case: "2 tests, 0 failures, 2 errors" must fail, and show as blocked.
    junit(tmp_path / "web.xml",
          '<testcase name="a"><error message="browserType.launch: crashed"/></testcase>'
          '<testcase name="b"><error message="setup failed"/></testcase>')
    res = run_summary(tmp_path, "web")
    assert res.returncode == 1
    assert "| web | 0 | 0 | 0 | 2 | 0 | blocked |" in res.stdout


def test_missing_browser_reported_as_failure_is_blocked_not_failed(tmp_path):
    junit(tmp_path / "web.xml",
          '<testcase name="a"><failure message="browserType.launch: Executable doesn\'t exist at /x/chrome"/></testcase>'
          '<testcase name="b"><failure message="expect(received).toBe(expected)"/></testcase>')
    res = run_summary(tmp_path, "web")
    assert res.returncode == 1
    assert "| web | 0 | 0 | 1 | 1 | 0 | failed |" in res.stdout
    assert "(blocked): a" in res.stdout and "(failed): b" in res.stdout


def test_missing_report_for_expected_suite_is_blocked(tmp_path):
    junit(tmp_path / "unit.xml", '<testcase name="a"/>')
    res = run_summary(tmp_path, "unit", "backend")
    assert res.returncode == 1
    assert "**backend** (blocked): no report found" in res.stdout


def test_empty_suite_and_broken_file_are_blocked(tmp_path):
    junit(tmp_path / "empty.xml", "")
    (tmp_path / "broken.xml").write_text("<testsuites><testsu")
    res = run_summary(tmp_path, "empty", "broken")
    assert res.returncode == 1
    assert "no tests ran" in res.stdout and "report unreadable" in res.stdout


def test_skipped_alone_is_still_a_pass(tmp_path):
    junit(tmp_path / "s.xml", '<testcase name="a"><skipped/></testcase><testcase name="b"/>')
    assert run_summary(tmp_path, "s").returncode == 0


def test_no_reports_at_all_is_blocked(tmp_path):
    assert run_summary(tmp_path).returncode == 1


def go_events(*events):
    return [dict(e) for e in events]


def test_go_build_failure_becomes_an_error_case():
    events = go_events(
        {"Action": "output", "Package": "p", "Output": "# p\n"},
        {"Action": "output", "Package": "p", "Output": "./x.go:3:1: undefined: Foo\n"},
        {"Action": "fail", "Package": "p", "Elapsed": 0.1},
    )
    root = go_test_junit.convert(events, "go-unit")
    suite = root.find("testsuite")
    assert suite.get("errors") == "1" and suite.get("tests") == "1"
    assert "undefined: Foo" in suite.find("testcase/error").get("message")


def test_go_counts_leaf_tests_and_failures():
    events = go_events(
        {"Action": "run", "Package": "p", "Test": "TestA"},
        {"Action": "run", "Package": "p", "Test": "TestA/one"},
        {"Action": "pass", "Package": "p", "Test": "TestA/one", "Elapsed": 0},
        {"Action": "run", "Package": "p", "Test": "TestA/two"},
        {"Action": "output", "Package": "p", "Test": "TestA/two", "Output": "    x_test.go:9: got 1, want 2\n"},
        {"Action": "fail", "Package": "p", "Test": "TestA/two", "Elapsed": 0},
        {"Action": "fail", "Package": "p", "Test": "TestA", "Elapsed": 0},
        {"Action": "fail", "Package": "p", "Elapsed": 0.2},
    )
    suite = go_test_junit.convert(events, "go-unit").find("testsuite")
    assert (suite.get("tests"), suite.get("failures"), suite.get("errors")) == ("2", "1", "0")


def test_go_test_that_never_finished_is_an_error():
    events = go_events({"Action": "run", "Package": "p", "Test": "TestHang"})
    suite = go_test_junit.convert(events, "go-unit").find("testsuite")
    assert suite.get("errors") == "1"


@pytest.mark.parametrize("message, expected", [
    ("Executable doesn't exist at /ms-playwright/chromium", "blocked"),
    ("page.goto: net::ERR_NAME_NOT_RESOLVED", "blocked"),
    ("Error: expect(locator).toBeVisible() failed", "failed"),
])
def test_classify_failure_messages(message, expected):
    from xml.etree import ElementTree as ET
    case = ET.fromstring(f'<testcase name="t"><failure message="{message}"/></testcase>')
    assert test_summary.classify(case)[0] == expected


def test_malicious_report_is_refused_not_read(tmp_path):
    # An XML "external entity" in a report must never be expanded (it could read local files).
    (tmp_path / "evil.xml").write_text(
        '<?xml version="1.0"?><!DOCTYPE t [<!ENTITY x SYSTEM "file:///etc/passwd">]>'
        '<testsuites><testsuite><testcase name="&x;"/></testsuite></testsuites>')
    res = run_summary(tmp_path, "evil")
    assert res.returncode == 1
    assert "root:" not in res.stdout and "report unreadable" in res.stdout


def playwright_json(path: Path, statuses: dict[str, str]) -> None:
    specs = [{"title": t, "tests": [{"status": st}]} for t, st in statuses.items()]
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({"suites": [{"title": "catalog.spec.ts", "specs": specs, "suites": []}]}))


def test_flaky_test_gets_its_own_column_and_is_listed(tmp_path):
    # JUnit writes a test that failed and then passed on retry as a plain pass; the JSON report knows better.
    junit(tmp_path / "playwright-web.xml", '<testcase name="sorts"/><testcase name="cart"/>')
    playwright_json(tmp_path / "json" / "playwright-web.json", {"sorts": "flaky", "cart": "expected"})
    res = subprocess.run([sys.executable, str(SCRIPTS / "test_summary.py"), "--dir", str(tmp_path),
                          "--json-dir", str(tmp_path / "json"), "--expect", "playwright-web"],
                         capture_output=True, text=True)
    assert res.returncode == 0, res.stdout  # a warning, not a failure: quarantine it and open a ticket
    assert "| playwright-web | 1 | 1 | 0 | 0 | 0 | passed, flaky |" in res.stdout
    assert "(flaky): catalog.spec.ts › sorts — passed only on a retry" in res.stdout


def test_missing_json_report_changes_nothing(tmp_path):
    junit(tmp_path / "go-unit.xml", '<testcase name="a"/>')
    res = run_summary(tmp_path, "go-unit")
    assert res.returncode == 0
    assert "| go-unit | 1 | 0 | 0 | 0 | 0 | passed |" in res.stdout
