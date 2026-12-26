#!/usr/bin/env python3
"""Reads every suite's JUnit file and reports each test as passed, flaky, failed, blocked or skipped.

    flaky    failed at first, then passed on a retry. JUnit files record it as a plain pass, so the
             Playwright JSON report (reports/json/<suite>.json) is read to find it. It does not fail
             the run, but it is listed under "Needs attention": quarantine it and open a ticket.
    failed   the test ran and an assertion was wrong: look at the product or the test
    blocked  the test never reached its assertion: setup error, missing browser, site or service down,
             crash, or a suite whose report is missing or empty. Fix the environment, then rerun.
    skipped  deliberately not run (for example a test switched off until it is configured)

Exit code is 1 when anything failed or was blocked, or when an expected suite has no report, so a run that
only *looks* clean ("0 failures", but every test errored) can never pass.

Usage:
    python3 scripts/test_summary.py [--dir reports/junit] [--json-dir reports/json] [--expect go-unit ...] [--title "Unit tests"]
Writes a Markdown table to the terminal, and to the GitHub job summary when $GITHUB_STEP_SUMMARY is set.
Reports are parsed with defusedxml (hardened against malicious XML); run it with the repo's .venv Python.
"""
import argparse
import json
import os
import re
import sys
from pathlib import Path
from xml.etree.ElementTree import Element

from defusedxml import ElementTree as SafeET
from defusedxml.common import DefusedXmlException

# A failure whose message matches one of these never reached the product: it is blocked, not failed.
BLOCKED_PATTERNS = re.compile(
    r"Executable doesn't exist|browserType\.launch|Looks like Playwright|playwright install"
    r"|ECONNREFUSED|ENOTFOUND|net::ERR_|getaddrinfo|Connection refused|timed out waiting for"
    r"|webServer|package failed before any test ran|did not finish",
    re.IGNORECASE,
)


def classify(case: Element) -> tuple[str, str]:
    for child in case:
        tag = child.tag.lower()
        message = (child.get("message") or child.text or "").strip().splitlines()
        first = message[0][:240] if message else ""
        if tag == "error":
            return "blocked", first
        if tag == "failure":
            return ("blocked" if BLOCKED_PATTERNS.search(child.get("message", "") + (child.text or "")) else "failed"), first
        if tag == "skipped":
            return "skipped", first
    return "passed", ""


def flaky_tests(json_report: Path) -> list[str]:
    """Titles of tests that Playwright's JSON report marks "flaky" (failed, then passed on a retry)."""
    try:
        data = json.loads(json_report.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    found = []

    def walk(suite: dict, path: list[str]) -> None:
        for spec in suite.get("specs", []):
            for test in spec.get("tests", []):
                if test.get("status") == "flaky":
                    found.append(" › ".join([*path, spec.get("title", "")]))
        for child in suite.get("suites", []):
            walk(child, [*path, child.get("title", "")])

    for top in data.get("suites", []):
        walk(top, [top.get("title", "")])
    return found


def read_suite(path: Path, json_dir: Path | None = None) -> dict:
    result = {"name": path.stem, "passed": 0, "flaky": 0, "failed": 0, "blocked": 0, "skipped": 0,
              "problems": [], "note": ""}
    try:
        root = SafeET.parse(path).getroot()
    except (SafeET.ParseError, DefusedXmlException, OSError) as exc:
        result["blocked"] = 1
        result["note"] = f"report unreadable ({exc.__class__.__name__}): the run probably crashed"
        return result
    cases = root.iter("testcase")
    for case in cases:
        status, message = classify(case)
        result[status] += 1
        if status in ("failed", "blocked"):
            name = " › ".join(x for x in (case.get("classname"), case.get("name")) if x)
            result["problems"].append((status, name, message))
    # JUnit counts a flaky test as passed; move it to its own column so it can't hide.
    if json_dir is not None:
        flaky = flaky_tests(json_dir / f"{path.stem}.json")
        result["flaky"] = min(len(flaky), result["passed"])
        result["passed"] -= result["flaky"]
        result["problems"] += [("flaky", name, "passed only on a retry") for name in flaky]
    # No test cases at all (for example a config or global-setup crash) is blocked, never a pass.
    if sum(result[k] for k in ("passed", "flaky", "failed", "blocked", "skipped")) == 0:
        result["blocked"] = 1
        result["note"] = "no tests ran: the suite stopped before any test started"
    return result


def build(suites: list[dict], title: str) -> tuple[str, bool]:
    ok = all(s["failed"] == 0 and s["blocked"] == 0 for s in suites) and bool(suites)
    flaky = sum(s["flaky"] for s in suites)
    status = ("PASSED" + (f", {flaky} flaky" if flaky else "")) if ok else "NOT PASSED"
    lines = [f"### {title}: {status}", "",
             "| Suite | Passed | Flaky | Failed | Blocked | Skipped | Result |", "| --- | --- | --- | --- | --- | --- | --- |"]
    for s in suites:
        verdict = "failed" if s["failed"] else ("blocked" if s["blocked"] else ("passed, flaky" if s["flaky"] else "passed"))
        lines.append(f'| {s["name"]} | {s["passed"]} | {s["flaky"]} | {s["failed"]} | {s["blocked"]} | {s["skipped"]} | {verdict} |')
    if not suites:
        lines.append("| (none) | 0 | 0 | 0 | 1 | 0 | blocked |")
    notes = [s for s in suites if s["note"]]
    problems = [(s["name"], *p) for s in suites for p in s["problems"]]
    if notes or problems:
        lines += ["", "**Needs attention**", ""]
        for s in notes:
            lines.append(f'- **{s["name"]}** (blocked): {s["note"]}')
        for suite, status, name, message in problems[:25]:
            lines.append(f"- **{suite}** ({status}): {name}" + (f" — {message}" if message else ""))
        if len(problems) > 25:
            lines.append(f"- … and {len(problems) - 25} more; see the reports.")
        lines += ["", "*failed* = an assertion was wrong. *blocked* = the test never reached its assertion "
                      "(setup error, missing browser, service down, missing report). *flaky* = passed only on a "
                      "retry: quarantine it and open a ticket, don't add more retries."]
    return "\n".join(lines) + "\n", ok


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dir", default="reports/junit")
    ap.add_argument("--json-dir", default="reports/json", help="Playwright JSON reports, used to find flaky tests")
    ap.add_argument("--expect", nargs="*", default=[], help="suite names (file stems) that must have a report")
    ap.add_argument("--title", default="Test results")
    args = ap.parse_args(argv)

    folder = Path(args.dir)
    files = {p.stem: p for p in sorted(folder.glob("*.xml"))} if folder.exists() else {}
    names = args.expect or sorted(files)
    suites = []
    for name in names:
        if name in files:
            suites.append(read_suite(files[name], Path(args.json_dir)))
        else:
            suites.append({"name": name, "passed": 0, "flaky": 0, "failed": 0, "blocked": 1, "skipped": 0, "problems": [],
                           "note": "no report found: the suite did not run, or crashed before writing results"})

    text, ok = build(suites, args.title)
    print(text)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as fh:
            fh.write(text + "\n")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
